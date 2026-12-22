--- sys/nvidia_uvm_rm.h.orig
+++ sys/nvidia_uvm_rm.h
@@ -43,13 +43,14 @@ typedef struct {
 	NvHandle	hSmcPartRef;
 } UvmGpuClientInfo;
 
-/* UvmGpuConfComputeCaps (2) */
+/* UvmGpuConfComputeCaps (3; 2 before RM 620) */
 typedef struct {
 	NvBool	bConfComputingEnabled;
 	NvBool	bKeyRotationEnabled;
+	NvBool	bmsaiEnabled;		/* RM 620 */
 } UvmGpuConfComputeCaps;
 
-/* UvmGpuInfo (240, align 8) */
+/* UvmGpuInfo (288, align 8; 240 before RM 620) */
 #define	UVM_GPU_NAME_LENGTH	0x40
 typedef struct {
 	char		name[UVM_GPU_NAME_LENGTH];	/* @0 */
@@ -87,15 +88,26 @@ typedef struct {
 	NvBool		cdmmEnabled;			/* @226 */
 	NvBool		nvlDirectConnect;		/* @227 */
 	NvU64		nvlDirectConnectMemoryWindowStart; /* @232 */
+	NvBool		gpuArchIsZeroFb;		/* @240 RM 620: no vidmem (GB10) */
+	struct {					/* @248 RM 620 */
+		NvBool	bSupported;		/* @248 */
+		NvU64	flaStart;		/* @256 */
+		NvU64	flaSize;		/* @264 */
+		NvU64	dmaAddrBase;		/* @272 */
+		NvBool	bIdentityDmaMap;	/* @280 */
+	} flaWindowForCpuMemNode;
 } UvmGpuInfo;
 
 /* UvmGpuInfo.virtMode */
 enum { UVM_VIRT_MODE_NONE = 0, UVM_VIRT_MODE_LEGACY = 1,
 	UVM_VIRT_MODE_SRIOV_HEAVY = 2, UVM_VIRT_MODE_SRIOV_STANDARD = 3 };
 /* UvmGpuInfo.sysmemLink, UvmGpuP2PCapsParams.p2pLink */
-enum { UVM_LINK_TYPE_NONE = 0, UVM_LINK_TYPE_PCIE = 1, UVM_LINK_TYPE_NVLINK_1 = 2,
-	UVM_LINK_TYPE_NVLINK_2 = 3, UVM_LINK_TYPE_NVLINK_3 = 4, UVM_LINK_TYPE_NVLINK_4 = 5,
-	UVM_LINK_TYPE_NVLINK_5 = 6, UVM_LINK_TYPE_C2C = 7 };
+/* RM 595 put PCIE_BAR1 at 2 (the NVLINK values and C2C one higher than in RM 580);
+   RM 620 added NVLINK_6 before C2C, which is 9 now */
+enum { UVM_LINK_TYPE_NONE = 0, UVM_LINK_TYPE_PCIE = 1, UVM_LINK_TYPE_PCIE_BAR1 = 2,
+	UVM_LINK_TYPE_NVLINK_1 = 3, UVM_LINK_TYPE_NVLINK_2 = 4, UVM_LINK_TYPE_NVLINK_3 = 5,
+	UVM_LINK_TYPE_NVLINK_4 = 6, UVM_LINK_TYPE_NVLINK_5 = 7, UVM_LINK_TYPE_NVLINK_6 = 8,
+	UVM_LINK_TYPE_C2C = 9 };
 
 /* UvmGpuCaps (8) */
 typedef struct {
@@ -159,7 +171,7 @@ typedef struct {
 } UvmGpuNvlinkInfo;
 
 /*
- * UvmGpuCopyEngineCaps (8): nine one-bit flags packed from bit 0 upward,
+ * UvmGpuCopyEngineCaps (8): ten one-bit flags packed from bit 0 upward,
  * then the physical-engine mask.  Kept as a plain 16-bit word (no
  * bitfields) so the layout is the compiler-independent one.
  */
@@ -178,6 +190,7 @@ typedef struct {
 #define	UVM_CE_CAP_NVLINK_P2P	(1u << 6)
 #define	UVM_CE_CAP_P2P		(1u << 7)
 #define	UVM_CE_CAP_SECURE	(1u << 8)
+#define	UVM_CE_CAP_SCRUB	(1u << 9)	/* RM 595 */
 #define	UVM_CE_CAP_HAS(c, bit)	(((c)->flags & UVM_CE_CAP_##bit) != 0)
 
 #define	UVM_COPY_ENGINE_COUNT_MAX	64
@@ -228,7 +241,8 @@ typedef struct {
 	NvU32		kind;			/* @0 */
 	NvBool		sysmem;			/* @4 */
 	NvBool		egm;			/* @5 */
-	NvBool		deviceDescendant;	/* @6 */
+	NvBool		fabricmem;		/* @6 RM 620 */
+	NvBool		deviceDescendant;	/* @7; @6 before RM 620 */
 	NvU64		pageSize;		/* @8 */
 	NvBool		contig;			/* @16 */
 	NvU64		physAddr;		/* @24 */
@@ -244,8 +258,8 @@ typedef struct {
 	UvmGpuMemoryInfo resourceInfo;		/* @24 */
 } UvmGpuChannelResourceInfo;
 
-/* UvmGpuChannelInstanceInfo (1120) */
-#define	UVM_GPU_CHANNEL_MAX_RESOURCES	13
+/* UvmGpuChannelInstanceInfo (1216; 1128 in RM 595, which added the token; 1120 before) */
+#define	UVM_GPU_CHANNEL_MAX_RESOURCES	14	/* 13 before RM 620 */
 typedef struct {
 	NvU64		base;			/* @0 instance block physical address */
 	NvBool		sysmem;			/* @8 */
@@ -257,13 +271,15 @@ typedef struct {
 	NvU32		tsgId;			/* @32 */
 	NvU32		tsgMaxSubctxCount;	/* @36 */
 	UvmGpuChannelResourceInfo resourceInfo[UVM_GPU_CHANNEL_MAX_RESOURCES]; /* @40 */
-	NvU32		resourceCount;		/* @1080 */
-	NvU32		channelEngineType;	/* @1084 */
-	NvU32		clearFaultedToken;	/* @1088 */
-	volatile NvU32	*pChramChannelRegister;	/* @1096 */
-	volatile NvU32	*pRunlistPRIBaseRegister; /* @1104 */
-	NvU32		smcEngineId;		/* @1112 */
-	NvU32		smcEngineVeIdOffset;	/* @1116 */
+	NvU32		resourceCount;		/* @1160 */
+	NvU32		channelEngineType;	/* @1164 */
+	NvU32		clearFaultedToken;	/* @1168 */
+	volatile NvU32	*pChramChannelRegister;	/* @1176 */
+	volatile NvU32	*workSubmissionOffset;	/* @1184 the doorbell register */
+	NvU32		workSubmissionToken;	/* @1192 what to write to it (RM 620: deprecated) */
+	volatile NvU32	*pWorkSubmissionToken;	/* @1200 RM 620: the live token, read per doorbell */
+	NvU32		smcEngineId;		/* @1208 */
+	NvU32		smcEngineVeIdOffset;	/* @1212 */
 } UvmGpuChannelInstanceInfo;
 
 /* UvmGpuChannelResourceBindParams (16) */
@@ -347,7 +363,8 @@ typedef struct {
 #define	UVM_PMA_FREE_IS_ZERO			(1u << 0)
 #define	UVM_PMA_CALLED_FROM_PMA_EVICTION	16384
 
-/* UvmPmaStatistics (48): read-only to UVM */
+/* UvmPmaStatistics (96; RM 595 appended the localizable counts): read-only to UVM */
+#define	UVM_PMA_MAX_LOCALIZED_REGION_COUNT	2
 typedef struct {
 	volatile NvU64	numPages2m;
 	volatile NvU64	numFreePages64k;
@@ -355,12 +372,18 @@ typedef struct {
 	volatile NvU64	numPages2mProtected;
 	volatile NvU64	numFreePages64kProtected;
 	volatile NvU64	numFreePages2mProtected;
+	volatile NvU64	numPages2mLocalizable[UVM_PMA_MAX_LOCALIZED_REGION_COUNT];	/* @48 */
+	volatile NvU64	numFreePages64kLocalizable[UVM_PMA_MAX_LOCALIZED_REGION_COUNT];	/* @64 */
+	volatile NvU64	numFreePages2mLocalizable[UVM_PMA_MAX_LOCALIZED_REGION_COUNT];	/* @80 */
 } UvmPmaStatistics;
 
-/* UvmPlatformInfo (2) */
+/* UvmPlatformInfo (5; 2 before RM 620) */
 typedef struct {
 	NvBool	atsSupported;
+	NvBool	nonAtsDevicePresent;	/* RM 620 */
 	NvBool	confComputingEnabled;
+	NvBool	tdispEnabled;		/* RM 620 */
+	NvBool	cdmmEnabled;		/* RM 620 */
 } UvmPlatformInfo;
 
 /*
@@ -375,7 +398,7 @@ typedef struct {
 	NvU64	dma_addressable_limit;
 } UvmGpuPlatformInfo;
 
-/* UvmGpuP2PCapsParams (64) */
+/* UvmGpuP2PCapsParams (72; RM 595 appended bar1PcieAtomics) */
 typedef struct {
 	NvU32	peerIds[2];		/* @0 */
 	NvU32	egmPeerIds[2];		/* @8 */
@@ -384,6 +407,7 @@ typedef struct {
 	NvU32	totalLinkLineRateMBps;	/* @28 */
 	NvU64	bar1DmaAddress[2];	/* @32 */
 	NvU64	bar1DmaSize[2];		/* @48 */
+	NvBool	bar1PcieAtomics[2];	/* @64 */
 } UvmGpuP2PCapsParams;
 
 /* UvmGpuAccessCntrInfo (72), UvmGpuAccessCntrConfig (8) */
