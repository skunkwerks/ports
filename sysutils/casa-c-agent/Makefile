PORTNAME=	casa-c-agent
DISTVERSION=	0.0.61
CATEGORIES=	sysutils
MASTER_SITES=	LOCAL/dch/
DISTNAME=	casa-${DISTVERSION}
DISTFILES=	casa/${DISTNAME}${EXTRACT_SUFX}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	C agent of casa that collects facts and applies policy
WWW=		https://github.com/dch/casa

LICENSE=	APACHE20 BSD2CLAUSE MIT
LICENSE_COMB=	multi
LICENSE_FILE_BSD2CLAUSE=	${WRKSRC}/LICENSE.md

# The binary is static, so the libraries are needed to build it only.
BUILD_DEPENDS=	${LOCALBASE}/lib/libcbor.a:devel/libcbor \
		${LOCALBASE}/lib/liblua-5.4.a:lang/lua54 \
		${LOCALBASE}/lib/libucl.a:textproc/libucl

USES=		tar:xz
USE_RC_SUBR=	casa

# It installs as casa, in place of sysutils/casa, so a host swaps one
# agent for the other. Both read the same casa.ucl and keep their state
# in /var/db/casa, DESIGN.md section 18.2.
CONFLICTS_INSTALL=	casa

ETCDIR=		${PREFIX}/etc/casa
# The examples go where sysutils/casa has them, beside rctl.json and
# rctl.sh.
EXAMPLESDIR=	${PREFIX}/share/examples/casa
SUB_FILES=	pkg-message

PLIST_FILES=	"@dir(root,wheel,0700) /var/db/casa" \
		bin/casa \
		etc/newsyslog.conf.d/casa.conf \
		etc/syslog.d/casa.conf \
		share/casa/plugins/dns/init.lua \
		share/casa/plugins/dns/plugin.ucl \
		share/casa/plugins/env/init.lua \
		share/casa/plugins/env/plugin.ucl \
		share/casa/plugins/file/init.lua \
		share/casa/plugins/file/plugin.ucl \
		share/casa/plugins/haproxy/init.lua \
		share/casa/plugins/haproxy/plugin.ucl \
		share/casa/plugins/haproxy/socket.lua \
		share/casa/plugins/http/init.lua \
		share/casa/plugins/http/plugin.ucl \
		share/casa/plugins/monitor/init.lua \
		share/casa/plugins/monitor/plugin.ucl \
		share/casa/plugins/openbao/init.lua \
		share/casa/plugins/openbao/plugin.ucl \
		share/casa/plugins/podman/api.lua \
		share/casa/plugins/podman/init.lua \
		share/casa/plugins/podman/plugin.ucl \
		share/casa/plugins/secret/init.lua \
		share/casa/plugins/secret/plugin.ucl \
		share/examples/casa/rctl.json \
		share/examples/casa/rctl.sh \
		share/man/man1/casa.1.gz
# The documents and the examples of sysutils/casa. README.md and
# LICENSE.md are the C agent's own, and the other four are the same
# files.
PORTDOCS=	CHANGELOG.md LICENSE.md OPERATIONS.md PATTERNS.md README.md \
		USAGE.md
PORTEXAMPLES=	Makefile backend check-failover.sh check.sh failover fetch \
		front hello image openbao seeded site

OPTIONS_DEFINE=	DOCS EXAMPLES

_C_AGENT_ARGS=	BINNAME=casa CC="${CC}" DESTDIR=${STAGEDIR} ETCDIR=${ETCDIR} \
		INSTALL_BIN="${INSTALL_PROGRAM}" LOCALBASE=${LOCALBASE} \
		MANDIR=${PREFIX}/share/man PREFIX=${PREFIX}

do-build:
	${MAKE_CMD} -C ${WRKSRC}/c-agent ${_C_AGENT_ARGS}

# The rc.d script comes from USE_RC_SUBR, not from the c-agent Makefile.
do-install:
	${MAKE_CMD} -C ${WRKSRC}/c-agent ${_C_AGENT_ARGS} install-bin \
		install-man install-plugins

# The OCI hook for the podman plugin's rctl. annotations, DESIGN.md section
# 8.3, as sysutils/casa installs it, from that port's files in the same
# archive.
_CASA_FILES=	${WRKSRC}/contrib/freebsd/sysutils/casa/files

post-install:
	@${MKDIR} ${STAGEDIR}${PREFIX}/etc/newsyslog.conf.d \
		${STAGEDIR}${PREFIX}/etc/syslog.d \
		${STAGEDIR}${PREFIX}/share/examples/casa \
		${STAGEDIR}/var/db/casa
	${INSTALL_DATA} ${_CASA_FILES}/rctl.json \
		${STAGEDIR}${PREFIX}/share/examples/casa/rctl.json
	${INSTALL_SCRIPT} ${_CASA_FILES}/rctl.sh \
		${STAGEDIR}${PREFIX}/share/examples/casa/rctl.sh
	${INSTALL_DATA} ${WRKSRC}/contrib/freebsd/${PKGORIGIN}/files/newsyslog-casa.conf \
		${STAGEDIR}${PREFIX}/etc/newsyslog.conf.d/casa.conf
	${INSTALL_DATA} ${WRKSRC}/contrib/freebsd/${PKGORIGIN}/files/casa.syslog.conf \
		${STAGEDIR}${PREFIX}/etc/syslog.d/casa.conf

post-install-DOCS-on:
	@${MKDIR} ${STAGEDIR}${DOCSDIR}
	${INSTALL_DATA} ${WRKSRC}/c-agent/LICENSE.md \
		${WRKSRC}/c-agent/README.md ${STAGEDIR}${DOCSDIR}
	${INSTALL_DATA} ${WRKSRC}/CHANGELOG.md ${WRKSRC}/OPERATIONS.md \
		${WRKSRC}/PATTERNS.md ${WRKSRC}/USAGE.md ${STAGEDIR}${DOCSDIR}

# The policies that USAGE.md and PATTERNS.md show, with the guide's
# Makefile, as sysutils/casa installs them.
post-install-EXAMPLES-on:
	(cd ${WRKSRC}/examples && ${COPYTREE_SHARE} . ${STAGEDIR}${EXAMPLESDIR})
	${INSTALL_SCRIPT} ${WRKSRC}/examples/check.sh ${STAGEDIR}${EXAMPLESDIR}

# A maintainer target, run from the port's place in the casa tree, as
# in sysutils/casa:
#
#   make _tarball	the source archive of the tag DISTVERSION, from
#			git archive of this tree, then makesum. It is the
#			same archive sysutils/casa builds from. It stays in
#			this host's distfiles cache, where poudriere reads
#			it.
_CASA_TREE?=	${.CURDIR}/../../../..

_tarball:
	${MKDIR} ${_DISTDIR}/casa
	git -C ${_CASA_TREE} archive --format=tar --prefix=${DISTNAME}/ \
		${DISTVERSIONFULL} | ${XZ_CMD} > ${_DISTDIR}/casa/${DISTNAME}${EXTRACT_SUFX}
	${CHMOD} 644 ${_DISTDIR}/casa/${DISTNAME}${EXTRACT_SUFX}
	cd ${.CURDIR} && ${MAKE} makesum

.include <bsd.port.mk>
