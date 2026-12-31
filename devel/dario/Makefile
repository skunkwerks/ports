PORTNAME=	dario
DISTVERSION=	2.1.346.1
CATEGORIES=	devel

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Native Rust coding agent CLI compatible with Claude Code
WWW=		https://github.com/dario-codes/dario

LICENSE=	MIT

LIB_DEPENDS=	libzstd.so:archivers/zstd

USES=		cargo
USE_GITHUB=	yes
GH_ACCOUNT=	dario-codes
GH_TAGNAME=	36e5646

CARGO_BUILD_ARGS=	--bin claude
CARGO_INSTALL=		no
CARGO_TEST=		no

PLIST_FILES=	bin/dario

do-install:
	${INSTALL_PROGRAM} ${CARGO_TARGET_DIR}/release/claude \
		${STAGEDIR}${PREFIX}/bin/dario

.include <bsd.port.mk>
