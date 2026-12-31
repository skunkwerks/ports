PORTNAME=	mistral-vibe
DISTVERSIONPREFIX=	v
DISTVERSION=	3.2.9
CATEGORIES=	misc python
PATCH_SITES=	https://github.com/skunkwerks/mistral-vibe/commit/
PATCHFILES=	1e7b08689f5ca8c771bd122eab6e3355304add7c.patch:-p1 \
		4bca3a36a7cc6e6a494859efe7c0d9778576b941.patch:-p1 \
		13584f859aea05b2cc969759bae3faf992e806a5.patch:-p1

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Terminal coding agent by Mistral AI
WWW=		https://github.com/mistralai/mistral-vibe

LICENSE=	APACHE20
LICENSE_FILE=	${WRKSRC}/LICENSE

ONLY_FOR_ARCHS=	amd64 powerpc64 powerpc64le
ONLY_FOR_ARCHS_REASON=	needs devel/rusty_v8

BUILD_DEPENDS=	${LOCALBASE}/lib/rusty_v8/${RUSTY_V8_V}/librusty_v8_simdutf.a:devel/rusty_v8 \
		${PYTHON_PKGNAMEPREFIX}maturin>=1.14.1<2:devel/py-maturin@${PY_FLAVOR}
RUN_DEPENDS=	${PYTHON_PKGNAMEPREFIX}agent-client-protocol1>=1.0.0:devel/py-agent-client-protocol1@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}anyio>=4.15.1:devel/py-anyio@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}authlib>=1.9.1:security/py-authlib@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}beautifulsoup4>=4.14.3:www/py-beautifulsoup4@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}brotli>=1.2.1:archivers/py-brotli@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}cachetools>=7.0.6:devel/py-cachetools@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}certifi>=2026.10.19:security/py-certifi@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}charset-normalizer>=3.4.7:textproc/py-charset-normalizer@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}croniter>=6.2.4:sysutils/py-croniter@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}cryptography>=51.0.0:security/py-cryptography@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}filelock>=4.2.1:sysutils/py-filelock@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}gitpython>=3.2.1:devel/py-gitpython@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}giturlparse>=0.15.0:devel/py-giturlparse@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}google-auth>=2.62.0:security/py-google-auth@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}httpcore2>=2.16.0:www/py-httpcore2@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}httpx2>=2.16.0:www/py-httpx2@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}httpx>=0.28.1:www/py-httpx@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}joserfc>=1.7.7:security/py-joserfc@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}jsonpatch>0:devel/py-jsonpatch@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}jsonpointer>0:devel/py-jsonpointer@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}jsonschema>=4.26.0:devel/py-jsonschema@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}keyring>=25.7.0:security/py-keyring@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}markdownify>0:textproc/py-markdownify@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}mcp>=2.3.0:misc/py-mcp@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}miniaudio>=1.73:audio/py-miniaudio@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}mistralai-otel-observability>=0.6.1:misc/py-mistralai-otel-observability@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}mistralai-vibe-harness>=0.1.53:misc/py-mistralai-vibe-harness@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}mistralai>=3.5.0:misc/py-mistralai@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}opentelemetry-api>=1.45.1:devel/py-opentelemetry-api@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}opentelemetry-exporter-http-transport>=0.66:devel/py-opentelemetry-exporter-http-transport@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}opentelemetry-exporter-otlp-proto-http>=1.45.1:devel/py-opentelemetry-exporter-otlp-proto-http@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}opentelemetry-sdk>=1.45.1:devel/py-opentelemetry-sdk@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}pydantic-core>=2.50.4:devel/py-pydantic-core@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}pydantic-settings>=2.14.2:devel/py-pydantic-settings@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}pydantic2>=2.14.3:devel/py-pydantic2@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}python-dateutil>=2.9.0:devel/py-python-dateutil@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}python-dotenv>=1.2.2:www/py-python-dotenv@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}pyyaml>=6.0.3:devel/py-pyyaml@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}referencing>=0.37.0:devel/py-referencing@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}requests>=2.34.2:www/py-requests@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}rfc8785>=0.1.4:devel/py-rfc8785@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}setproctitle>0:devel/py-setproctitle@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}socksio>=1.0.0:net/py-socksio@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}tomlkit>=0.15.2:textproc/py-tomlkit@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}tree-sitter-bash>=0.25.1:devel/py-tree-sitter-bash@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}tree-sitter>=0.26.0:devel/py-tree-sitter@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}truststore>=0.10.4:security/py-truststore@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}uuid-utils>=1.2.0:misc/py-uuid-utils@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}watchfiles>=1.3.0:devel/py-watchfiles@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}websockets>=16.0:devel/py-websockets@${PY_FLAVOR}

USES=		cargo python:3.12+
USE_GITHUB=	yes
GH_ACCOUNT=	mistralai
USE_PYTHON=	autoplist noflavors pep517

# Makefile.crates merges vibe/cli-rust/Cargo.lock and harness/core/Cargo.lock
CARGO_CARGOLOCK=	${WRKSRC}/vibe/cli-rust/Cargo.lock
CARGO_CARGOTOML=	${WRKSRC}/vibe/cli-rust/Cargo.toml
CARGO_BUILD=		no
CARGO_INSTALL=		no
CARGO_TEST=		no

MAKE_ENV=	CARGO_BUILD_JOBS=${MAKE_JOBS_NUMBER} \
		RUSTY_V8_ARCHIVE=${LOCALBASE}/lib/rusty_v8/${RUSTY_V8_V}/librusty_v8_simdutf.a \
		RUSTY_V8_SRC_BINDING_PATH=${LOCALBASE}/lib/rusty_v8/${RUSTY_V8_V}/src_binding_simdutf.rs
BINARY_ALIAS=	python3=${PYTHON_CMD}

# must match the v8 crate in harness/core/Cargo.lock
RUSTY_V8_V=	150.4.0

post-install:
	${STRIP_CMD} ${STAGEDIR}${PYTHON_SITELIBDIR}/vibe/_bin/vibe-rs \
		${STAGEDIR}${PYTHON_SITELIBDIR}/mistralai_vibe_local_harness/_native*.so

.include <bsd.port.mk>
