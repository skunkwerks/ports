--- helios/src/execution/roce.rs.orig
+++ helios/src/execution/roce.rs
@@ -59,10 +59,74 @@ fn peer_blobs(records: &[Vec<u8>], world: usize, wire_abi: u32) -> Result<Vec<u8
         .collect())
 }
 
+/// The proxy of one rank: in this process, or in `flare-roced` (see `super::roced`).
+enum Proxy {
+    Local(RoceProxy<LiveVerbs>),
+    Remote(super::roced::Client),
+}
+
+impl Proxy {
+    fn failed(&self) -> bool {
+        match self {
+            Proxy::Local(p) => p.failed(),
+            Proxy::Remote(c) => c.failed(),
+        }
+    }
+
+    fn error(&self) -> String {
+        match self {
+            Proxy::Local(p) => p.error(),
+            Proxy::Remote(c) => c.error(),
+        }
+    }
+
+    fn last_seq(&self) -> u64 {
+        match self {
+            Proxy::Local(p) => p.last_seq(),
+            Proxy::Remote(c) => c.last_seq(),
+        }
+    }
+
+    fn local_blob(&self) -> std::result::Result<[u8; ROCE_BLOB_BYTES], String> {
+        match self {
+            Proxy::Local(p) => p.local_blob(),
+            Proxy::Remote(c) => c.local_blob(),
+        }
+    }
+
+    fn connect(&self, blobs: &[u8], routes: &[i32], n_rail: usize) -> std::result::Result<(), String> {
+        match self {
+            Proxy::Local(p) => p.connect(blobs, routes, n_rail),
+            Proxy::Remote(c) => c.connect(blobs, routes, n_rail),
+        }
+    }
+
+    fn start(&self) -> std::result::Result<(), String> {
+        match self {
+            Proxy::Local(p) => p.start(),
+            Proxy::Remote(c) => c.start(),
+        }
+    }
+
+    fn pause_and_drain(&self) -> std::result::Result<(), String> {
+        match self {
+            Proxy::Local(p) => p.pause_and_drain(),
+            Proxy::Remote(c) => c.pause_and_drain(),
+        }
+    }
+
+    fn reset_and_resume(&self) -> std::result::Result<(), String> {
+        match self {
+            Proxy::Local(p) => p.reset_and_resume(),
+            Proxy::Remote(c) => c.reset_and_resume(),
+        }
+    }
+}
+
 /// One rank's connected transport. Dropping it stops the proxy and releases the HCAs; the region
 /// itself belongs to the core.
 pub struct RoceTransport {
-    proxy: RoceProxy<LiveVerbs>,
+    proxy: Proxy,
     spec: RoceSpec,
     seq_abi: RoceSeqAbi,
     topology: Topology,
@@ -172,14 +236,55 @@ impl RoceTransport {
         if spec.region_address % u64::from(seq_abi.flag_bytes()) != 0 {
             return Err(failure("RoCE transport region address is misaligned"));
         }
+        let region = spec.region_address as *mut u8;
+        let hca_names: Vec<&str> = topology.hcas.iter().map(|s| s.as_str()).collect();
+        let gid_indices: Vec<i32> = topology.gid_indices.iter().map(|&g| g as i32).collect();
+        if let Some(socket) = super::roced::socket() {
+            // Flags and the control record must start at zero: every rank begins again at
+            // sequence 1. The helper sets up the ring or hairpin shape when it opens.
+            unsafe { std::ptr::write_bytes(region, 0, spec.region_bytes as usize) };
+            let (shape, hairpin_peers) = match topology.shape {
+                Shape::Mesh => (super::roced::proto::SHAPE_MESH, Vec::new()),
+                Shape::HairpinRing | Shape::HairpinChain => (
+                    super::roced::proto::SHAPE_HAIRPIN,
+                    hairpin_transit_mask(topology, spec.rank),
+                ),
+                Shape::Ring => (super::roced::proto::SHAPE_RING, Vec::new()),
+                Shape::Chain => (super::roced::proto::SHAPE_RING_OPEN, Vec::new()),
+            };
+            let client = super::roced::Client::open(
+                &socket,
+                &super::roced::Params {
+                    proxy_abi: spec.proxy_abi,
+                    world: spec.world,
+                    rank: spec.rank,
+                    hcas: &hca_names,
+                    gid_indices: &gid_indices,
+                    traffic_class: topology.traffic_class as i32,
+                    lanes: PROXY_LANES,
+                    region_address: spec.region_address,
+                    region_bytes: spec.region_bytes,
+                    slot_bytes: spec.slot_bytes,
+                    pipe_bytes: spec.pipe_bytes,
+                    varlen_bytes: spec.varlen_bytes,
+                    shape,
+                    hairpin_peers,
+                },
+            )
+            .map_err(|text| failure(format!("RoCE transport setup failed: {text}")))?;
+            return Ok(Self {
+                proxy: Proxy::Remote(client),
+                spec: spec.clone(),
+                seq_abi,
+                topology: topology.clone(),
+                control: (spec.region_address + spec.ctrl_offset) as *const u8,
+            });
+        }
         if let Err(text) = ensure_libibverbs() {
             return Err(failure(format!("RoCE transport setup failed: {text}")));
         }
-        let region = spec.region_address as *mut u8;
         // Flags and the control record must start at zero: every rank begins again at sequence 1.
         unsafe { std::ptr::write_bytes(region, 0, spec.region_bytes as usize) };
-        let hca_names: Vec<&str> = topology.hcas.iter().map(|s| s.as_str()).collect();
-        let gid_indices: Vec<i32> = topology.gid_indices.iter().map(|&g| g as i32).collect();
         let proxy = unsafe {
             RoceProxy::create_with_gids_and_abi(
                 seq_abi,
@@ -211,7 +316,7 @@ impl RoceTransport {
             return Err(failure(format!("RoCE ring setup failed: {message}")));
         }
         Ok(Self {
-            proxy,
+            proxy: Proxy::Local(proxy),
             spec: spec.clone(),
             seq_abi,
             topology: topology.clone(),
