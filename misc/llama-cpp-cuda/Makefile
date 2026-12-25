PORTNAME=	llama-cpp-cuda
DISTVERSIONPREFIX=	b
DISTVERSION=	13368
PORTREVISION=	1
CATEGORIES=	misc linux
MASTER_SITES=	https://github.com/ggml-org/llama.cpp/releases/download/${DISTVERSIONFULL}/:llama \
		${UBUNTU_POOL}/g/glibc/:glibc \
		${UBUNTU_POOL}/g/gcc-14/:gcc14 \
		${UBUNTU_POOL}/o/openssl/:openssl \
		LOCAL/dch/dgx:glibc,gcc14,openssl
PKGNAMEPREFIX=	linux-
DISTFILES=	${LLAMA_DIST}.tar.gz:llama \
		${CUDART_DIST}.tar.gz:llama \
		libc6_${UBUNTU_GLIBC}_arm64.deb:glibc \
		libgcc-s1_${UBUNTU_GCC14}_arm64.deb:gcc14 \
		libgomp1_${UBUNTU_GCC14}_arm64.deb:gcc14 \
		libstdc++6_${UBUNTU_GCC14}_arm64.deb:gcc14 \
		libssl3t64_${UBUNTU_OPENSSL}_arm64.deb:openssl
EXTRACT_ONLY=	${DISTFILES:C/:[^:]+$//:N*.deb}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	LLM inference in C/C++, CUDA build in a Linux root for the NVIDIA GB10
WWW=		https://github.com/ggml-org/llama.cpp

LICENSE=	APACHE20 GPLv3RLE LGPL21 MIT NVCUDA
LICENSE_COMB=	multi
LICENSE_NAME_NVCUDA=	NVIDIA CUDA Toolkit End User License Agreement
LICENSE_TEXT_NVCUDA=	See https://docs.nvidia.com/cuda/eula/
LICENSE_FILE_MIT=	${WRKSRC}/LICENSE
LICENSE_PERMS_NVCUDA=	no-dist-mirror no-dist-sell no-pkg-mirror no-pkg-sell \
			auto-accept

ONLY_FOR_ARCHS=	aarch64
ONLY_FOR_ARCHS_REASON=	runs on the NVIDIA GB10 GPU through its Linux CUDA driver

BUILD_DEPENDS=	patchelf:sysutils/patchelf
RUN_DEPENDS=	nvidia-kmod-gb10-uvm>0:x11/nvidia-kmod-gb10-uvm \
		nvidia-kmod-gb10>=620.85.02:x11/nvidia-kmod-gb10

USE_RC_SUBR=	llama_cuda

NO_BUILD=	yes
SUB_FILES=	llama-cuda pkg-message
SUB_LIST=	LLAMA_ROOT=${LLAMA_ROOT}

WRKSRC=		${WRKDIR}/llama-${DISTVERSIONFULL}

PLIST_FILES=	bin/llama-cuda

# upstream's Ubuntu CUDA build, with the CUDA runtime and cuBLAS from the
# same release.  Its programs get the root's loader as their interpreter,
# so they run straight from the host without a chroot, and ggml finds its
# backends next to them.  libcuda and the CUDA shim come from
# x11/nvidia-kmod-gb10
CUDA_VER=	13.5
CUDART_DIST=	cudart-llama-${DISTVERSIONFULL}-bin-ubuntu-cuda-${CUDA_VER}-arm64
LLAMA_DIST=	llama-${DISTVERSIONFULL}-bin-ubuntu-cuda-${CUDA_VER}-arm64
LLAMA_LDSO=	${LLAMA_ROOT}/usr/lib/aarch64-linux-gnu/ld-linux-aarch64.so.1
LLAMA_ROOT=	/compat/llama-cuda

# Ubuntu 24.04 (noble) arm64 runtime, the same glibc and gcc as
# misc/flare.  They are on LOCAL/dch/dgx too, as superseded updates leave
# the pool; "~" is spelled %7E, which the framework cannot checksum
UBUNTU_POOL=	http://ports.ubuntu.com/ubuntu-ports/pool/main
UBUNTU_GLIBC=	2.39-0ubuntu8.13
UBUNTU_GCC14=	14.2.0-4ubuntu2%7E24.04.2
UBUNTU_OPENSSL=	3.0.13-0ubuntu3.18
UBUNTU_DEBS=	${DISTFILES:M*.deb\:*:C/:[a-z0-9]+$//}

post-extract:
	@${MKDIR} ${WRKDIR}/root
.for d in ${UBUNTU_DEBS}
	${TAR} -xOf ${DISTDIR}/${d} 'data.tar.*' | \
	    ${TAR} -xf - -C ${WRKDIR}/root
.endfor
	${TAR} -cf - -C ${WRKDIR}/${CUDART_DIST} . | ${TAR} -xf - -C ${WRKSRC}

do-install:
	@${MKDIR} ${STAGEDIR}${LLAMA_ROOT:H} ${WRKDIR}/root/opt/llama
	${TAR} -cf - -C ${WRKSRC} . | ${TAR} -xf - -C ${WRKDIR}/root/opt/llama
	for f in ${WRKDIR}/root/opt/llama/*; do \
		if [ ! -L $${f} ] && readelf -l $${f} 2> /dev/null | \
		    ${GREP} -q 'program interpreter'; then \
			patchelf --set-interpreter ${LLAMA_LDSO} $${f}; \
		fi; \
	done
	${ECHO_CMD} 65536 > ${WRKDIR}/root/etc/mmap_min_addr
	${MV} ${WRKDIR}/root ${STAGEDIR}${LLAMA_ROOT}
	cd ${STAGEDIR} && ${FIND} .${LLAMA_ROOT} \( -type f -o -type l \) | \
	    ${SED} -e 's,^\.,,' >> ${TMPPLIST}
	cd ${STAGEDIR} && ${FIND} .${LLAMA_ROOT:H} -type d | \
	    ${SED} -e 's,^\.,@dir ,' >> ${TMPPLIST}
	${INSTALL_SCRIPT} ${WRKDIR}/llama-cuda ${STAGEDIR}${PREFIX}/bin/

.include <bsd.port.mk>
