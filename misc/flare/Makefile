PORTNAME=	flare
DISTVERSIONPREFIX=	v
DISTVERSION=	0.7.6
PORTREVISION=	2
CATEGORIES=	misc linux
MASTER_SITES=	${UBUNTU_POOL}/g/glibc/:glibc \
		${UBUNTU_POOL}/g/gcc-13/:gcc13 \
		${UBUNTU_POOL}/g/gcc-14/:gcc14 \
		${UBUNTU_POOL}/l/linux/:linux \
		LOCAL/dch/dgx:glibc,gcc13,gcc14,linux
PKGNAMEPREFIX=	linux-
DISTFILES=	libc6_${UBUNTU_GLIBC}_arm64.deb:glibc \
		libc6-dev_${UBUNTU_GLIBC}_arm64.deb:glibc \
		libgcc-13-dev_${UBUNTU_GCC13}_arm64.deb:gcc13 \
		libstdc++-13-dev_${UBUNTU_GCC13}_arm64.deb:gcc13 \
		libgcc-s1_${UBUNTU_GCC14}_arm64.deb:gcc14 \
		linux-libc-dev_${UBUNTU_LINUX}_arm64.deb:linux
EXTRACT_ONLY=	${DISTFILES:C/:[^:]+$//:N*.deb}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	NVIDIA Flare inference engine in a Linux root, for the NVIDIA GB10
WWW=		https://github.com/NVIDIA/hyperflare-inference

LICENSE=	APACHE20 GPLv3RLE LGPL21
LICENSE_COMB=	multi
LICENSE_FILE_APACHE20=	${WRKSRC}/LICENSE

ONLY_FOR_ARCHS=	aarch64
ONLY_FOR_ARCHS_REASON=	runs on the NVIDIA GB10 GPU through its Linux CUDA driver

BUILD_DEPENDS=	${RUST_LIBRARY_LOCK}:lang/${RUST_DEFAULT} \
		cmake:devel/cmake-core \
		protoc:devel/protobuf
RUN_DEPENDS=	flare-roced>0:misc/flare-roced \
		nvidia-kmod-gb10>=620.85.02:x11/nvidia-kmod-gb10

USES=		cargo gmake
USE_GITHUB=	yes
GH_ACCOUNT=	NVIDIA
GH_PROJECT=	hyperflare-inference
USE_RC_SUBR=	flare

# Flare dlopens NVIDIA's Linux libcuda, so it is a Linux binary.  It is
# cross-built with this rustc: std for aarch64-unknown-linux-gnu from
# rust-src (-Zbuild-std), C and C++ with base clang, linked by lld
# against the glibc and gcc runtime of Ubuntu 24.04, the same glibc as
# the root it runs in.
CARGO_CARGOLOCK=	${WRKSRC}/flare-cli/Cargo.lock
CARGO_CARGOTOML=	${WRKSRC}/flare-cli/Cargo.toml
CARGO_BUILD_ARGS=	--bin=flare --target=${FLARE_TARGET} \
			-Zbuild-std=std,panic_abort
CARGO_INSTALL=		no
CARGO_TEST=		no
# CARGO_ENCODED_RUSTFLAGS wins over the RUSTFLAGS of cargo.mk, whose
# -C linker=cc would link the Linux binary with the FreeBSD toolchain
CARGO_ENV+=		AR_${FLARE_TARGET:S/-/_/g}=${AR} \
			CARGO_ENCODED_RUSTFLAGS=-Clinker=${XBIN}/xcc \
			CC_${FLARE_TARGET:S/-/_/g}=${XBIN}/xcc \
			CFLAGS_${FLARE_TARGET:S/-/_/g}=-pipe \
			CMAKE_TOOLCHAIN_FILE_${FLARE_TARGET:S/-/_/g}=${XBIN}/linux-aarch64.cmake \
			CXX_${FLARE_TARGET:S/-/_/g}=${XBIN}/xcxx \
			CXXFLAGS_${FLARE_TARGET:S/-/_/g}=-pipe \
			PROTOC=${LOCALBASE}/bin/protoc \
			RUSTC_BOOTSTRAP=1
# upstream's release profile and the cc crate's -O3: the LTO of the ports
# framework (fat, one codegen unit, panic=abort) and ports CFLAGS make
# decoding about 11% slower
LTO_UNSAFE=		yes

SUB_FILES=	linux-aarch64.cmake pkg-message xcc xcxx
SUB_LIST=	AR=${AR} \
		FLARE_ROOT=${FLARE_ROOT} \
		SYSROOT=${SYSROOT} \
		XBIN=${XBIN}

FLARE_ROOT=	/compat/flare
FLARE_TARGET=	aarch64-unknown-linux-gnu
SYSROOT=	${WRKDIR}/sysroot
XBIN=		${WRKDIR}/xbin

RUST_LIBRARY_LOCK=	${LOCALBASE}/lib/rustlib/src/rust/library/Cargo.lock

# Ubuntu 24.04 (noble) arm64 debs: libc6 and libgcc-s1 are the runtime
# root, all of them the build sysroot.  They are on LOCAL/dch/dgx too, as
# superseded updates leave the pool; "~" is spelled %7E, which the
# framework cannot checksum.  The root ships glibc (LGPL21) and
# libgcc_s (GPLv3RLE); the kernel headers are used only to build
UBUNTU_POOL=	http://ports.ubuntu.com/ubuntu-ports/pool/main
UBUNTU_GLIBC=	2.39-0ubuntu8.13
UBUNTU_GCC13=	13.3.0-6ubuntu2%7E24.04.2
UBUNTU_GCC14=	14.2.0-4ubuntu2%7E24.04.2
UBUNTU_LINUX=	6.8.0-155.155
UBUNTU_ROOT=	libc6_${UBUNTU_GLIBC}_arm64.deb \
		libgcc-s1_${UBUNTU_GCC14}_arm64.deb
UBUNTU_DEBS=	${DISTFILES:M*.deb\:*:C/:[a-z0-9]+$//}

post-extract:
.for d in ${UBUNTU_DEBS}
	@${MKDIR} ${SYSROOT}
	${TAR} -xOf ${DISTDIR}/${d} 'data.tar.*' | \
	    ${TAR} -xf - -C ${SYSROOT}
.endfor
.for d in ${UBUNTU_ROOT}
	@${MKDIR} ${WRKDIR}/root
	${TAR} -xOf ${DISTDIR}/${d} 'data.tar.*' | \
	    ${TAR} -xf - -C ${WRKDIR}/root
.endfor
# usr-merged: base-files would make these links
.for l in bin lib sbin
	${LN} -sf usr/${l} ${SYSROOT}/${l}
	${LN} -sf usr/${l} ${WRKDIR}/root/${l}
.endfor

# upstream stamps the release version at release time
post-patch:
	${REINPLACE_CMD} -e '/^name = "flare-cli"$$/{n;s/^version = .*/version = "${DISTVERSION}"/;}' \
	    ${WRKSRC}/flare-cli/Cargo.toml ${WRKSRC}/flare-cli/Cargo.lock

pre-configure:
	@${MKDIR} ${XBIN}
	${INSTALL_SCRIPT} ${WRKDIR}/xcc ${WRKDIR}/xcxx ${XBIN}/
	${INSTALL_DATA} ${WRKDIR}/linux-aarch64.cmake ${XBIN}/

do-install:
	@${MKDIR} ${STAGEDIR}${FLARE_ROOT:H}
	${MKDIR} ${WRKDIR}/root/opt/flare ${WRKDIR}/root/models \
	    ${WRKDIR}/root/usr/local/nvidia/lib64 ${WRKDIR}/root/root \
	    ${WRKDIR}/root/run/flare-roce ${WRKDIR}/root/dev \
	    ${WRKDIR}/root/proc ${WRKDIR}/root/sys ${WRKDIR}/root/tmp
	${CHMOD} 1777 ${WRKDIR}/root/tmp
	${INSTALL_PROGRAM} ${CARGO_TARGET_DIR}/${FLARE_TARGET}/release/flare \
	    ${WRKDIR}/root/opt/flare/
	${INSTALL_DATA} ${FILESDIR}/root/etc/* ${WRKDIR}/root/etc/
	${MKDIR} ${WRKDIR}/root/usr/share/doc/flare
	${INSTALL_DATA} ${WRKSRC}/LICENSE ${WRKSRC}/NOTICE \
	    ${WRKDIR}/root/usr/share/doc/flare/
	${MV} ${WRKDIR}/root ${STAGEDIR}${FLARE_ROOT}
	cd ${STAGEDIR} && ${FIND} .${FLARE_ROOT} \( -type f -o -type l \) | \
	    ${SED} -e 's,^\.,,' >> ${TMPPLIST}
	cd ${STAGEDIR} && ${FIND} .${FLARE_ROOT:H} -type d | \
	    ${SED} -e 's,^\.,@dir ,' >> ${TMPPLIST}
# the rc script copies the CUDA shim in at start
	${ECHO_CMD} "@postunexec rm -f ${FLARE_ROOT}/opt/flare/shim.so" >> ${TMPPLIST}

.include <bsd.port.pre.mk>

# cargo.mk would have zstd-sys and onig_sys use the host's libraries
CARGO_ENV:=	${CARGO_ENV:NZSTD_SYS_USE_PKG_CONFIG=*:NRUSTONIG_SYSTEM_LIBONIG=*}

# Makefile.crates also lists the crates of std, from the rust-src of
# lang/rust; redo it after a rust update with: make _crates

_crates: extract
	${_CARGO_AWK} ${SCRIPTSDIR}/cargo-crates.awk ${CARGO_CARGOLOCK} \
	    ${RUST_LIBRARY_LOCK} | ${SED} -e 's/^CARGO_CRATES=//' \
	    -e 's/^[[:space:]]*//' -e 's/[[:space:]]*\\$$//' | \
	    ${SORT} -u | ${AWK} 'NR==1{printf "CARGO_CRATES=\t%s", $$0; next} \
	    {printf " \\\n\t\t%s", $$0} END{print ""}' > ${MASTERDIR}/Makefile.crates

.include <bsd.port.post.mk>
