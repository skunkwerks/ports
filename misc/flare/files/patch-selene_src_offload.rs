--- selene/src/offload.rs.orig
+++ selene/src/offload.rs
@@ -1045,14 +1045,19 @@ pub fn host_pool_budget_from(
 }
 
 pub fn available_memory(meminfo: &str, total: usize) -> Result<usize> {
-    let available = meminfo.lines().find_map(|line| {
-        let mut fields = line.split_whitespace();
-        if fields.next()? != "MemAvailable:" {
-            return None;
-        }
-        let kib = fields.next()?.parse::<usize>().ok()?;
-        (fields.next()? == "kB").then_some(kib)?.checked_mul(1024)
-    });
+    let field = |name: &str| {
+        meminfo.lines().find_map(|line| {
+            let mut fields = line.split_whitespace();
+            if fields.next()? != name {
+                return None;
+            }
+            let kib = fields.next()?.parse::<usize>().ok()?;
+            (fields.next()? == "kB").then_some(kib)?.checked_mul(1024)
+        })
+    };
+    // Kernels without MemAvailable (before Linux 3.14, FreeBSD's linprocfs before
+    // 8623cbf4dda1) report only MemFree: use it, the safe lower bound.
+    let available = field("MemAvailable:").or_else(|| field("MemFree:"));
     available.map(|n| n.min(total)).ok_or_else(|| {
         crate::Error::new("Linux MemAvailable is required to size integrated GPU memory")
     })
