PORTNAME=	icy
DISTVERSIONPREFIX=	v
DISTVERSION=	0.17.0
CATEGORIES=	devel

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Self-hostable Git server with a web UI, webhooks and releases
WWW=		https://github.com/skunkwerks/icy

LICENSE=	MIT
LICENSE_FILE=	${WRKSRC}/LICENSE

RUN_DEPENDS=	bash:shells/bash \
		git:devel/git

USES=		go:modules
USE_RC_SUBR=	icy
GO_MODULE=	github.com/skunkwerks/icy
GO_TARGET=	./cmd/icy
GO_BUILDFLAGS=	-ldflags="-s -w -X main.Version=${DISTVERSIONPREFIX}${DISTVERSION}"

SUB_FILES=	pkg-message
SUB_LIST=	ICY_DBDIR=${ICY_DBDIR} \
		ICY_GROUP=${GROUPS} \
		ICY_USER=${USERS}

USERS=		git
GROUPS=		git

PLIST_FILES=	"@dir(${USERS},${GROUPS},750) ${ICY_DBDIR}" \
		bin/icy \
		share/man/man1/icy.1.gz

ICY_DBDIR=	/var/db/icy

post-install:
	${STAGEDIR}${PREFIX}/bin/icy man \
		> ${STAGEDIR}${PREFIX}/share/man/man1/icy.1
	${MKDIR} ${STAGEDIR}${ICY_DBDIR}

.include <bsd.port.mk>
