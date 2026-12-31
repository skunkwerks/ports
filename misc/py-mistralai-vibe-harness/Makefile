PORTNAME=	mistralai-vibe-harness
DISTVERSION=	0.1.53
CATEGORIES=	misc python
MASTER_SITES=	PYPI
PKGNAMEPREFIX=	${PYTHON_PKGNAMEPREFIX}
DISTNAME=	${PORTNAME:S/-/_/g}-${DISTVERSION}
DISTFILES=	${DISTNAME}${EXTRACT_SUFX}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Mistral Vibe agent harness runtime and native bindings
WWW=		https://github.com/mistralai/mistral-vibe

LICENSE=	APACHE20
LICENSE_FILE=	${WRKSRC}/LICENSE

ONLY_FOR_ARCHS=	amd64 powerpc64 powerpc64le
ONLY_FOR_ARCHS_REASON=	needs devel/rusty_v8

BUILD_DEPENDS=	${LOCALBASE}/lib/rusty_v8/${RUSTY_V8_V}/librusty_v8_simdutf.a:devel/rusty_v8 \
		${PYTHON_PKGNAMEPREFIX}maturin>=1.9<2:devel/py-maturin@${PY_FLAVOR}
RUN_DEPENDS=	${PYTHON_PKGNAMEPREFIX}httpx>=0.27:www/py-httpx@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}jsonpatch>=1.33<2:devel/py-jsonpatch@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}mcp>=2.3<3:misc/py-mcp@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}mistralai>=2.6.0:misc/py-mistralai@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}pydantic2>=2.12.4<3:devel/py-pydantic2@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}pyyaml>=6.0:devel/py-pyyaml@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}structlog>=24.0:devel/py-structlog@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}tenacity>=9.1.4:devel/py-tenacity@${PY_FLAVOR}

USES=		cargo python:3.12+
USE_PYTHON=	autoplist concurrent pep517

CARGO_CARGOLOCK=	${WRKSRC}/harness/core/Cargo.lock
CARGO_CARGOTOML=	${WRKSRC}/harness/core/Cargo.toml
CARGO_BUILD=		no
CARGO_INSTALL=		no
CARGO_TEST=		no

MAKE_ENV=	RUSTY_V8_ARCHIVE=${LOCALBASE}/lib/rusty_v8/${RUSTY_V8_V}/librusty_v8_simdutf.a \
		RUSTY_V8_SRC_BINDING_PATH=${LOCALBASE}/lib/rusty_v8/${RUSTY_V8_V}/src_binding_simdutf.rs
BINARY_ALIAS=	python3=${PYTHON_CMD}

# must match the v8 crate in harness/core/Cargo.lock
RUSTY_V8_V=	150.4.0

.include <bsd.port.mk>
