PORTNAME=	vllm-qwen4
DISTVERSION=	20261212
PORTREVISION=	1
CATEGORIES=	misc linux
MASTER_SITES=	LOCAL/dch/dgx:dgx
PKGNAMEPREFIX=	linux-
DISTFILES=	${DGXLINUX_DISTFILE}:dgx \
		${IMAGE_MANIFEST_FILE} \
		${IMAGE_BLOBS:O:u:S/^/sha256_/}
DIST_SUBDIR=	vllm-qwen4
EXTRACT_ONLY=	${DGXLINUX_DISTFILE}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	LLM server vLLM for Qwen4 in a Linux root for the NVIDIA GB10 GPU (DGX Spark)
WWW=		https://hub.docker.com/r/vllm/vllm-openai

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
		nvidia-kmod-gb10>=580.178.04:x11/nvidia-kmod-gb10 \
		vllm-rs>0:misc/vllm-rs

USES=		python:run
USE_RC_SUBR=	vllm_qwen4

# vLLM here reads the checkpoint with plain reads: the root has no liburing
# and gets no uring_emu.so, see vllmroot.sh
NO_BUILD=	yes

SUB_FILES=	pkg-message
SUB_LIST=	KMODDIR=${KMODDIR} \
		NVLINUX=${LOCALBASE}/lib/nvidia-gb10/linux \
		PYTHON_CMD=${PYTHON_CMD} \
		VLLM_CACHE=${VLLM_CACHE} \
		VLLM_ROOT=${VLLM_ROOT}

WRKSRC=		${WRKDIR}/${DGXLINUX_NAME}

PLIST_DIRS=	/var/cache/vllm-qwen4 \
		/var/cache/vllm-qwen4/cache \
		/var/cache/vllm-qwen4/triton
PLIST_FILES=	"@sample etc/vllm-qwen4/vllm-qwen4.env.sample" \
		libexec/vllm-qwen4/config.json \
		libexec/vllm-qwen4/rank-wait.sh \
		libexec/vllm-qwen4/vllm-qwen4.sh \
		libexec/vllm-qwen4/vllmroot.sh

# The root is 24 GB in 180 k files: pkg create runs for hours and is silent
# without -v, so poudriere kills it as hung.  Compress on every CPU.
PKG_COMPRESSION_THREADS=	0
PKG_CREATE_VERBOSE=		yes

# tools/tools/dgx/linux of https://github.com/skunkwerks/freebsd, feature/dgx-spark
DGXLINUX_COMMIT=	09ca8b4034b18045a483066546fcac984ea95787
DGXLINUX_NAME=		dgx-linux-${DGXLINUX_COMMIT:C/^(.{12}).*/\1/}
DGXLINUX_DISTFILE=	${DGXLINUX_NAME}.tar.gz

# vllm/vllm-openai:qwen4 on 2026-12-03, pinned by digest, as in
# github.com/jensenloke/qwen4-35b-a3b-fp8-dual-dgx-spark: Ubuntu 24.04,
# Python 3.14, torch 2.14.0+cu132, vLLM 0.1.dev26393+gf247de72b, CUDA 13.2.
# CUDA 13.2 runs on the 580 driver by CUDA minor version compatibility.
IMAGE_REPO=		vllm/vllm-openai
IMAGE_MANIFEST=		d835af2c76ac370346ada7d8e8e61152fbf0a401b03f7732be3039fb49951d67
IMAGE_MANIFEST_FILE=	manifest_sha256_${IMAGE_MANIFEST}.json
IMAGE_CONFIG=		b20a53a612d55298b1c4fe27af64c9e41216928120adce6166129fbd0cfb56a2
# in manifest order, lowest layer first; the empty layer 4f4fb700 recurs
IMAGE_LAYERS=		4d88d96e89e537c10a69b755c70c4f2b448950a4749458ab96635289bc066427 \
			1f70668ec85106d31c530661a921c8305172d8c8e1f69699da8c3f7cb7f3ca05 \
			20fe47d719a5270b7307f7ba519599891085b42abd8a8267acb887c4af9403a8 \
			89ff9859e9df666e4784703d13a19fad0af9c35a59f97f3971336fdaaf1b6a65 \
			f9e49d852d755509a6b1aaf519f97985b727012b0523815498a797e50959a34e \
			2f9fe82368dc913265235ebe778cf875194c46bc545afa1aa59c9f5c968e344b \
			52a3782a2183fd7cbf18e61e4378a3b3f56961296bc8c8c9c465fae7e00a0cc0 \
			dc65b5e6c1e33d310159d8ff3e274c940ffcdd221a565a1ab73079d8c577f77a \
			3fed00a5259eb2f5056e5520e039f15646d3688605f9eb4fd140e62485e74576 \
			fefa7c5320e3411c53fcad8a808b943ca58e76d6d2ffc9decfe7661376c0af66 \
			794327ff61e90775bb69d89c379ca987909a42531958f5664d29bde8b9112dfb \
			1b452f0bf3f2e20e5fff437d8bd300f16adbdd0219485f7717fe9730de2d16e2 \
			4f4fb700ef54461cfa02571ae0db9a0dc1e0cdb5577484a6d75e68dc38e8acc1 \
			ecffdef9e7e58b11d890b8b03ebd3d4981da396f5af6ea726b40b7070199da14 \
			63d11a39f2475d41804a0c48d8f40cb2e2691065c545d714ddc46ab4add93797 \
			97645790faf496bba873fa743a69b572176dbd5d6d6cc556145238225c924903 \
			c25afe248bd8d30675351687fd6afba5841e7dff20630e7e54c04ccd18d22857 \
			77d5ed6a551d63fa070dd941c039dc49d2b9d44a389f77bf293ae78acc74b632 \
			4f4fb700ef54461cfa02571ae0db9a0dc1e0cdb5577484a6d75e68dc38e8acc1 \
			ab4b093011b9cf950c88d27e1cb1f4f9a38348a241837c33e520fb6e0aff6b57 \
			153f83a30bc0076ab8155b3ebe7a48bbadd521b799beaab63f00f49003d22231 \
			d981b4b541c48dade24dc19b4e17c75a790d18809975d2fd5b1d51eca5f80787 \
			9e8373714cc4c0702e7dfacda6b8562fe4a67bd539a3e52a7ef1dd8b9eed4d4b \
			737ea1da303a4a406024087eac65fc81a51fb41f322908884394b9fb42bbde2c \
			c576b00ec179537caf39d48488eebe57f0e78cb82c8ff5932b560fa8205cd52a \
			021fd7c911edb113a4cad65cdb4db0c7832934e78dd276a1469cfc70762df882 \
			12050fff7cd9e756a59afe5f88e75078bfcf6aecefa6906d8da9fb42e0551cc8 \
			afe2615108164ef49306d166771f2f9d357ff03cc1d247d4c79c2ddb40788584 \
			f1d97a0bd7c9abfc4c87d6bfbd9b61f2a13ec7e862402871d73fb93128bb8049 \
			d8259e3d330f739166c0d9806e7d028b6ab72d54f202a9d6ddb2d11b98f25d16 \
			062aac0aaf9ca7ae0a5f712342cc884e6726c3070fe9b8b830ad68dadf739335 \
			a259386925b817deb1b1c9c41c16ab953244c76346dabccbc00678563d1c7e64 \
			4f4fb700ef54461cfa02571ae0db9a0dc1e0cdb5577484a6d75e68dc38e8acc1 \
			067575b7ada938b7a918e58ac50b49068710bb5e923a32fad0fdf88d45bed87a \
			9de0d4fc482f340cc7f45998304e03df53e0cf3a719b530b4eacd45fe3330b83 \
			e07f72cf11bcd15d6f99e6396f403c3ce683a0b4ec3693189a01041a4832a25b \
			4bdf31ab1cf50628c3c459c015a84a28ffbd450bf0ed1a3850bbc7f38cc410c9 \
			ca48addb3b6504fe130c0aa3ebb5fe7f7e0fded8b879e3628234a287f530be0b \
			4f4fb700ef54461cfa02571ae0db9a0dc1e0cdb5577484a6d75e68dc38e8acc1 \
			4f4fb700ef54461cfa02571ae0db9a0dc1e0cdb5577484a6d75e68dc38e8acc1 \
			4f4fb700ef54461cfa02571ae0db9a0dc1e0cdb5577484a6d75e68dc38e8acc1
IMAGE_BLOBS=		${IMAGE_CONFIG} ${IMAGE_LAYERS}
IMAGE_DIR=		${DISTDIR}/${DIST_SUBDIR}
IMAGE_ENV=		${SETENV} IMAGE_REPO=${IMAGE_REPO} \
			IMAGE_DIR=${IMAGE_DIR} IMAGE_MANIFEST=${IMAGE_MANIFEST} \
			IMAGE_BLOBS="${IMAGE_BLOBS}"

# The image root: a Linux tree for a Linuxulator chroot, kept beside
# /compat/linux.  Its shebangs and libraries are its own.
VLLM_ROOT=	/compat/vllm-qwen4
VLLM_CACHE=	/var/cache/vllm-qwen4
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
	${CP} ${WRKDIR}/root/usr/share/doc/cuda-cudart-13-2/copyright \
		${LICENSE_FILE_NVCUDA}

# the image environment is read on the host, with the host's Python
post-patch:
	${REINPLACE_CMD} -e 's,python3 -I,${PYTHON_CMD} -I,' ${WRKSRC}/vllmroot.sh

do-install:
	${MKDIR} ${STAGEDIR}${PREFIX}/libexec/vllm-qwen4 \
	    ${STAGEDIR}${ETCDIR} ${STAGEDIR}${VLLM_CACHE}/cache \
	    ${STAGEDIR}${VLLM_CACHE}/triton ${STAGEDIR}${VLLM_ROOT:H}
	${INSTALL_SCRIPT} ${WRKSRC}/vllmroot.sh ${WRKSRC}/vllm-qwen4.sh \
	    ${FILESDIR}/rank-wait.sh ${STAGEDIR}${PREFIX}/libexec/vllm-qwen4/
	${INSTALL_DATA} ${IMAGE_DIR}/sha256_${IMAGE_CONFIG} \
	    ${STAGEDIR}${PREFIX}/libexec/vllm-qwen4/config.json
	${INSTALL_DATA} ${WRKSRC}/vllm-qwen4.env \
	    ${STAGEDIR}${ETCDIR}/vllm-qwen4.env.sample
# the mount points vllmroot.sh and the rc script use
	${MKDIR} ${WRKDIR}/root/opt/shim ${WRKDIR}/root/models \
	    ${WRKDIR}/root/usr/local/nvidia/lib64 ${WRKDIR}/root/root/.cache \
	    ${WRKDIR}/root/root/.triton ${WRKDIR}/root/dev \
	    ${WRKDIR}/root/proc ${WRKDIR}/root/sys
	${MV} ${WRKDIR}/root ${STAGEDIR}${VLLM_ROOT}
	cd ${STAGEDIR} && ${FIND} .${VLLM_ROOT} \( -type f -o -type l \) | \
	    ${SED} -e 's,^\.,,' >> ${TMPPLIST}
	cd ${STAGEDIR} && ${FIND} .${VLLM_ROOT:H} -type d | \
	    ${SED} -e 's,^\.,@dir ,' >> ${TMPPLIST}
# vllmroot.sh copies the CUDA shim into the root at start
	${ECHO_CMD} "@postunexec rm -f ${VLLM_ROOT}/opt/shim/shim.so" >> ${TMPPLIST}

.include <bsd.port.mk>
