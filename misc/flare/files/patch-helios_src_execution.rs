--- helios/src/execution.rs.orig
+++ helios/src/execution.rs
@@ -18,6 +18,9 @@ pub use readiness::{MAX_READINESS_INTERVALS, ReadinessIntervals};
 pub mod rendezvous;
 #[cfg(feature = "roce")]
 pub mod roce;
+#[cfg(feature = "roce")]
+pub mod roced;
+pub mod roced_proto;
 pub mod roce_proxy;
 pub mod roce_fabric;
 mod sleep;
