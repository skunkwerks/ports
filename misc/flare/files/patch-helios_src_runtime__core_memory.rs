--- helios/src/runtime_core/memory.rs.orig
+++ helios/src/runtime_core/memory.rs
@@ -388,9 +388,11 @@ impl LinuxMemInfo {
             }
             *target = Some(kib.checked_mul(1024)?);
         }
+        // Kernels without MemAvailable (before Linux 3.14, FreeBSD's linprocfs before
+        // 8623cbf4dda1) report only MemFree: use it, the safe lower bound.
         Some(Self {
             free: free?,
-            available: available?,
+            available: available.or(free)?,
             cached: cached?,
         })
     }
