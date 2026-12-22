--- helios/src/runtime_core/mod.rs.orig
+++ helios/src/runtime_core/mod.rs
@@ -7992,14 +7992,31 @@ unsafe fn reserve_mapped_host_vmas(
             if cancel.load(Ordering::Relaxed) {
                 return Ok(ReservedMappedHostVmas::default());
             }
-            let mapped = libc::mmap(
-                span_addr as Handle,
-                span_bytes,
-                libc::PROT_READ | libc::PROT_WRITE,
-                libc::MAP_PRIVATE | libc::MAP_ANONYMOUS | libc::MAP_FIXED_NOREPLACE,
-                -1,
-                0,
-            );
+            // With FLARE_ROCED, the span holding the RoCE region comes from a file the helper
+            // process maps too.
+            #[cfg(feature = "roce")]
+            let shared = crate::execution::roced::holds_region(span_addr, span_bytes);
+            #[cfg(not(feature = "roce"))]
+            let shared = false;
+            let mapped = if shared {
+                #[cfg(feature = "roce")]
+                {
+                    crate::execution::roced::map_shared_span(span_addr, span_bytes) as Handle
+                }
+                #[cfg(not(feature = "roce"))]
+                {
+                    unreachable!()
+                }
+            } else {
+                libc::mmap(
+                    span_addr as Handle,
+                    span_bytes,
+                    libc::PROT_READ | libc::PROT_WRITE,
+                    libc::MAP_PRIVATE | libc::MAP_ANONYMOUS | libc::MAP_FIXED_NOREPLACE,
+                    -1,
+                    0,
+                )
+            };
             if mapped != span_addr as Handle {
                 let error = std::io::Error::last_os_error();
                 return Err(invalid(format!(
