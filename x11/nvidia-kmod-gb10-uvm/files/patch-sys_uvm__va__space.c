--- sys/uvm_va_space.c.orig
+++ sys/uvm_va_space.c
@@ -1574,18 +1574,20 @@ uvm_range_destroy(struct uvm_range *r)
 	free(r, M_NVIDIA_UVM);
 }
 
+/*
+ * UVM_FREE of driver 595 gives no length: it frees the range that starts
+ * at base, whole.  An address inside a range, or in no range, is refused.
+ */
 NV_STATUS
-uvm_vas_free(struct uvm_va_space *vas, uint64_t base, uint64_t length)
+uvm_vas_free(struct uvm_va_space *vas, uint64_t base)
 {
 	struct uvm_range *r;
 	NV_STATUS status = NV_OK;
 
-	if (length == 0 || base + length - 1 < base)
-		return (NV_ERR_INVALID_ADDRESS);
 	sx_xlock(&vas->serialize);
 	sx_slock(&vas->lock);
 	r = uvm_range_find(vas, base);
-	if (r == NULL || r->core.start != base || r->core.end != base + length - 1 ||
+	if (r == NULL || r->core.start != base ||
 	    (r->type != UVM_RANGE_EXTERNAL && r->type != UVM_RANGE_SEMA_POOL && r->type != UVM_RANGE_SKED)) {
 		status = NV_ERR_INVALID_ADDRESS;
 		sx_sunlock(&vas->lock);
