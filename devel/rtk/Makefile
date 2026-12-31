PORTNAME=	rtk
DISTVERSIONPREFIX=	v
DISTVERSION=	1.4.0
CATEGORIES=	devel

MAINTAINER=	lbartoletti@FreeBSD.org
COMMENT=	CLI proxy that reduces LLM token consumption on common dev commands
WWW=		https://www.rtk-ai.app

LICENSE=	APACHE20 BUSL-1.1
LICENSE_COMB=	multi
LICENSE_FILE_APACHE20=	${WRKSRC}/LICENSE
LICENSE_FILE_BUSL-1.1=	${WRKSRC}/engine/LICENSE

USES=		cargo
USE_GITHUB=	yes
GH_ACCOUNT=	rtk-ai

PLIST_FILES=	bin/rtk

.include <bsd.port.mk>
