PORTNAME=	podman-tools
PORTVERSION=	20261213
CATEGORIES=	sysutils

MAINTAINER=	dfr@FreeBSD.org
COMMENT=	Helper scripts for Podman on FreeBSD
WWW=		https://podman.io/

LICENSE=	BSD2CLAUSE

RUN_DEPENDS=	podman>=0:sysutils/podman

NO_WRKSUBDIR=	yes
WRKSRC=		${WRKDIR}
NO_BUILD=	yes
NO_INSTALL=	yes
NO_ARCH=	yes

MASTER_SITES=	# none
DISTFILES=	# none
EXTRACT_ONLY=	# none

SUB_FILES=	500.podman-zfs-orphans pkg-message zfs-orphans
PKGMESSAGE=	${WRKDIR}/pkg-message

PLIST_FILES=	etc/periodic/daily/500.podman-zfs-orphans \
		libexec/podman/zfs-orphans

.include <bsd.port.options.mk>

.if ${OPSYS} != FreeBSD
IGNORE=		not supported for this configuration
.endif

post-install:
	@${MKDIR} ${STAGEDIR}${PREFIX}/etc/periodic/daily
	${INSTALL_SCRIPT} ${WRKDIR}/500.podman-zfs-orphans \
		${STAGEDIR}${PREFIX}/etc/periodic/daily/500.podman-zfs-orphans
	@${MKDIR} ${STAGEDIR}${PREFIX}/libexec/podman
	${INSTALL_SCRIPT} ${WRKDIR}/zfs-orphans \
		${STAGEDIR}${PREFIX}/libexec/podman/zfs-orphans

.include <bsd.port.mk>
