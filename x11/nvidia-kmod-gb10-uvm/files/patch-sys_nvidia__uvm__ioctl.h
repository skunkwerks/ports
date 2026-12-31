--- sys/nvidia_uvm_ioctl.h.orig
+++ sys/nvidia_uvm_ioctl.h
@@ -309,8 +309,8 @@ typedef struct {
 	NV_STATUS	rmStatus;		/* OUT */
 } UVM_REGISTER_CHANNEL_PARAMS;
 
+/* driver 595 dropped the leading gpuUuid (it was never used for the lookup) */
 typedef struct {
-	NvProcessorUuid	gpuUuid;		/* IN (unused for lookup) */
 	NvHandle	hClient;		/* IN */
 	NvHandle	hChannel;		/* IN */
 	NV_STATUS	rmStatus;		/* OUT */
@@ -380,13 +380,17 @@ typedef struct {
 typedef UVM_MAP_EXTERNAL_SPARSE_PARAMS UVM_UNMAP_EXTERNAL_PARAMS;
 typedef UVM_MAP_EXTERNAL_SPARSE_PARAMS UVM_MAP_DYNAMIC_PARALLELISM_REGION_PARAMS;
 
+/* driver 595 dropped length: the range is named by its first address */
+typedef struct {
+	NvU64		base UVM_ALIGN8;	/* IN */
+	NV_STATUS	rmStatus;		/* OUT */
+} UVM_FREE_PARAMS;
+
 typedef struct {
 	NvU64		base UVM_ALIGN8;	/* IN */
 	NvU64		length UVM_ALIGN8;	/* IN */
 	NV_STATUS	rmStatus;		/* OUT */
-} UVM_FREE_PARAMS;
-
-typedef UVM_FREE_PARAMS UVM_VALIDATE_VA_RANGE_PARAMS;
+} UVM_VALIDATE_VA_RANGE_PARAMS;
 
 /* 5.6 semaphore pools */
 typedef struct {
