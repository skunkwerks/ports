PORTNAME=	mercury-engine
DISTVERSION=	0.4.0
CATEGORIES=	misc

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Headless Mercury agent gateway for Hermes
WWW=		https://github.com/skunkwerks/mercury

LICENSE=	MIT
LICENSE_FILE=	${WRKSRC}/LICENSE

RUN_DEPENDS=	poppler-utils>=0:graphics/poppler-utils

USES=		cargo
USE_GITHUB=	yes
GH_ACCOUNT=	skunkwerks
GH_PROJECT=	mercury
GH_TAGNAME=	08f8c313ae3eb8aea3b44470f869e341909c49a9

CARGO_BUILD_ARGS=	--bin=mercury-cliproxyapi-gateway --features=gateway \
			--package=mercury-cliproxyapi-launcher
CARGO_INSTALL=		no
CARGO_TEST=		no

SUB_FILES=	pkg-message

PLIST_FILES=	bin/mercury-cliproxyapi-gateway

post-patch:
	@${CP} ${WRKSRC}/vendor/reliquary-project-environment/Cargo.toml \
		${WRKDIR}/Reliquary-1a18e743c86e4b3ce139af8cf2adf2d04bc7479e/crates/reliquary-project-environment/Cargo.toml
	@${CP} ${WRKSRC}/vendor/reliquary-project-environment/src/lib.rs \
		${WRKDIR}/Reliquary-1a18e743c86e4b3ce139af8cf2adf2d04bc7479e/crates/reliquary-project-environment/src/lib.rs

do-install:
	@${MKDIR} ${STAGEDIR}${PREFIX}/bin
	${INSTALL_PROGRAM} ${CARGO_TARGET_DIR}/release/mercury-cliproxyapi-gateway \
		${STAGEDIR}${PREFIX}/bin/mercury-cliproxyapi-gateway

.include <bsd.port.mk>
