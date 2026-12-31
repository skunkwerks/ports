PORTNAME=	flare-roced
DISTVERSION=	0.1.0.20261219
CATEGORIES=	misc
MASTER_SITES=	LOCAL/dch/dgx
DISTNAME=	${PORTNAME}-${ROCED_COMMIT:C/^(.{12}).*/\1/}
DISTFILES=	${DISTNAME}${EXTRACT_SUFX}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Native RDMA helper for NVIDIA Flare ranks under the Linuxulator
WWW=		https://github.com/NVIDIA/hyperflare-inference

LICENSE=	APACHE20
LICENSE_FILE=	${WRKSRC}/LICENSE

ONLY_FOR_ARCHS=	aarch64
ONLY_FOR_ARCHS_REASON=	written for the NVIDIA GB10 SoC and its ConnectX-7 ports

USES=		cargo

CARGO_INSTALL=	no

PLIST_FILES=	sbin/flare-roced

# Flare's RoCE proxy (helios/src/execution/roce_proxy of Flare 0.7.6)
# served over a Unix socket, see the README
ROCED_COMMIT=	96eea071582011d486a4fd3a16541c12bfb1c98a

do-install:
	${INSTALL_PROGRAM} ${CARGO_TARGET_DIR}/release/${PORTNAME} \
		${STAGEDIR}${PREFIX}/sbin

# maintainer targets, as in x11/nvidia-kmod-gb10-uvm:
#   make _tarball	the distfile from a local checkout, into DISTDIR
#   make _upload	copy it to LOCAL/dch/dgx on the distcache
ROCED_REPO?=	${HOME}/src/flare-roced
DGX_UPLOAD?=	freefall.FreeBSD.org:public_distfiles/dgx/

_tarball:
	@${MKDIR} ${DISTDIR}
	git -C ${ROCED_REPO} archive --format=tar --prefix=${DISTNAME}/ \
	    ${ROCED_COMMIT} | ${GZIP_CMD} > ${DISTDIR}/${DISTNAME}${EXTRACT_SUFX}
	@${SHA256} ${DISTDIR}/${DISTNAME}${EXTRACT_SUFX}

_upload:
	rsync -Phrivald --inplace --chmod=F644 \
	    ${DISTDIR}/${DISTNAME}${EXTRACT_SUFX} ${DGX_UPLOAD}

.include <bsd.port.mk>
