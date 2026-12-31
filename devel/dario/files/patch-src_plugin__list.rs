--- src/plugin_list.rs.orig	2026-12-18 13:17:46 UTC
+++ src/plugin_list.rs
@@ -684,10 +684,10 @@ impl Drop for DirectoryStream {
     }
 }
 
-#[cfg(target_os = "macos")]
+#[cfg(any(target_os = "macos", target_os = "freebsd"))]
 unsafe fn errno_pointer() -> *mut libc::c_int { libc::__error() }
 
-#[cfg(all(unix, not(target_os = "macos")))]
+#[cfg(all(unix, not(any(target_os = "macos", target_os = "freebsd"))))]
 unsafe fn errno_pointer() -> *mut libc::c_int { libc::__errno_location() }
 
 #[cfg(unix)]
