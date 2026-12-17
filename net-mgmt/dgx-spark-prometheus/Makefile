PORTNAME=	dgx-spark-prometheus
DISTVERSION=	0.0.0.20260216
PORTREVISION=	2
CATEGORIES=	net-mgmt

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Prometheus exporter for NVIDIA DGX Spark GPU and system metrics
WWW=		https://github.com/ateska/dgx-spark-prometheus

LICENSE=	BSD3CLAUSE
LICENSE_FILE=	${WRKSRC}/LICENSE

IGNORE_FreeBSD_14=	requires FreeBSD 16.0-CURRENT
IGNORE_FreeBSD_15=	requires FreeBSD 16.0-CURRENT
ONLY_FOR_ARCHS=	aarch64
ONLY_FOR_ARCHS_REASON=	reads LP64 kernel structures, arm64 GPU only

USES=		go:modules
USE_GITHUB=	yes
GH_ACCOUNT=	ateska
GH_TAGNAME=	b59abc5
GH_TUPLE=	beorn7:perks:v1.0.1:beorn7_perks/vendor/github.com/beorn7/perks \
		cespare:xxhash:v2.3.0:cespare_xxhash_v2/vendor/github.com/cespare/xxhash/v2 \
		golang:sys:v0.35.0:golang_sys/vendor/golang.org/x/sys \
		kr:text:v0.2.0:kr_text/vendor/github.com/kr/text \
		munnerz:goautoneg:a7dc8b61c822:munnerz_goautoneg/vendor/github.com/munnerz/goautoneg \
		prometheus:client_golang:v1.23.2:prometheus_client_golang/vendor/github.com/prometheus/client_golang \
		prometheus:client_model:v0.6.2:prometheus_client_model/vendor/github.com/prometheus/client_model \
		prometheus:common:v0.66.1:prometheus_common/vendor/github.com/prometheus/common \
		prometheus:procfs:v0.16.1:prometheus_procfs/vendor/github.com/prometheus/procfs \
		protocolbuffers:protobuf-go:v1.36.8:protocolbuffers_protobuf_go/vendor/google.golang.org/protobuf \
		yaml:go-yaml:v2.4.2:yaml_go_yaml/vendor/go.yaml.in/yaml/v2
USE_RC_SUBR=	dgx_spark_prometheus

SUB_FILES=	pkg-message

PLIST_FILES=	${DATADIR_REL}/grafana-dashboard.json \
		bin/${PORTNAME}

# the upstream collectors read Linux procfs, sysfs and nvidia-smi
post-extract:
	@${CP} ${FILESDIR}/modules.txt ${WRKSRC}/vendor
.for f in cpu disk gpu memory network
	${MV} ${WRKSRC}/collectors/${f}.go ${WRKSRC}/collectors/${f}_linux.go
	${CP} ${FILESDIR}/${f}_freebsd.go ${WRKSRC}/collectors/
.endfor

# the dashboard names the Linux interfaces
post-install:
	@${MKDIR} ${STAGEDIR}${DATADIR}
	${SED} -e 's/enP7s7/rge0/g' \
		-e 's/enp1s0f0np0/mce0/g' -e 's/enp1s0f1np1/mce1/g' \
		-e 's/enP2p1s0f0np0/mce2/g' -e 's/enP2p1s0f1np1/mce3/g' \
		-e 's/wlP9s9/wlan0/g' \
		${WRKSRC}/grafana-dashboard.json > \
		${STAGEDIR}${DATADIR}/grafana-dashboard.json

.include <bsd.port.mk>
