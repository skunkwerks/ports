PORTNAME=	vmlogstrm
DISTVERSION=	0.1.0
CATEGORIES=	sysutils
MASTER_SITES=	https://icy.skunkwerks.at/${PORTNAME}/releases/${DISTVERSION}/
DIST_SUBDIR=	${PORTNAME}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Read VictoriaLogs records as tab separated lines
WWW=		https://icy.skunkwerks.at/vmlogstrm

LICENSE=	BSD2CLAUSE
LICENSE_FILE=	${WRKSRC}/LICENSE

USES=		go:modules tar:xz

GO_BUILDFLAGS=	-ldflags "-X main.version=${DISTVERSION}"

PLIST_FILES=	bin/${PORTNAME} \
		share/man/man1/${PORTNAME}.1.gz

post-install:
	${INSTALL_MAN} ${WRKSRC}/${PORTNAME}.1 \
		${STAGEDIR}${PREFIX}/share/man/man1

.include <bsd.port.mk>
