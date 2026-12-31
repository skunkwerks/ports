#!/bin/sh
# rank-wait.sh CMD [ARGS] - run one rank of a vLLM split over two Sparks, and
# stop it when the other rank goes away, so that daemon -R starts it again.
#
# Rank 1 (NODE_RANK other than 0): waits until rank 0 listens on MASTER port
# MPORT, runs CMD, and stops it once its connection to rank 0's store has been
# gone for RANK_GRACE seconds (default 10): rank 0 stopped, or its Spark
# rebooted.  Without it such a rank either retries the lost store forever or
# exits for good, and never joins the next rank 0.
#
# A rank that cannot reach rank 0 at its first try never connects: torch moves on
# to IPv4, which an IPv6 master address cannot give, and retries only that until
# it times out.  Hence the wait before CMD.
#
# Rank 0 (NODE_RANK 0): runs CMD at once.  Once its API on HOST:PORT has
# answered /health, it notes rank 1's connection to its store, and stops CMD
# when for RANK_GRACE seconds that connection is gone (rank 1 stopped, or a
# new rank 1 connected in its place) or rank 1's address does not answer ping
# (its Spark reset, which leaves the connection half open).  It also stops CMD
# when /health has failed for HEALTH_GRACE seconds (default 60), as after vLLM
# found itself "permanently unhealthy".  A rank 0 left running without its
# rank 1 fails every request, and a rank 1 that joins it never serves.
#
# R is the Linux root: on a stop, every vLLM process chrooted into it is stopped,
# as the rc script's stop does.
# RC_SCRIPT, when set, is the rc script: its dropcache command runs before each
# start, as its prestart does before the first, so that the GPU finds the memory
# the checkpoint's cached pages would hold.

: ${MASTER:?} ${MPORT:=29536} ${R:?} ${RANK_GRACE:=10} ${HEALTH_GRACE:=60}
: ${NODE_RANK:=1} ${HOST:=127.0.0.1} ${PORT:=8000}

up()
{
	nc -z -w 2 ${MASTER} ${MPORT} > /dev/null 2>&1
}

# rank 1: an established connection to rank 0's store; on this Spark only this
# rank makes one.  When rank 0 goes away the socket stays listed, as CLOSED.
linked()
{
	sockstat -46cqsw -P tcp -p ${MPORT} |
	    awk -v a="[${MASTER}]:${MPORT}" -v b="${MASTER}:${MPORT}" \
	    '($7 == a || $7 == b) && $8 == "ESTABLISHED" { f = 1 } END { exit !f }'
}

# rank 0: the far ends (addr:port) of the established connections to its store
# from other hosts, one per line.  Its own processes connect from MASTER.
peers()
{
	sockstat -46cqsw -P tcp -p ${MPORT} |
	    awk -v a="[${MASTER}]:${MPORT}" -v b="${MASTER}:${MPORT}" \
	    -v m="[${MASTER}]:" -v n="${MASTER}:" \
	    '($6 == a || $6 == b) && $8 == "ESTABLISHED" &&
	    index($7, m) != 1 && index($7, n) != 1 { print $7 }' | sort -u
}

healthy()
{
	local h=${HOST}

	case ${h} in
	0.0.0.0|"")	h=127.0.0.1 ;;
	::)		h=::1 ;;
	esac
	case ${h} in
	*:*)	h="[${h}]" ;;
	esac
	fetch -qo /dev/null -T 5 "http://${h}:${PORT}/health" 2> /dev/null
}

vllm_pids()
{
	local p

	{
		pgrep -f 'vllm serve|vllm-rs|from multiprocessing.spawn import spawn_main'
		pgrep '^VLLM::'
	} | sort -u | while read p; do
		[ "$(procstat -f ${p} 2> /dev/null |
		    awk '$3 == "root" { print $NF }')" = "${R}" ] && echo ${p}
	done
}

stop()
{
	local n=0

	kill -TERM ${child} $(vllm_pids) 2> /dev/null
	while [ ${n} -lt 60 ] && [ -n "$(vllm_pids)" ]; do
		sleep 1
		n=$((n + 1))
	done
	[ -n "$(vllm_pids)" ] && kill -KILL $(vllm_pids) 2> /dev/null
	[ -n "${child}" ] && wait ${child}
}

giveup()
{
	echo "rank-wait: $*, stopping this rank"
	stop
	exit 1
}

# seconds since the epoch
now()
{
	date +%s
}

# rank 1
watch_rank0()
{
	local seen= since=

	while kill -0 ${child} 2> /dev/null; do
		sleep 2
		if linked; then
			seen=1 since=
		elif [ -n "${seen}" ]; then
			: ${since:=$(now)}
			[ $(($(now) - since)) -ge ${RANK_GRACE} ] &&
			    giveup "lost rank 0 at ${MASTER} port ${MPORT}" \
			    "$(($(now) - since)) s ago"
		fi
	done
}

# rank 0.  Before the first /health the store may see short-lived connections,
# so the connection to watch is taken only then.
watch_rank1()
{
	local known= addr= since= sick= p

	while kill -0 ${child} 2> /dev/null; do
		sleep 2
		if [ -z "${known}" ]; then
			healthy || continue
			known=$(peers)
			if [ -n "${known}" ]; then
				addr=${known%%
*}
				addr=${addr%:*}
				addr=${addr#[}
				addr=${addr%]}
				echo "rank-wait: serving; rank 1 at" ${known}
			else
				known=
			fi
			continue
		fi
		p=$(peers)
		if echo "${p}" | grep -qxF "${known}" &&
		    ping -c 1 -t 2 ${addr} > /dev/null 2>&1; then
			since=
		else
			: ${since:=$(now)}
			[ $(($(now) - since)) -ge ${RANK_GRACE} ] &&
			    giveup "lost rank 1 (was" ${known}"; now" \
			    ${p:-none}") $(($(now) - since)) s ago"
		fi
		if healthy; then
			sick=
		else
			: ${sick:=$(now)}
			[ $(($(now) - sick)) -ge ${HEALTH_GRACE} ] &&
			    giveup "/health failing for $(($(now) - sick)) s"
		fi
	done
}

child=
if [ -n "${RC_SCRIPT:-}" ]; then
	${RC_SCRIPT} onedropcache ||
	    echo "rank-wait: dropcache failed, starting anyway"
fi
if [ "${NODE_RANK}" != 0 ]; then
	up || echo "rank-wait: waiting for rank 0 at ${MASTER} port ${MPORT}"
	until up; do
		sleep 2
	done
fi

"$@" &
child=$!
trap 'stop; exit 143' TERM INT HUP

if [ "${NODE_RANK}" = 0 ]; then
	watch_rank1
else
	watch_rank0
fi
wait ${child}
