PORTNAME=	vllm-rs
DISTVERSION=	0.1.0.20261203
CATEGORIES=	misc

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Rust API server front end for vLLM
WWW=		https://github.com/vllm-project/vllm/tree/main/rust

LICENSE=	APACHE20
LICENSE_FILE=	${WRKSRC:H}/LICENSE

BUILD_DEPENDS=	pcre2>0:devel/pcre2

USES=		cargo ssl
USE_GITHUB=	yes
GH_ACCOUNT=	vllm-project
GH_PROJECT=	vllm
# first commit of vllm#71659 (Qwen4 MoE): its msgpack engine protocol
# matches the vLLM of misc/vllm-qwen4, and later main fails to decode its
# outputs
GH_TAGNAME=	617cd86b6775

CARGO_INSTALL_PATH=	src/cmd
# static: vLLM runs it inside its Linux root, which has no FreeBSD
# libraries.  An explicit target keeps crt-static off the proc-macros.
CARGO_ENV+=		CARGO_BUILD_TARGET=${ARCH:S/amd64/x86_64/}-unknown-${OPSYS:tl} \
			OPENSSL_STATIC=1 \
			VLLM_RS_BUILD_VERSION=0.1.0+g${GH_TAGNAME}

RUSTFLAGS+=	-C target-feature=+crt-static

WRKSRC_SUBDIR=	rust

PLIST_FILES=	bin/vllm-rs

.include <bsd.port.pre.mk>

# bundled oniguruma and zstd: devel/oniguruma has no static library,
# and pcre2 links with the static one of devel/pcre2
CARGO_ENV:=	${CARGO_ENV:NRUSTONIG_SYSTEM_LIBONIG=*:NZSTD_SYS_USE_PKG_CONFIG=*}

.include <bsd.port.post.mk>
