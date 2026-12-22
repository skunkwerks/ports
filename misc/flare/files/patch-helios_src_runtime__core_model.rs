--- helios/src/runtime_core/model.rs.orig
+++ helios/src/runtime_core/model.rs
@@ -159,6 +159,8 @@ fn roce_spec(
         ctrl_offset: wire.ctrl_offset,
         requires_closed_ring_proxy: core_uses_closed_ring_collectives(core),
     };
+    #[cfg(feature = "roce")]
+    crate::execution::roced::register_region(spec.rank, spec.region_address, spec.region_bytes);
     let within = |address: u64, nbytes: u64, memory: super::format::Memory| {
         core.allocations.iter().any(|a| {
             std::mem::discriminant(&a.memory) == std::mem::discriminant(&memory)
