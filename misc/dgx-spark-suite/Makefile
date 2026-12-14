PORTNAME=	dgx-spark-suite
DISTVERSION=	20261212
CATEGORIES=	misc

MAINTAINER=	dch@FreeBSD.org
COMMENT=	GPU driver stack, vLLM server and exporter for the NVIDIA DGX Spark
WWW=		https://github.com/cloudbsdorg/nvidia-gb10-freebsd

IGNORE_FreeBSD_14=	requires FreeBSD 16.0-CURRENT
IGNORE_FreeBSD_15=	requires FreeBSD 16.0-CURRENT
ONLY_FOR_ARCHS=	aarch64
ONLY_FOR_ARCHS_REASON=	the NVIDIA GB10 is an arm64 SoC

RUN_DEPENDS=	dgx-spark-prometheus>0:net-mgmt/dgx-spark-prometheus \
		linux-vllm-gb10>0:misc/vllm-gb10 \
		linux-vllm-qwen4>0:misc/vllm-qwen4 \
		nvidia-kmod-gb10-uvm>0:x11/nvidia-kmod-gb10-uvm \
		nvidia-kmod-gb10>=580.178.04:x11/nvidia-kmod-gb10 \
		vllm-rs>0:misc/vllm-rs

USES=		metaport

.include <bsd.port.mk>
