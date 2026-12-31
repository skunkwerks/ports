PORTNAME=	rusty_v8
DISTVERSION=	150.4.0
CATEGORIES=	devel lang
MASTER_SITES=	CRATESIO/v8/v8-${DISTVERSION}${CARGO_CRATE_EXT} \
		CRATESIO/deno_core_icudata/deno_core_icudata-${ICUDATA_V}${CARGO_CRATE_EXT}:icu
DISTFILES=	${CARGO_DIST_SUBDIR}/v8-${DISTVERSION}${CARGO_CRATE_EXT} \
		${CARGO_DIST_SUBDIR}/deno_core_icudata-${ICUDATA_V}${CARGO_CRATE_EXT}:icu

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Prebuilt V8 static library for the Rust v8 crate
WWW=		https://github.com/denoland/rusty_v8

LICENSE=	BSD3CLAUSE MIT
LICENSE_COMB=	multi

ONLY_FOR_ARCHS=	amd64 powerpc64 powerpc64le
ONLY_FOR_ARCHS_REASON=	V8 FreeBSD patches only cover these

BUILD_DEPENDS=	gn:devel/gn

USES=		cargo llvm:min=21 ninja:build python:build

CARGO_BUILD_ARGS=	--features=simdutf --lib
CARGO_INSTALL=		no
CARGO_TEST=		no
CARGO_ENV=		CLANG_BASE_PATH=${LLVM_PREFIX} \
			GN=${LOCALBASE}/bin/gn \
			GN_ARGS="use_glib=false v8_monolithic_for_shared_library=true" \
			LIBCLANG_PATH=${LLVM_PREFIX}/lib \
			NINJA=${NINJA_CMD} \
			V8_FROM_SOURCE=1

BINARY_ALIAS=	ar=${LOCALBASE}/bin/llvm-ar${LLVM_VERSION} \
		c++=${LOCALBASE}/bin/clang++${LLVM_VERSION} \
		cc=${LOCALBASE}/bin/clang${LLVM_VERSION} \
		cpp=${LOCALBASE}/bin/clang-cpp${LLVM_VERSION} \
		ld=${LOCALBASE}/bin/ld.lld${LLVM_VERSION} \
		nm=${LOCALBASE}/bin/llvm-nm${LLVM_VERSION} \
		python3=${PYTHON_CMD}

WRKSRC=		${WRKDIR}/v8-${DISTVERSION}

ICUDATA_V=	0.77.0
V8_LIBDIR=	lib/${PORTNAME}/${DISTVERSION}

PLIST_FILES=	${V8_LIBDIR}/librusty_v8_simdutf.a \
		${V8_LIBDIR}/src_binding_simdutf.rs

.include <bsd.port.options.mk>

.if ${ARCH} == powerpc64
PATCH_DEPENDS=	${LOCALBASE}/sbin/icupkg:devel/icu
ICUDATA_MAJOR=	${ICUDATA_V:R:E}
.endif

post-extract:
	@${MKDIR} ${WRKSRC}/third_party/icu/common
	@${CP} ${WRKDIR}/deno_core_icudata-${ICUDATA_V}/src/icudtl.dat \
		${WRKSRC}/third_party/icu/common

post-patch:
.if ${ARCH} == powerpc64
# ICU refuses data that is not in the host byte order
	@${CP} ${WRKSRC}/third_party/icu/common/icudtl.dat \
		${WRKDIR}/icudt${ICUDATA_MAJOR}l.dat
	@${LOCALBASE}/sbin/icupkg -tb --ignore-deps \
		${WRKDIR}/icudt${ICUDATA_MAJOR}l.dat ${WRKDIR}/icudt${ICUDATA_MAJOR}b.dat
	@${CP} ${WRKDIR}/icudt${ICUDATA_MAJOR}b.dat \
		${WRKSRC}/third_party/icu/common/icudtl.dat
.endif

do-install:
	@${MKDIR} ${STAGEDIR}${PREFIX}/${V8_LIBDIR}
	${INSTALL_DATA} ${CARGO_TARGET_DIR}/release/build/gn_out/obj/librusty_v8.a \
		${STAGEDIR}${PREFIX}/${V8_LIBDIR}/librusty_v8_simdutf.a
	${INSTALL_DATA} ${CARGO_TARGET_DIR}/release/build/gn_out/src_binding.rs \
		${STAGEDIR}${PREFIX}/${V8_LIBDIR}/src_binding_simdutf.rs

.include <bsd.port.mk>
