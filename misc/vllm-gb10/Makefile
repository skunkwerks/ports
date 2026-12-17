PORTNAME=	vllm-gb10
DISTVERSION=	20261125
PORTREVISION=	5
CATEGORIES=	misc linux
MASTER_SITES=	LOCAL/dch/dgx:dgx
PKGNAMEPREFIX=	linux-
DISTFILES=	${DGXLINUX_DISTFILE}:dgx \
		${IMAGE_MANIFEST_FILE} \
		${IMAGE_BLOBS:S/^/sha256_/}
DIST_SUBDIR=	vllm-gb10
EXTRACT_ONLY=	${DGXLINUX_DISTFILE}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	LLM server vLLM in a Linux root for the NVIDIA GB10 GPU (DGX Spark)
WWW=		https://hub.docker.com/r/eugr/spark-vllm-b12x

LICENSE=	APACHE20 BSD2CLAUSE NVCUDA
LICENSE_COMB=	multi
LICENSE_NAME_NVCUDA=	NVIDIA CUDA Toolkit End User License Agreement
LICENSE_FILE_NVCUDA=	${WRKDIR}/cuda-cudart-copyright
# Not to be mirrored or published until dch decides where it may go.
LICENSE_PERMS_NVCUDA=	no-dist-mirror no-dist-sell no-pkg-mirror no-pkg-sell \
			auto-accept

IGNORE_FreeBSD_14=	requires FreeBSD 16.0-CURRENT
IGNORE_FreeBSD_15=	requires FreeBSD 16.0-CURRENT
ONLY_FOR_ARCHS=	aarch64
ONLY_FOR_ARCHS_REASON=	the image and the GPU are arm64 only

FETCH_DEPENDS=	curl:ftp/curl
RUN_DEPENDS=	nvidia-kmod-gb10-uvm>0:x11/nvidia-kmod-gb10-uvm \
		nvidia-kmod-gb10>=580.178.04:x11/nvidia-kmod-gb10

USES=		llvm:build python:run
USE_RC_SUBR=	vllm_gb10

SUB_FILES=	pkg-message
SUB_LIST=	KMODDIR=${KMODDIR} \
		NVLINUX=${LOCALBASE}/lib/nvidia-gb10/linux \
		PYTHON_CMD=${PYTHON_CMD} \
		VLLM_CACHE=${VLLM_CACHE} \
		VLLM_ROOT=${VLLM_ROOT}

WRKSRC=		${WRKDIR}/${DGXLINUX_NAME}

PLIST_DIRS=	/var/cache/vllm-gb10 \
		/var/cache/vllm-gb10/cache \
		/var/cache/vllm-gb10/triton
PLIST_FILES=	"@sample etc/vllm-gb10/vllm-qwen38.env.sample" \
		libexec/vllm-gb10/config.json \
		libexec/vllm-gb10/vllm-qwen38.sh \
		libexec/vllm-gb10/vllmroot.sh

# The root is 15 GB in 91 k files: pkg create runs for hours and is silent
# without -v, so poudriere kills it as hung.  Compress on every CPU.
PKG_COMPRESSION_THREADS=	0
PKG_CREATE_VERBOSE=		yes

# tools/tools/dgx/linux of https://github.com/skunkwerks/freebsd, feature/dgx-spark
DGXLINUX_COMMIT=	86a646cc374858d583dd9256f72848ba7b715229
DGXLINUX_NAME=		dgx-linux-${DGXLINUX_COMMIT:C/^(.{12}).*/\1/}
DGXLINUX_DISTFILE=	${DGXLINUX_NAME}.tar.gz

# eugr/spark-vllm-b12x, "latest" on 2026-11-25, pinned by digest: Ubuntu
# 24.04, torch 2.13.0+cu130, vLLM 0.1.dev21830+g8244d1c44 with b12x, CUDA 13.
IMAGE_REPO=		eugr/spark-vllm-b12x
IMAGE_MANIFEST=		19ab778dd57f019c44caf5df91a671cf688923d1ca9fa8ce92be0c9acb46d215
IMAGE_MANIFEST_FILE=	manifest_sha256_${IMAGE_MANIFEST}.json
IMAGE_CONFIG=		c34501ebfa793ce49408a72e559e70b765fd1e28e1f6012370a744635340cc02
# in manifest order, lowest layer first
IMAGE_LAYERS=		b8a35db46e38ce87d4e743e1265ff436ed36e01d23246b24a1cbbeaae18ec432 \
			7be1e3dd81adb79f8fbffa3a472a80e4a024b7dedb4028788e15e05c4a7a3946 \
			653ca2e1b0e9f4dda5c4101ba798059d34362dfdd0379f1fb2b80f1e48a703df \
			66c8341e87a6fcc90cd8b78f232a7707a96e4fbeaff457268bc6d4fdd8bf509a \
			526d5438c009ab7178af1646fed10ff6f47a73f5a1ae7b9f49e63e4ade7e3ae6 \
			a2e7e61257af3470551e443b256164daebe5af2126637f81b266d13862e314a1 \
			1fb3a2ad22928fee0bd0e9cd30f7d15c201feb5b28084093c6f6f1c3a17d82fb \
			ae673f68565b3ac359d9c3bd7feb9c47f240b8a319fa1bc65c5844f0278c766a \
			879ba6afff8c297599caee631d3225f534d42f0ce1cef8da885687f7dd8cc671 \
			c9a23150e219947a682ecb2c0a8688c32b73aff9bdbdf7dbbfd69fd8f428bfd3 \
			704ea4a1a75a54e1fc94227ad505941cc1132ec2a16ed2fedd366dd7c9493549 \
			77ca2480e1df3c35529172ca6a022d083b7e1250998c408c27147d5c2b2c30e2 \
			91af25cd886add070210b9bff1a4a04a02cb5ef019243719d0477b782f59bb3f \
			a637137940887ae76bf7149d7ca38175b24c9fdb418b4f9181813fe42eaf897c \
			5b7cd378d3c2c9f8f935e036dbed4855598c7276a10bf4e5a97695e367e4a8f1 \
			7d28f06ad81446f059fac44f5ee1acdb546fab5b32f797164b1f801c2344fcbe \
			37ed53325f32200c3fe1b7ca7f0eb0e3c2c65de512504a90b7f8424971a4c0ec \
			193a737e657c797f764e434fddc2887ff3fb8703930106c467981da494048e5a \
			cbbc45345d00250c69520e4042b66da89f3fd78d1e75d09b9a8dde069e8fdba0 \
			4f4fb700ef54461cfa02571ae0db9a0dc1e0cdb5577484a6d75e68dc38e8acc1 \
			ff136937d60477bbb591a2fb4f4ead588b441b516cefb995ca2ca22305a84195 \
			5f43210c8dc6228a4ed653d35d38f952c69dd0687deb047aeab2835907ac7278 \
			2743aeefcfceffe3e1dcaa4da7878fd92c5d6f55888ecb9a313d4512781554e7 \
			a18ae2498bf7aca5f861722db536690f1b278cb1b72ddb6ecd159403712fabd9 \
			8ccfdacafac8fd58dd12dbad2f070113dee53787c47f82bf1c60c8b070a87678 \
			540609b1d24846f3d32e5c0db894e0f0effa07750dc20b11e8574623cbb9e05c
IMAGE_BLOBS=		${IMAGE_CONFIG} ${IMAGE_LAYERS}
IMAGE_DIR=		${DISTDIR}/${DIST_SUBDIR}
IMAGE_ENV=		${SETENV} IMAGE_REPO=${IMAGE_REPO} \
			IMAGE_DIR=${IMAGE_DIR} IMAGE_MANIFEST=${IMAGE_MANIFEST} \
			IMAGE_BLOBS="${IMAGE_BLOBS}"

# The image root: a Linux tree for a Linuxulator chroot, kept beside
# /compat/linux.  Its shebangs and libraries are its own.
VLLM_ROOT=	/compat/vllm-gb10
VLLM_CACHE=	/var/cache/vllm-gb10
KMODDIR=	/boot/modules

# Helpers for dch, never run by the build:
#   make _fetch		the image into DISTDIR; with skopeo (sysutils/skopeo)
#			it uses the podman/skopeo login, else curl with
#			DOCKERHUB_USER and DOCKERHUB_TOKEN, else anonymous
#   make _tarball	the dgx-linux distfile from a src checkout
#   make _upload	the dgx-linux distfile to LOCAL/dch/dgx.  Never the
#			image: it is under the CUDA EULA.
SRC_REPO?=	/usr/src
DGX_UPLOAD?=	freefall.FreeBSD.org:public_distfiles/dgx/

_fetch:
	@${MKDIR} ${IMAGE_DIR}
	${IMAGE_ENV} ${SH} ${FILESDIR}/fetch-image.sh auto

_tarball:
	@${MKDIR} ${DISTDIR}/${DIST_SUBDIR}
	git -C ${SRC_REPO} archive --format=tar --prefix=${DGXLINUX_NAME}/ \
	    --mtime="$$(git -C ${SRC_REPO} show -s --format=%cI ${DGXLINUX_COMMIT})" \
	    ${DGXLINUX_COMMIT}:tools/tools/dgx/linux | \
	    ${GZIP_CMD} > ${DISTDIR}/${DIST_SUBDIR}/${DGXLINUX_DISTFILE}
	@${SHA256} ${DISTDIR}/${DIST_SUBDIR}/${DGXLINUX_DISTFILE}

_upload:
	rsync -Phrivald --inplace --chmod=F644 ${DISTDIR}/${DIST_SUBDIR}/${DGXLINUX_DISTFILE} ${DGX_UPLOAD}

# Docker Hub wants a bearer token per pull, which the framework's fetch
# cannot get; anything still missing is pulled anonymously with curl.
pre-fetch:
	@${MKDIR} ${IMAGE_DIR}
	@${IMAGE_ENV} ${SH} ${FILESDIR}/fetch-image.sh curl

post-extract:
	${IMAGE_ENV} ${SH} ${FILESDIR}/unpack-image.sh ${WRKDIR}/root
	${CP} ${WRKDIR}/root/usr/share/doc/cuda-cudart-13-0/copyright \
		${LICENSE_FILE_NVCUDA}

# the image environment is read on the host, with the host's Python
post-patch:
	${REINPLACE_CMD} -e 's,python3 -I,${PYTHON_CMD} -I,' ${WRKSRC}/vllmroot.sh

do-build:
# base clang has no freestanding C headers (stddef.h) for a Linux target
	${LLVM_PREFIX}/bin/clang --target=aarch64-linux-gnu \
	    --sysroot=${WRKDIR}/root -O2 -fPIC \
	    -shared -pthread -fuse-ld=lld -o ${WRKDIR}/uring_emu.so \
	    ${WRKSRC}/uring_emu.c

do-install:
	${MKDIR} ${STAGEDIR}${PREFIX}/libexec/vllm-gb10 \
	    ${STAGEDIR}${ETCDIR} ${STAGEDIR}${VLLM_CACHE}/cache \
	    ${STAGEDIR}${VLLM_CACHE}/triton ${STAGEDIR}${VLLM_ROOT:H}
	${INSTALL_SCRIPT} ${WRKSRC}/vllmroot.sh ${WRKSRC}/vllm-qwen38.sh \
	    ${STAGEDIR}${PREFIX}/libexec/vllm-gb10/
	${INSTALL_DATA} ${IMAGE_DIR}/sha256_${IMAGE_CONFIG} \
	    ${STAGEDIR}${PREFIX}/libexec/vllm-gb10/config.json
	${INSTALL_DATA} ${WRKSRC}/vllm-qwen38.env \
	    ${STAGEDIR}${ETCDIR}/vllm-qwen38.env.sample
# the mount points vllmroot.sh and the rc script use
	${MKDIR} ${WRKDIR}/root/opt/shim ${WRKDIR}/root/models \
	    ${WRKDIR}/root/usr/local/nvidia/lib64 ${WRKDIR}/root/root/.cache \
	    ${WRKDIR}/root/root/.triton ${WRKDIR}/root/dev \
	    ${WRKDIR}/root/proc ${WRKDIR}/root/sys
	${INSTALL_LIB} ${WRKDIR}/uring_emu.so ${WRKDIR}/root/opt/shim/
	${MV} ${WRKDIR}/root ${STAGEDIR}${VLLM_ROOT}
	cd ${STAGEDIR} && ${FIND} .${VLLM_ROOT} \( -type f -o -type l \) | \
	    ${SED} -e 's,^\.,,' >> ${TMPPLIST}
	cd ${STAGEDIR} && ${FIND} .${VLLM_ROOT:H} -type d | \
	    ${SED} -e 's,^\.,@dir ,' >> ${TMPPLIST}
# vllmroot.sh copies the CUDA shim into the root at start
	${ECHO_CMD} "@postunexec rm -f ${VLLM_ROOT}/opt/shim/shim.so" >> ${TMPPLIST}

.include <bsd.port.mk>
