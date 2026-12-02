--- vllm-qwen38.sh.orig	2026-11-26 22:16:08 UTC
+++ vllm-qwen38.sh	2026-11-26 22:16:21 UTC
@@ -7,7 +7,7 @@
 # READ_MODE=bounce (default here) makes the b12x loader read through liburing (uring_emu.so); its own
 # choice, "auto", picks GPUDirect Storage on this stack, which has no cuFile (cuFile error 5027).
 S=$(cd "$(dirname "$0")" && pwd)
-M=/models/hf/Qwen3.8-Flash-Next-FP4-Local
+M=${VLLM_MODEL:-/models/hf/Qwen3.8-Flash-Next-FP4-Local}
 VLLM_ENV_FILE=${VLLM_ENV_FILE:-$S/vllm-qwen38.env} exec sh $S/vllmroot.sh vllm serve $M \
     --served-model-name qwen38 nvidia/Qwen3.8-Flash-Next-FP4-Local \
     --host ${HOST:-127.0.0.1} --port ${PORT:-8000} \
