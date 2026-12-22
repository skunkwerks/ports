PORTNAME=	nvidia-kmod-gb10
DISTVERSION=	620.85.02
PORTREVISION=	3
CATEGORIES=	x11
MASTER_SITES=	NVIDIA/XFree86/FreeBSD-x86_64/${DISTVERSION}:nvidia \
		LOCAL/dch/dgx:gb10
DISTFILES=	${NVIDIA_TARBALL}:nvidia \
		${GB10_DISTFILE}:gb10 \
		${DGXSRC_DISTFILE}:gb10
# NVIDIA's package is unpacked by the driver's own prepare-tree step, the
# .run by post-extract.
EXTRACT_ONLY=	${DISTFILES:N${NVIDIA_TARBALL}*:N${NVIDIA_RUN}*:C/:[^:]+$//}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	NVIDIA kernel modules for the GB10 SoC GPU (DGX Spark) on arm64
WWW=		https://github.com/cloudbsdorg/nvidia-gb10-freebsd

# NVIDIA's FreeBSD package, the Linux driver libraries and the GSP firmware
# are under NVIDIA's licence; open-gpu-kernel-modules is MIT, drm-kmod is
# MIT/BSD, the glue is BSD.
LICENSE=	NVIDIA
LICENSE_NAME=	License For Customer Use of NVIDIA Software
LICENSE_FILE=	${WRKDIR}/license.txt
LICENSE_PERMS=	dist-mirror no-dist-sell pkg-mirror no-pkg-sell auto-accept

IGNORE_FreeBSD_14=	requires FreeBSD 16.0-CURRENT
IGNORE_FreeBSD_15=	requires FreeBSD 16.0-CURRENT
ONLY_FOR_ARCHS=	aarch64
ONLY_FOR_ARCHS_REASON=	NVIDIA GB10 is an arm64 SoC; see x11/nvidia-kmod for amd64

BUILD_DEPENDS=	git:devel/git \
		gmake:devel/gmake

USES=		kmod uidfix
USE_GITHUB=	nodefault
GH_TUPLE=	NVIDIA:open-gpu-kernel-modules:${DISTVERSION}:ogkm \
		freebsd:drm-kmod:${DRM_KMOD_TAG}:drm
USE_LDCONFIG=	yes
USE_RC_SUBR=	nvidia_sensors

GB10_COMMIT=		33794051e110e61fbeb38b7a42247bc823e0e943
GB10_NAME=		nvidia-gb10-freebsd-${GB10_COMMIT:C/^(.{12}).*/\1/}
GB10_DISTFILE=		${GB10_NAME}.tar.gz
# sys/ and include/ of https://github.com/skunkwerks/freebsd, feature/dgx-spark: the
# modules need its LinuxKPI, not the build jail's /usr/src.
DGXSRC_COMMIT=		4978d64d01109e46a1a030975106728655337b01
DGXSRC_NAME=		dgx-src-${DGXSRC_COMMIT:C/^(.{12}).*/\1/}
DGXSRC_DISTFILE=	${DGXSRC_NAME}.tar.gz
DGXSRC=			${WRKDIR}/${DGXSRC_NAME}
DRM_KMOD_TAG=		drm_v6.12.110_1
NVIDIA_TARBALL=		NVIDIA-FreeBSD-x86_64-${DISTVERSION}.tar.xz
NVIDIA_RUN=		NVIDIA-Linux-aarch64-${DISTVERSION}.run
# line where the .run's zstd tar payload starts (SOURCES in the driver repo)
NVIDIA_RUN_SKIP=	1186

W=		${WRKSRC}/work
T=		${W}/build/tree

# The driver's build was written for a plain environment.
GB10_ENV=	${SETENV} -i HOME=${WRKDIR} USER=${USER} TERM=dumb \
		MAKESYSPATH=/usr/share/mk \
		PATH=/sbin:/bin:/usr/sbin:/usr/bin:${LOCALBASE}/bin
# OSRELDATE: build for the jail's version, not the build host's kernel
GB10_ARGS=	ACCEPT_ALL_LICENSES=1 YES=1 SYSDIR=${DGXSRC}/sys \
		BSDSRCTOP=${DGXSRC} OSRELDATE=${OSVERSION}

KMODS=		${T}/firmware/gsp_ga10x/nvidia_gsp_ga10x_fw.ko \
		${T}/firmware/ucodes_ga10x/nvidia_ucodes_ga10x_fw.ko \
		${T}/nvidia/nvidia.ko ${T}/nvidia-modeset/nvidia-modeset.ko \
		${T}/nvidia-drm/nvidia-drm.ko ${T}/nvidia-linux/nvidia_linux.ko \
		${T}/nvidia-modeset-linux/nvidia_modeset_linux.ko \
		${W}/build/drm.ko ${W}/build/dmabuf.ko \
		${WRKSRC}/src/gb10-smmu/gb10smmu.ko \
		${WRKSRC}/src/gb10-sensors/nvidia_sensors.ko

CONFLICTS_INSTALL=	drm-*-kmod nvidia-drm-*-kmod* nvidia-kmod \
			nvidia-kmod-[0-9]*

SUB_FILES=	pkg-message
SUB_LIST=	KMODDIR=${KMODDIR} \
		NVLINUX=${NVLINUX}

WRKSRC=		${WRKDIR}/${GB10_NAME}

PLIST_FILES=	${KMODS:T:S,^,${KMODDIR}/,} \
		bin/nvrm-info \
		lib/libnvrm.so \
		lib/libnvrm.so.1

OPTIONS_DEFINE=		LINUX_CUDA
OPTIONS_DEFAULT=	LINUX_CUDA

LINUX_CUDA_DESC=	Linux CUDA driver libraries and LD_PRELOAD shim (for vLLM)

LINUX_CUDA_MASTER_SITES=	NVIDIA/XFree86/Linux-aarch64/${DISTVERSION}:linux
LINUX_CUDA_DISTFILES=		${NVIDIA_RUN}:linux
LINUX_CUDA_USES=		linux:rl9
LINUX_CUDA_PLIST_FILES=		${NVLINUX_LIBS:S,^,${NVLINUX_REL}/lib64/,} \
				${NVLINUX_LINKS:C/:.*//:S,^,${NVLINUX_REL}/lib64/,} \
				${NVLINUX_REL}/bin/nvidia-smi \
				${NVLINUX_REL}/shim.so
LINUX_CUDA_VARS=		USE_LINUX="base:build devtools:build"

# Linux ELF: kept out of the directories ldconfig(8) scans.
NVLINUX_REL=	lib/nvidia-gb10/linux
NVLINUX=	${PREFIX}/${NVLINUX_REL}
NVLINUX_LIBS=	libcuda.so.${DISTVERSION} libcudadebugger.so.${DISTVERSION} \
		libnvidia-ml.so.${DISTVERSION} libnvidia-nvvm.so.${DISTVERSION} \
		libnvidia-nvvm70.so.4 \
		libnvidia-ptxjitcompiler.so.${DISTVERSION}
# link:target; the SONAME links NVIDIA's installer would make, and
# libcuda.so, which b12x links against with -lcuda.
NVLINUX_LINKS=	libcuda.so:libcuda.so.1 libcuda.so.1:libcuda.so.${DISTVERSION} \
		libcudadebugger.so.1:libcudadebugger.so.${DISTVERSION} \
		libnvidia-ml.so.1:libnvidia-ml.so.${DISTVERSION} \
		libnvidia-nvvm.so.4:libnvidia-nvvm.so.${DISTVERSION} \
		libnvidia-ptxjitcompiler.so.1:libnvidia-ptxjitcompiler.so.${DISTVERSION}

# Helpers for dch, never run by the build:
#   make _tarball	the driver and source distfiles from local checkouts,
#			into DISTDIR
#   make _upload	copy them to LOCAL/dch/dgx on the distcache
GB10_REPO?=	${HOME}/src/nvidia-gb10-freebsd
SRC_REPO?=	/usr/src
DGX_UPLOAD?=	freefall.FreeBSD.org:public_distfiles/dgx/

_tarball:
	@${MKDIR} ${DISTDIR}
	set -o pipefail; git -C ${GB10_REPO} archive --format=tar --prefix=${GB10_NAME}/ \
	    ${GB10_COMMIT} | ${GZIP_CMD} > ${DISTDIR}/${GB10_DISTFILE}.tmp && \
	    ${MV} ${DISTDIR}/${GB10_DISTFILE}.tmp ${DISTDIR}/${GB10_DISTFILE}
	set -o pipefail; git -C ${SRC_REPO} archive --format=tar --prefix=${DGXSRC_NAME}/ \
	    ${DGXSRC_COMMIT} sys include | ${GZIP_CMD} > ${DISTDIR}/${DGXSRC_DISTFILE}.tmp && \
	    ${MV} ${DISTDIR}/${DGXSRC_DISTFILE}.tmp ${DISTDIR}/${DGXSRC_DISTFILE}
	@${SHA256} ${DISTDIR}/${GB10_DISTFILE} ${DISTDIR}/${DGXSRC_DISTFILE}

_upload:
	rsync -Phrivald --inplace --chmod=F644 ${DISTDIR}/${GB10_DISTFILE} ${DISTDIR}/${DGXSRC_DISTFILE} ${DGX_UPLOAD}

post-extract:
	${TAR} -xOf ${DISTDIR}/${NVIDIA_TARBALL} \
	    ${NVIDIA_TARBALL:S/.tar.xz//}/doc/license.txt > ${WRKDIR}/license.txt
	${MKDIR} ${W}/sources
	${CP} ${DISTDIR}/${NVIDIA_TARBALL} ${W}/sources/
# The driver's build wants the licence acceptance on record; here the ports
# LICENSE framework is what asks.
	${PRINTF} '%s\n%s\n' "$$(${SHA256} -q ${WRKDIR}/license.txt)" \
	    "accepted through the ports LICENSE framework" \
	    > ${W}/sources/nvidia-licence.accepted
	${MV} ${WRKSRC_ogkm} ${W}/sources/open-gpu-kernel-modules-${DISTVERSION}
	${MV} ${WRKSRC_drm} ${W}/drm-kmod

# Never run NVIDIA's installer: take the files from its payload.
post-extract-LINUX_CUDA-on:
	${MKDIR} ${WRKDIR}/nvlinux
	${TAIL} -n +${NVIDIA_RUN_SKIP} ${DISTDIR}/${NVIDIA_RUN} | \
	    ${TAR} -xf - -C ${WRKDIR}/nvlinux nvidia-smi ${NVLINUX_LIBS}

do-build:
	cd ${WRKSRC} && ${GB10_ENV} make -j${MAKE_JOBS_NUMBER} build ${GB10_ARGS}
	cd ${WRKSRC}/src/gb10-smmu && ${GB10_ENV} make SYSDIR=${DGXSRC}/sys
	cd ${WRKSRC}/src/gb10-sensors && ${GB10_ENV} make SYSDIR=${DGXSRC}/sys \
	    OGKM_VERSION=${DISTVERSION}

# The shim is Linux code: FreeBSD clang against the Rocky Linux 9 sysroot.
post-build-LINUX_CUDA-on:
	${MKDIR} ${WRKDIR}/linuxroot
	${LN} -sf ${LINUXBASE} ${WRKDIR}/linuxroot/rl9
	cd ${WRKSRC} && ${GB10_ENV} GB10_WORK=${W} \
	    LINUXROOT=${WRKDIR}/linuxroot BUILDDIR=${WRKDIR}/linux-cuda \
	    ${SH} scripts/build-linux-cuda.sh

do-install:
	${MKDIR} ${STAGEDIR}${KMODDIR}
	${INSTALL_KLD} ${KMODS} ${STAGEDIR}${KMODDIR}/
	${INSTALL_LIB} ${W}/build/libnvrm-obj/lib/libnvrm.so.1 ${STAGEDIR}${PREFIX}/lib/
	${LN} -s libnvrm.so.1 ${STAGEDIR}${PREFIX}/lib/libnvrm.so
	${INSTALL_PROGRAM} ${W}/build/libnvrm-obj/info/nvrm-info ${STAGEDIR}${PREFIX}/bin/

# NVIDIA's binaries are installed as shipped, not stripped.
do-install-LINUX_CUDA-on:
	${MKDIR} ${STAGEDIR}${NVLINUX}/bin ${STAGEDIR}${NVLINUX}/lib64
	${INSTALL_SCRIPT} ${WRKDIR}/nvlinux/nvidia-smi ${STAGEDIR}${NVLINUX}/bin/
	${INSTALL_SCRIPT} ${NVLINUX_LIBS:S,^,${WRKDIR}/nvlinux/,} \
	    ${STAGEDIR}${NVLINUX}/lib64/
.for l in ${NVLINUX_LINKS}
	${LN} -s ${l:C/.*://} ${STAGEDIR}${NVLINUX}/lib64/${l:C/:.*//}
.endfor
	${INSTALL_LIB} ${WRKDIR}/linux-cuda/shim.so ${STAGEDIR}${NVLINUX}/

.include <bsd.port.mk>
