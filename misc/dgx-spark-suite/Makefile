PORTNAME=	dgx-spark-suite
DISTVERSION=	20261223
PORTREVISION=	1
CATEGORIES=	misc

MAINTAINER=	dch@FreeBSD.org
COMMENT=	GPU stack with vLLM, Flare, llama.cpp and exporter for the DGX Spark
WWW=		https://github.com/cloudbsdorg/nvidia-gb10-freebsd

IGNORE_FreeBSD_14=	requires FreeBSD 16.0-CURRENT
IGNORE_FreeBSD_15=	requires FreeBSD 16.0-CURRENT
ONLY_FOR_ARCHS=	aarch64
ONLY_FOR_ARCHS_REASON=	the NVIDIA GB10 is an arm64 SoC

RUN_DEPENDS=	dgx-spark-prometheus>0:net-mgmt/dgx-spark-prometheus \
		flare-roced>0:misc/flare-roced \
		linux-flare>0:misc/flare \
		linux-llama-cpp-cuda>0:misc/llama-cpp-cuda \
		linux-vllm-gb10>0:misc/vllm-gb10 \
		linux-vllm-qwen4>0:misc/vllm-qwen4 \
		nvidia-kmod-gb10-uvm>0:x11/nvidia-kmod-gb10-uvm \
		nvidia-kmod-gb10>=620.85.02:x11/nvidia-kmod-gb10 \
		vllm-rs>0:misc/vllm-rs

USES=		metaport

.include <bsd.port.mk>
