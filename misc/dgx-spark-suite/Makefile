PORTNAME=	dgx-spark-suite
DISTVERSION=	20261127
CATEGORIES=	misc

MAINTAINER=	dch@FreeBSD.org
COMMENT=	GPU driver stack and vLLM server for the NVIDIA DGX Spark
WWW=		https://github.com/cloudbsdorg/nvidia-gb10-freebsd

ONLY_FOR_ARCHS=	aarch64
ONLY_FOR_ARCHS_REASON=	the NVIDIA GB10 is an arm64 SoC

RUN_DEPENDS=	linux-vllm-gb10>0:misc/vllm-gb10 \
		nvidia-kmod-gb10-uvm>0:x11/nvidia-kmod-gb10-uvm \
		nvidia-kmod-gb10>=580.178.04:x11/nvidia-kmod-gb10

USES=		metaport

.include <bsd.port.mk>
