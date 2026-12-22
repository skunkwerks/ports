PORTNAME=	yubikey-agent
DISTVERSIONPREFIX=	v
DISTVERSION=	0.2.0
CATEGORIES=	security sysutils

MAINTAINER=	egypcio@FreeBSD.org
COMMENT=	Seamless ssh-agent for YubiKeys
WWW=		https://filippo.io/yubikey-agent

LICENSE=	APACHE20 BSD3CLAUSE
LICENSE_COMB=	multi
LICENSE_FILE_APACHE20=	${WRKSRC}/internal/piv/LICENSE
LICENSE_FILE_BSD3CLAUSE=	${WRKSRC}/LICENSE

LIB_DEPENDS=	libpcsclite.so:devel/pcsc-lite
RUN_DEPENDS=	RSA_SecurID_getpasswd:devel/libccid

USES=		go:modules
GO_MODULE=	filippo.io/yubikey-agent

PLIST_FILES=	bin/${PORTNAME}

.include <bsd.port.mk>
