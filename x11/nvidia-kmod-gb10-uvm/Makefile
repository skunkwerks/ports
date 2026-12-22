PORTNAME=	nvidia-kmod-gb10-uvm
DISTVERSION=	0.0.1.20261125
PORTREVISION=	6
CATEGORIES=	x11
MASTER_SITES=	LOCAL/dch/dgx
DISTFILES=	${UVM_DISTFILE} \
		${DGXSRC_DISTFILE}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	NVIDIA unified memory (nvidia-uvm) kernel module for FreeBSD arm64
WWW=		https://github.com/cloudbsdorg/uvm-bsd

LICENSE=	BSD2CLAUSE
LICENSE_FILE=	${WRKSRC}/LICENSE

IGNORE_FreeBSD_14=	requires FreeBSD 16.0-CURRENT
IGNORE_FreeBSD_15=	requires FreeBSD 16.0-CURRENT
ONLY_FOR_ARCHS=	aarch64
ONLY_FOR_ARCHS_REASON=	written for the NVIDIA GB10 SoC

RUN_DEPENDS=	nvidia-kmod-gb10>=620.85.02:x11/nvidia-kmod-gb10

USES=		kmod uidfix

# the kernel the module is for, not the build jail's /usr/src
MAKE_ARGS=	SYSDIR=${DGXSRC}/sys

BUILD_WRKSRC=	${WRKSRC}/sys
INSTALL_WRKSRC=	${WRKSRC}/sys
WRKSRC=		${WRKDIR}/${UVM_NAME}

PLIST_FILES=	${KMODDIR}/nvidia-uvm.ko \
		share/man/man4/nvidia-uvm.4.gz

# branch gb10-no-pma: no video memory, GPFIFO in system memory, the SKED
# reflected PTE
# files/patch-*: branch gb10-620, the interface layouts of driver 620.85.02
UVM_COMMIT=		4310d5b4b0c8020c71eac4dfbac531a025bcde2f
UVM_NAME=		uvm-bsd-${UVM_COMMIT:C/^(.{12}).*/\1/}
UVM_DISTFILE=		${UVM_NAME}.tar.gz
# sys/ and include/ of https://github.com/skunkwerks/freebsd, feature/dgx-spark, the
# same distfile as x11/nvidia-kmod-gb10
DGXSRC_COMMIT=		4978d64d01109e46a1a030975106728655337b01
DGXSRC_NAME=		dgx-src-${DGXSRC_COMMIT:C/^(.{12}).*/\1/}
DGXSRC_DISTFILE=	${DGXSRC_NAME}.tar.gz
DGXSRC=			${WRKDIR}/${DGXSRC_NAME}

# Helpers for dch, never run by the build:
#   make _tarball	the distfile from a local checkout, into DISTDIR
#   make _upload	copy it to LOCAL/dch/dgx on the distcache
UVM_REPO?=	${HOME}/src/uvm-bsd
DGX_UPLOAD?=	freefall.FreeBSD.org:public_distfiles/dgx/

_tarball:
	@${MKDIR} ${DISTDIR}
	set -o pipefail; git -C ${UVM_REPO} archive --format=tar --prefix=${UVM_NAME}/ \
	    ${UVM_COMMIT} | ${GZIP_CMD} > ${DISTDIR}/${UVM_DISTFILE}.tmp && \
	    ${MV} ${DISTDIR}/${UVM_DISTFILE}.tmp ${DISTDIR}/${UVM_DISTFILE}
	@${SHA256} ${DISTDIR}/${UVM_DISTFILE}

_upload:
	rsync -Phrivald --inplace --chmod=F644 ${DISTDIR}/${UVM_DISTFILE} ${DGX_UPLOAD}

post-install:
	${INSTALL_MAN} ${WRKSRC}/man/nvidia-uvm.4 ${STAGEDIR}${PREFIX}/share/man/man4/

.include <bsd.port.mk>
