--- helios/src/execution/roced_proto.rs.orig
+++ helios/src/execution/roced_proto.rs
@@ -0,0 +1,295 @@
+/*
+ * SPDX-FileCopyrightText: Copyright (c) 2026 Flare community contributors
+ * SPDX-License-Identifier: Apache-2.0
+ */
+
+//! Wire protocol between a Flare rank and `flare-roced`, the native helper that runs the RoCE
+//! proxy where the Flare process cannot reach the host's RDMA stack (FreeBSD's Linux ABI layer).
+//! The same file is compiled into both programs.
+//!
+//! One Unix stream connection per transport. Request: `u32 op`, `u32 len`, payload. Reply:
+//! `u32 status` (0 ok, 1 error), `u32 len`, payload (the message on error). Integers are
+//! little-endian. Closing the connection stops the proxy and releases its HCAs and mapping.
+//!
+//! The RoCE region lives in a shared file that both processes map; the helper also maps a status
+//! page from the same file at `status_offset(span_bytes)` and keeps `STATUS_FAILED` and
+//! `STATUS_LAST_SEQ` current, so the rank's per-frame checks need no round trip.
+
+pub const PROTOCOL_VERSION: u32 = 1;
+
+pub const OP_OPEN: u32 = 1;
+pub const OP_LOCAL_BLOB: u32 = 2;
+pub const OP_CONNECT: u32 = 3;
+pub const OP_START: u32 = 4;
+pub const OP_STOP: u32 = 5;
+pub const OP_PAUSE_AND_DRAIN: u32 = 6;
+pub const OP_RESET_AND_RESUME: u32 = 7;
+pub const OP_ERROR: u32 = 8;
+pub const OP_STAT: u32 = 9;
+pub const OP_HCA_STAT: u32 = 10;
+
+pub const SHAPE_MESH: u32 = 0;
+pub const SHAPE_RING: u32 = 1;
+pub const SHAPE_RING_OPEN: u32 = 2;
+pub const SHAPE_HAIRPIN: u32 = 3;
+
+/// Bytes of the status page after the span in the shared file.
+pub const STATUS_BYTES: u64 = 65536;
+/// Offset of the `u32` failure flag (nonzero once the proxy failed) in the status page.
+pub const STATUS_FAILED: usize = 0;
+/// Offset of the `u32` running flag in the status page.
+pub const STATUS_RUNNING: usize = 4;
+/// Offset of the `u64` last completed sequence in the status page.
+pub const STATUS_LAST_SEQ: usize = 8;
+/// Offset of the `u32` helper heartbeat (incremented by the status thread).
+pub const STATUS_HEARTBEAT: usize = 16;
+
+/// Offset of the status page in the shared file: the span rounded up to 64 KiB.
+pub fn status_offset(span_bytes: u64) -> u64 {
+    span_bytes.div_ceil(STATUS_BYTES) * STATUS_BYTES
+}
+
+/// Total size of the shared file for a span.
+pub fn file_bytes(span_bytes: u64) -> u64 {
+    status_offset(span_bytes) + STATUS_BYTES
+}
+
+/// Everything the helper needs to create the proxy for one rank.
+#[derive(Clone, Debug, Default, PartialEq)]
+pub struct OpenRequest {
+    pub version: u32,
+    pub proxy_abi: u32,
+    pub world: u32,
+    pub rank: u32,
+    pub traffic_class: i32,
+    pub lanes: u32,
+    /// Path of the shared file as the helper sees it, relative to its root prefix.
+    pub path: String,
+    /// Virtual address and length of the span the rank mapped from the file at offset 0.
+    pub span_address: u64,
+    pub span_bytes: u64,
+    /// The RoCE region inside the span.
+    pub region_offset: u64,
+    pub region_bytes: u64,
+    pub slot_bytes: u64,
+    pub pipe_bytes: u64,
+    pub varlen_bytes: u64,
+    pub shape: u32,
+    pub hairpin_peers: Vec<u8>,
+    pub hcas: Vec<(String, i32)>,
+}
+
+#[derive(Default)]
+pub struct Writer(pub Vec<u8>);
+
+impl Writer {
+    pub fn u32(&mut self, v: u32) -> &mut Self {
+        self.0.extend_from_slice(&v.to_le_bytes());
+        self
+    }
+    pub fn i32(&mut self, v: i32) -> &mut Self {
+        self.0.extend_from_slice(&v.to_le_bytes());
+        self
+    }
+    pub fn u64(&mut self, v: u64) -> &mut Self {
+        self.0.extend_from_slice(&v.to_le_bytes());
+        self
+    }
+    pub fn bytes(&mut self, v: &[u8]) -> &mut Self {
+        self.u32(v.len() as u32);
+        self.0.extend_from_slice(v);
+        self
+    }
+    pub fn str(&mut self, v: &str) -> &mut Self {
+        self.bytes(v.as_bytes())
+    }
+    pub fn i32s(&mut self, v: &[i32]) -> &mut Self {
+        self.u32(v.len() as u32);
+        for x in v {
+            self.i32(*x);
+        }
+        self
+    }
+}
+
+pub struct Reader<'a> {
+    data: &'a [u8],
+    at: usize,
+}
+
+impl<'a> Reader<'a> {
+    pub fn new(data: &'a [u8]) -> Self {
+        Self { data, at: 0 }
+    }
+    fn take(&mut self, n: usize) -> Result<&'a [u8], String> {
+        let end = self
+            .at
+            .checked_add(n)
+            .filter(|&e| e <= self.data.len())
+            .ok_or("flare-roced message is truncated")?;
+        let s = &self.data[self.at..end];
+        self.at = end;
+        Ok(s)
+    }
+    pub fn u32(&mut self) -> Result<u32, String> {
+        Ok(u32::from_le_bytes(self.take(4)?.try_into().unwrap()))
+    }
+    pub fn i32(&mut self) -> Result<i32, String> {
+        Ok(i32::from_le_bytes(self.take(4)?.try_into().unwrap()))
+    }
+    pub fn u64(&mut self) -> Result<u64, String> {
+        Ok(u64::from_le_bytes(self.take(8)?.try_into().unwrap()))
+    }
+    pub fn bytes(&mut self) -> Result<&'a [u8], String> {
+        let n = self.u32()? as usize;
+        if n > 64 << 20 {
+            return Err("flare-roced field is too large".into());
+        }
+        self.take(n)
+    }
+    pub fn str(&mut self) -> Result<String, String> {
+        String::from_utf8(self.bytes()?.to_vec()).map_err(|_| "flare-roced string is not UTF-8".into())
+    }
+    pub fn i32s(&mut self) -> Result<Vec<i32>, String> {
+        let n = self.u32()? as usize;
+        if n > 1 << 20 {
+            return Err("flare-roced list is too long".into());
+        }
+        (0..n).map(|_| self.i32()).collect()
+    }
+    pub fn done(&self) -> Result<(), String> {
+        if self.at == self.data.len() {
+            Ok(())
+        } else {
+            Err("flare-roced message has trailing bytes".into())
+        }
+    }
+}
+
+impl OpenRequest {
+    pub fn encode(&self) -> Vec<u8> {
+        let mut w = Writer::default();
+        w.u32(self.version)
+            .u32(self.proxy_abi)
+            .u32(self.world)
+            .u32(self.rank)
+            .i32(self.traffic_class)
+            .u32(self.lanes)
+            .str(&self.path)
+            .u64(self.span_address)
+            .u64(self.span_bytes)
+            .u64(self.region_offset)
+            .u64(self.region_bytes)
+            .u64(self.slot_bytes)
+            .u64(self.pipe_bytes)
+            .u64(self.varlen_bytes)
+            .u32(self.shape)
+            .bytes(&self.hairpin_peers)
+            .u32(self.hcas.len() as u32);
+        for (name, gid) in &self.hcas {
+            w.str(name).i32(*gid);
+        }
+        w.0
+    }
+
+    pub fn decode(data: &[u8]) -> Result<Self, String> {
+        let mut r = Reader::new(data);
+        let mut q = OpenRequest {
+            version: r.u32()?,
+            proxy_abi: r.u32()?,
+            world: r.u32()?,
+            rank: r.u32()?,
+            traffic_class: r.i32()?,
+            lanes: r.u32()?,
+            path: r.str()?,
+            span_address: r.u64()?,
+            span_bytes: r.u64()?,
+            region_offset: r.u64()?,
+            region_bytes: r.u64()?,
+            slot_bytes: r.u64()?,
+            pipe_bytes: r.u64()?,
+            varlen_bytes: r.u64()?,
+            shape: r.u32()?,
+            hairpin_peers: r.bytes()?.to_vec(),
+            hcas: Vec::new(),
+        };
+        let n = r.u32()?;
+        if n > 16 {
+            return Err("flare-roced: too many HCAs".into());
+        }
+        for _ in 0..n {
+            let name = r.str()?;
+            let gid = r.i32()?;
+            q.hcas.push((name, gid));
+        }
+        r.done()?;
+        Ok(q)
+    }
+}
+
+/// Write one framed message (`a` is the op for requests, the status for replies).
+pub fn send(stream: &mut impl std::io::Write, a: u32, payload: &[u8]) -> std::io::Result<()> {
+    let mut frame = Vec::with_capacity(8 + payload.len());
+    frame.extend_from_slice(&a.to_le_bytes());
+    frame.extend_from_slice(&(payload.len() as u32).to_le_bytes());
+    frame.extend_from_slice(payload);
+    stream.write_all(&frame)
+}
+
+/// Read one framed message; `Ok(None)` at a clean end of stream.
+pub fn recv(stream: &mut impl std::io::Read) -> std::io::Result<Option<(u32, Vec<u8>)>> {
+    let mut head = [0u8; 8];
+    match stream.read_exact(&mut head) {
+        Ok(()) => {}
+        Err(e) if e.kind() == std::io::ErrorKind::UnexpectedEof => return Ok(None),
+        Err(e) => return Err(e),
+    }
+    let a = u32::from_le_bytes(head[..4].try_into().unwrap());
+    let n = u32::from_le_bytes(head[4..].try_into().unwrap()) as usize;
+    if n > 64 << 20 {
+        return Err(std::io::Error::new(
+            std::io::ErrorKind::InvalidData,
+            "flare-roced frame is too large",
+        ));
+    }
+    let mut payload = vec![0u8; n];
+    stream.read_exact(&mut payload)?;
+    Ok(Some((a, payload)))
+}
+
+#[cfg(test)]
+mod tests {
+    use super::*;
+
+    #[test]
+    fn open_request_round_trips() {
+        let q = OpenRequest {
+            version: PROTOCOL_VERSION,
+            proxy_abi: 15,
+            world: 2,
+            rank: 1,
+            traffic_class: 106,
+            lanes: 4,
+            path: "/dev/shm/flare-roce-r1-10000000".into(),
+            span_address: 0x1000_0000,
+            span_bytes: 3 << 20,
+            region_offset: 4096,
+            region_bytes: 1 << 20,
+            slot_bytes: 4096,
+            pipe_bytes: 8192,
+            varlen_bytes: 16384,
+            shape: SHAPE_HAIRPIN,
+            hairpin_peers: vec![0, 1],
+            hcas: vec![("mlx5_0".into(), 5), ("mlx5_1".into(), 5)],
+        };
+        assert_eq!(OpenRequest::decode(&q.encode()).unwrap(), q);
+        assert!(OpenRequest::decode(&q.encode()[..20]).is_err());
+    }
+
+    #[test]
+    fn status_page_follows_span() {
+        assert_eq!(status_offset(1), 65536);
+        assert_eq!(status_offset(65536), 65536);
+        assert_eq!(file_bytes(65537), 3 * 65536);
+    }
+}
