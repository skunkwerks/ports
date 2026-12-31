--- helios/src/async_transfer/io_backend.rs.orig
+++ helios/src/async_transfer/io_backend.rs
@@ -628,7 +628,25 @@ impl IoBackend for PreadBackend {
 pub fn from_direct_files(files: Vec<File>) -> io::Result<Box<dyn IoBackend>> {
     #[cfg(target_os = "linux")]
     {
-        Ok(Box::new(linux_uring::IoUringBackend::new(files)?))
+        // Without io_uring (FreeBSD's Linuxulator, seccomp) read with pread instead;
+        // FLARE_IO_BACKEND=pread forces it.
+        let forced = std::env::var("FLARE_IO_BACKEND").is_ok_and(|v| v == "pread");
+        let spare = files
+            .iter()
+            .map(File::try_clone)
+            .collect::<io::Result<Vec<File>>>()?;
+        if forced {
+            return Ok(Box::new(PreadBackend::new(spare)));
+        }
+        match linux_uring::IoUringBackend::new(files) {
+            Ok(backend) => Ok(Box::new(backend)),
+            Err(e) if matches!(e.raw_os_error(), Some(libc::ENOSYS | libc::EPERM)) => {
+                static NOTED: std::sync::Once = std::sync::Once::new();
+                NOTED.call_once(|| eprintln!("io_uring unavailable ({e}); reading with pread"));
+                Ok(Box::new(PreadBackend::new(spare)))
+            }
+            Err(e) => Err(e),
+        }
     }
     #[cfg(not(target_os = "linux"))]
     {
