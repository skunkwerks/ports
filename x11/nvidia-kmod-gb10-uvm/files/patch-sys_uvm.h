--- sys/uvm.h.orig
+++ sys/uvm.h
@@ -659,7 +659,7 @@ NV_STATUS uvm_vas_create_external_range(struct uvm_va_space *vas, uint64_t base,
 NV_STATUS uvm_vas_map_external_allocation(struct uvm_va_space *vas, UVM_MAP_EXTERNAL_ALLOCATION_PARAMS *p);
 NV_STATUS uvm_vas_map_external_sparse(struct uvm_va_space *vas, UVM_MAP_EXTERNAL_SPARSE_PARAMS *p);
 NV_STATUS uvm_vas_unmap_external(struct uvm_va_space *vas, UVM_UNMAP_EXTERNAL_PARAMS *p);
-NV_STATUS uvm_vas_free(struct uvm_va_space *vas, uint64_t base, uint64_t length);
+NV_STATUS uvm_vas_free(struct uvm_va_space *vas, uint64_t base);
 NV_STATUS uvm_vas_validate(struct uvm_va_space *vas, uint64_t base, uint64_t length);
 NV_STATUS uvm_vas_map_dynamic_parallelism(struct uvm_va_space *vas, UVM_MAP_DYNAMIC_PARALLELISM_REGION_PARAMS *p);
 NV_STATUS uvm_vas_create_managed(struct uvm_va_space *vas, uint64_t start, uint64_t size,
