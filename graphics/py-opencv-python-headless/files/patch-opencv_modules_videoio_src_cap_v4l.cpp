-- Fix build on FreeBSD: <sys/videoio.h> from the base video(4) framework
-- uses u_int32_t rather than Linux's __u32, but cap_v4l.cpp uses __u32
-- throughout.  Alias it the same way the code already does for OpenBSD.

--- opencv/modules/videoio/src/cap_v4l.cpp.orig	2026-07-17 12:55:59 UTC
+++ opencv/modules/videoio/src/cap_v4l.cpp
@@ -236,7 +236,7 @@
 #include <sys/videoio.h>
 #endif
 
-#ifdef __OpenBSD__
+#if defined(__OpenBSD__) || defined(__FreeBSD__)
 typedef uint32_t __u32;
 #endif
 
