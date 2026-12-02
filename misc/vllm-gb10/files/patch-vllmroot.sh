--- vllmroot.sh.orig	2026-11-26 22:16:08 UTC
+++ vllmroot.sh	2026-11-26 22:16:31 UTC
@@ -9,30 +9,31 @@
 # Extra environment for CMD: put VAR=value lines in $VLLM_ENV_FILE (default: none).
 # D = where the root is, W = the driver repo's work directory, MODELS = mounted read-only at /models.
 S=$(cd "$(dirname "$0")" && pwd)
-D=${D:-$HOME/src/vllm-root}; R=$D/root
+D=${D:-$HOME/src/vllm-root}; R=${R:-$D/root}
 W=${W:-$HOME/src/nvidia-gb10-freebsd/work}
+NVLIB=${NVLIB:-$W/linuxroot/nv}; SHIM=${SHIM:-$W/build-linux-cuda/shim.so}
 MODELS=${MODELS:-$HOME/models}
-m() { mount | grep -q " on $R$2 " || doas mount -t $1 $3 $1 $R$2; }
+m() { mount | grep -q " on $R$2 " || ${DOAS-doas} mount -t $1 $3 $1 $R$2; }
 if [ "${1:-}" = --umount ]; then
-    for p in /dev/shm /dev/fd /dev /sys /proc /models; do doas umount $R$p 2>/dev/null; done
+    for p in /dev/shm /dev/fd /dev /sys /proc /models; do ${DOAS-doas} umount $R$p 2>/dev/null; done
     mount | grep " on $R" ; exit 0
 fi
 mkdir -p $R/usr/local/nvidia/lib64 $R/opt/shim $R/models $R/root/.cache/sa
 # host driver libraries, as the container toolkit would provide them
-for f in $W/linuxroot/nv/libcuda.so* $W/linuxroot/nv/libnvidia-ml.so* $W/linuxroot/nv/libnvidia-nvvm*.so* \
-         $W/linuxroot/nv/libnvidia-ptxjitcompiler.so* $W/linuxroot/nv/libcudadebugger.so*; do
+for f in $NVLIB/libcuda.so* $NVLIB/libnvidia-ml.so* $NVLIB/libnvidia-nvvm*.so* \
+         $NVLIB/libnvidia-ptxjitcompiler.so* $NVLIB/libcudadebugger.so*; do
     [ -e $R/usr/local/nvidia/lib64/$(basename $f) ] || cp -P $f $R/usr/local/nvidia/lib64/
 done
 # the toolkit also provides the unversioned name; b12x's native loader links with -lcuda (LIBRARY_PATH below)
 [ -e $R/usr/local/nvidia/lib64/libcuda.so ] || ln -s libcuda.so.1 $R/usr/local/nvidia/lib64/libcuda.so
-cmp -s $W/build-linux-cuda/shim.so $R/opt/shim/shim.so || cp $W/build-linux-cuda/shim.so $R/opt/shim/shim.so
+cmp -s $SHIM $R/opt/shim/shim.so || cp $SHIM $R/opt/shim/shim.so
 printf '65536\n' > $R/root/.cache/sa/mmap_min_addr.txt; printf 'cuda\n' > $R/root/.cache/sa/comm.txt
 m linprocfs /proc; m linsysfs /sys; m devfs /dev; m fdescfs /dev/fd "-o linrdlnk"; m tmpfs /dev/shm "-o mode=1777"
-mount | grep -q " on $R/models " || doas mount -t nullfs -o ro $MODELS $R/models
+mount | grep -q " on $R/models " || ${DOAS-doas} mount -t nullfs -o ro $MODELS $R/models
 # io_uring stand-in (the Linuxulator has no io_uring_setup): built once, inside the root
 if [ ! -e $R/opt/shim/uring_emu.so ] || [ $S/uring_emu.c -nt $R/opt/shim/uring_emu.so ]; then
-    doas mkdir -p $R/opt/shim/src && doas cp $S/uring_emu.c $R/opt/shim/src/ &&
-    doas chroot $R /usr/bin/cc -O2 -fPIC -shared -pthread -o /opt/shim/uring_emu.so /opt/shim/src/uring_emu.c || exit 1
+    ${DOAS-doas} mkdir -p $R/opt/shim/src && ${DOAS-doas} cp $S/uring_emu.c $R/opt/shim/src/ &&
+    ${DOAS-doas} chroot $R /usr/bin/cc -O2 -fPIC -shared -pthread -o /opt/shim/uring_emu.so /opt/shim/src/uring_emu.c || exit 1
 fi
 # the image's own environment (docker would set it; "env -i" below drops it): everything in the image
 # config except what this script sets itself.  Values with white space are skipped (NVIDIA_REQUIRE_CUDA).
@@ -47,7 +48,7 @@
     wd=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["config"].get("WorkingDir") or "/")' $D/config.json)
 fi
 extra=; [ -n "${VLLM_ENV_FILE:-}" ] && extra=$(grep -v '^#' $VLLM_ENV_FILE | tr '\n' ' ')
-exec doas chroot ${VLLM_CHROOT_USER:+-u $VLLM_CHROOT_USER} $R /usr/bin/env -i -C $wd $imgenv HOME=/root USER=root TERM=${TERM:-dumb} LANG=C.UTF-8 \
+exec ${DOAS-doas} chroot ${VLLM_CHROOT_USER:+-u $VLLM_CHROOT_USER} $R /usr/bin/env -i -C $wd $imgenv HOME=/root USER=root TERM=${TERM:-dumb} LANG=C.UTF-8 \
     PATH=/workspace/vllm:/usr/local/nvidia/bin:/usr/local/cuda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
     LD_LIBRARY_PATH=/usr/local/nvidia/lib:/usr/local/nvidia/lib64:/usr/local/cuda/lib64 \
     LIBRARY_PATH=/usr/local/nvidia/lib64:/usr/local/cuda/lib64/stubs \
