PORTNAME=	mercury-ui
DISTVERSION=	0.4.0
CATEGORIES=	deskutils

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Native Rust desktop app and agent engine for Hermes
WWW=		https://github.com/skunkwerks/mercury

LICENSE=	MIT
LICENSE_FILE=	${WRKSRC}/LICENSE

LIB_DEPENDS=	libasound.so:audio/alsa-lib \
		libfontconfig.so:x11-fonts/fontconfig \
		libjavascriptcoregtk-4.1.so:www/webkit2-gtk@41 \
		libsoup-3.0.so:devel/libsoup3 \
		libwayland-client.so:graphics/wayland \
		libwebkit2gtk-4.1.so:www/webkit2-gtk@41 \
		libxkbcommon.so:x11/libxkbcommon

USES=		cargo desktop-file-utils gnome
USE_GITHUB=	yes
GH_ACCOUNT=	skunkwerks
GH_PROJECT=	mercury
GH_TAGNAME=	08f8c313ae3eb8aea3b44470f869e341909c49a9
USE_GNOME=	cairo gdkpixbuf glib20 gtk30

CARGO_BUILD_ARGS=	--bin=mercury-cliproxyapi-desktop --features=desktop \
			--package=mercury-cliproxyapi-launcher
CARGO_INSTALL=		no
CARGO_TEST=		no

SUB_FILES=	pkg-message

PLIST_FILES=	bin/mercury \
		share/applications/io.github.itsflownium.mercury.desktop \
		share/icons/hicolor/1024x1024/apps/io.github.itsflownium.mercury.png

post-patch:
	@${CP} ${WRKSRC}/vendor/reliquary-project-environment/Cargo.toml \
		${WRKDIR}/Reliquary-1a18e743c86e4b3ce139af8cf2adf2d04bc7479e/crates/reliquary-project-environment/Cargo.toml
	@${CP} ${WRKSRC}/vendor/reliquary-project-environment/src/lib.rs \
		${WRKDIR}/Reliquary-1a18e743c86e4b3ce139af8cf2adf2d04bc7479e/crates/reliquary-project-environment/src/lib.rs

do-install:
	@${MKDIR} ${STAGEDIR}${PREFIX}/bin \
		${STAGEDIR}${PREFIX}/share/applications \
		${STAGEDIR}${PREFIX}/share/icons/hicolor/1024x1024/apps
	${INSTALL_PROGRAM} ${CARGO_TARGET_DIR}/release/mercury-cliproxyapi-desktop \
		${STAGEDIR}${PREFIX}/bin/mercury
	${INSTALL_DATA} ${WRKSRC}/packaging/linux/io.github.itsflownium.mercury.desktop \
		${STAGEDIR}${PREFIX}/share/applications/io.github.itsflownium.mercury.desktop
	${INSTALL_DATA} ${WRKSRC}/assets/icon.png \
		${STAGEDIR}${PREFIX}/share/icons/hicolor/1024x1024/apps/io.github.itsflownium.mercury.png

.include <bsd.port.mk>
