--- src/cpuset.c.orig	2026-11-25 20:54:46 UTC
+++ src/cpuset.c
@@ -56,7 +56,11 @@ void ha_cpuset_and(struct hap_cpuset *dst, struct hap_
 	CPU_AND(&dst->cpuset, &dst->cpuset, &src->cpuset);
 
 #elif defined(CPUSET_USE_FREEBSD_CPUSET)
+#if defined(CPU_ALLOC)
+	CPU_AND(&dst->cpuset, &dst->cpuset, &src->cpuset);
+#else
 	CPU_AND(&dst->cpuset, &src->cpuset);
+#endif
 
 #elif defined(CPUSET_USE_ULONG)
 	dst->cpuset &= src->cpuset;
