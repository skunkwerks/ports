--- helios/src/execution/roced.rs.orig
+++ helios/src/execution/roced.rs
@@ -0,0 +1,293 @@
+/*
+ * SPDX-FileCopyrightText: Copyright (c) 2026 Flare community contributors
+ * SPDX-License-Identifier: Apache-2.0
+ */
+
+//! Run this rank's RoCE proxy in `flare-roced`, a native helper process, instead of in-process.
+//!
+//! Set `FLARE_ROCED` to the helper's Unix socket. Used where Flare runs under an ABI layer that
+//! has no route to the host's RDMA stack (FreeBSD's Linuxulator): the helper uses the host's own
+//! libibverbs. The RoCE region is then mapped from a shared file (`FLARE_ROCED_SHM`, default
+//! `/dev/shm`) instead of anonymous memory, so the GPU, this process and the helper see the same
+//! pages; doorbells, completions and RDMA writes still go through memory only.
+
+use std::os::unix::net::UnixStream;
+use std::sync::Mutex;
+use std::sync::atomic::{AtomicU32, AtomicU64, Ordering};
+
+pub use super::roced_proto as proto;
+use super::roce_proxy::ROCE_BLOB_BYTES;
+
+/// The helper's socket, when remote proxies are enabled.
+pub fn socket() -> Option<String> {
+    std::env::var("FLARE_ROCED").ok().filter(|s| !s.is_empty())
+}
+
+fn shm_dir() -> String {
+    std::env::var("FLARE_ROCED_SHM")
+        .ok()
+        .filter(|s| !s.is_empty())
+        .unwrap_or_else(|| "/dev/shm".into())
+}
+
+#[derive(Clone, Debug)]
+struct Region {
+    rank: usize,
+    address: u64,
+    bytes: u64,
+    /// Set once the span holding the region was mapped from `path`.
+    mapped: Option<(String, u64, usize)>,
+}
+
+static REGIONS: Mutex<Vec<Region>> = Mutex::new(Vec::new());
+
+/// Note a rank's RoCE region while the core is read, before its host memory is reserved.
+pub fn register_region(rank: usize, address: u64, bytes: u64) {
+    if socket().is_none() {
+        return;
+    }
+    let mut regions = REGIONS.lock().unwrap();
+    if !regions.iter().any(|r| r.address == address) {
+        regions.push(Region {
+            rank,
+            address,
+            bytes,
+            mapped: None,
+        });
+    }
+}
+
+/// Whether `[address, address + bytes)` holds a registered region.
+pub fn holds_region(address: u64, bytes: usize) -> bool {
+    let end = address.saturating_add(bytes as u64);
+    REGIONS
+        .lock()
+        .unwrap()
+        .iter()
+        .any(|r| r.address < end && address < r.address.saturating_add(r.bytes))
+}
+
+/// Map `[address, address + bytes)` read-write from a new shared file for the registered region it
+/// holds, exactly where an anonymous mapping would have gone. Returns the mapped address, or
+/// `MAP_FAILED`.
+///
+/// # Safety
+/// As `mmap` with `MAP_FIXED_NOREPLACE`.
+pub unsafe fn map_shared_span(address: u64, bytes: usize) -> *mut libc::c_void {
+    let mut regions = REGIONS.lock().unwrap();
+    let end = address.saturating_add(bytes as u64);
+    let Some(region) = regions
+        .iter_mut()
+        .find(|r| r.address >= address && r.address.saturating_add(r.bytes) <= end)
+    else {
+        return libc::MAP_FAILED;
+    };
+    let path = format!("{}/flare-roce-r{}-{:x}", shm_dir(), region.rank, region.address);
+    let Ok(cpath) = std::ffi::CString::new(path.clone()) else {
+        return libc::MAP_FAILED;
+    };
+    unsafe {
+        let fd = libc::open(
+            cpath.as_ptr(),
+            libc::O_RDWR | libc::O_CREAT | libc::O_TRUNC | libc::O_CLOEXEC,
+            0o600,
+        );
+        if fd < 0 {
+            return libc::MAP_FAILED;
+        }
+        let total = proto::file_bytes(bytes as u64);
+        if libc::ftruncate(fd, total as libc::off_t) != 0 {
+            libc::close(fd);
+            return libc::MAP_FAILED;
+        }
+        let mapped = libc::mmap(
+            address as *mut libc::c_void,
+            bytes,
+            libc::PROT_READ | libc::PROT_WRITE,
+            libc::MAP_SHARED | libc::MAP_FIXED_NOREPLACE,
+            fd,
+            0,
+        );
+        libc::close(fd);
+        if mapped == address as *mut libc::c_void {
+            region.mapped = Some((path, address, bytes));
+        }
+        mapped
+    }
+}
+
+/// The shared file, span address and span length of the region at `address`.
+fn mapped(address: u64) -> Option<(String, u64, usize)> {
+    REGIONS
+        .lock()
+        .unwrap()
+        .iter()
+        .find(|r| r.address == address)
+        .and_then(|r| r.mapped.clone())
+}
+
+/// A proxy running in the helper.
+pub struct Client {
+    stream: Mutex<UnixStream>,
+    status: *mut u8,
+}
+
+// SAFETY: the status page is a read-only shared mapping read with atomics; the stream is locked.
+unsafe impl Send for Client {}
+unsafe impl Sync for Client {}
+
+impl Drop for Client {
+    fn drop(&mut self) {
+        unsafe { libc::munmap(self.status.cast(), proto::STATUS_BYTES as usize) };
+    }
+}
+
+/// The parameters of one rank's proxy, apart from the shared file.
+pub struct Params<'a> {
+    pub proxy_abi: u32,
+    pub world: usize,
+    pub rank: usize,
+    pub hcas: &'a [&'a str],
+    pub gid_indices: &'a [i32],
+    pub traffic_class: i32,
+    pub lanes: usize,
+    pub region_address: u64,
+    pub region_bytes: u64,
+    pub slot_bytes: u64,
+    pub pipe_bytes: u64,
+    pub varlen_bytes: u64,
+    pub shape: u32,
+    pub hairpin_peers: Vec<u8>,
+}
+
+impl Client {
+    /// Ask the helper at `socket` to create and set up the proxy for `params`.
+    pub fn open(socket: &str, params: &Params<'_>) -> Result<Self, String> {
+        let Some((path, span_address, span_bytes)) = mapped(params.region_address) else {
+            return Err(format!(
+                "FLARE_ROCED is set but the RoCE region at {:#x} was not mapped from a shared file",
+                params.region_address
+            ));
+        };
+        let request = proto::OpenRequest {
+            version: proto::PROTOCOL_VERSION,
+            proxy_abi: params.proxy_abi,
+            world: params.world as u32,
+            rank: params.rank as u32,
+            traffic_class: params.traffic_class,
+            lanes: params.lanes as u32,
+            path: path.clone(),
+            span_address,
+            span_bytes: span_bytes as u64,
+            region_offset: params.region_address - span_address,
+            region_bytes: params.region_bytes,
+            slot_bytes: params.slot_bytes,
+            pipe_bytes: params.pipe_bytes,
+            varlen_bytes: params.varlen_bytes,
+            shape: params.shape,
+            hairpin_peers: params.hairpin_peers.clone(),
+            hcas: params
+                .hcas
+                .iter()
+                .zip(params.gid_indices)
+                .map(|(name, gid)| (name.to_string(), *gid))
+                .collect(),
+        };
+        let stream = UnixStream::connect(socket)
+            .map_err(|e| format!("flare-roced at {socket}: {e}"))?;
+        // The status page sits after the span in the same file.
+        let status = unsafe {
+            let cpath = std::ffi::CString::new(path.clone()).map_err(|e| e.to_string())?;
+            let fd = libc::open(cpath.as_ptr(), libc::O_RDONLY | libc::O_CLOEXEC);
+            if fd < 0 {
+                return Err(format!("open {path}: {}", std::io::Error::last_os_error()));
+            }
+            let p = libc::mmap(
+                std::ptr::null_mut(),
+                proto::STATUS_BYTES as usize,
+                libc::PROT_READ,
+                libc::MAP_SHARED,
+                fd,
+                proto::status_offset(span_bytes as u64) as libc::off_t,
+            );
+            libc::close(fd);
+            if p == libc::MAP_FAILED {
+                return Err(format!(
+                    "map flare-roced status page: {}",
+                    std::io::Error::last_os_error()
+                ));
+            }
+            p.cast::<u8>()
+        };
+        let client = Self {
+            stream: Mutex::new(stream),
+            status,
+        };
+        client.call(proto::OP_OPEN, &request.encode())?;
+        Ok(client)
+    }
+
+    fn call(&self, op: u32, payload: &[u8]) -> Result<Vec<u8>, String> {
+        let mut stream = self.stream.lock().map_err(|_| "flare-roced connection poisoned")?;
+        proto::send(&mut *stream, op, payload).map_err(|e| format!("flare-roced: {e}"))?;
+        match proto::recv(&mut *stream).map_err(|e| format!("flare-roced: {e}"))? {
+            Some((0, reply)) => Ok(reply),
+            Some((_, message)) => Err(String::from_utf8_lossy(&message).into_owned()),
+            None => Err("flare-roced closed the connection".into()),
+        }
+    }
+
+    fn word32(&self, offset: usize) -> u32 {
+        unsafe { (*(self.status.add(offset) as *const AtomicU32)).load(Ordering::Acquire) }
+    }
+
+    pub fn failed(&self) -> bool {
+        self.word32(proto::STATUS_FAILED) != 0
+    }
+
+    pub fn error(&self) -> String {
+        self.call(proto::OP_ERROR, &[])
+            .map(|m| String::from_utf8_lossy(&m).into_owned())
+            .unwrap_or_else(|e| e)
+    }
+
+    pub fn last_seq(&self) -> u64 {
+        unsafe {
+            (*(self.status.add(proto::STATUS_LAST_SEQ) as *const AtomicU64)).load(Ordering::Acquire)
+        }
+    }
+
+    pub fn local_blob(&self) -> Result<[u8; ROCE_BLOB_BYTES], String> {
+        self.call(proto::OP_LOCAL_BLOB, &[])?
+            .try_into()
+            .map_err(|_| "flare-roced queue-pair record has the wrong size".into())
+    }
+
+    pub fn connect(&self, blobs: &[u8], routes: &[i32], n_rail: usize) -> Result<(), String> {
+        let mut w = proto::Writer::default();
+        w.u32(n_rail as u32).bytes(blobs).i32s(routes);
+        self.call(proto::OP_CONNECT, &w.0).map(|_| ())
+    }
+
+    pub fn start(&self) -> Result<(), String> {
+        self.call(proto::OP_START, &[]).map(|_| ())
+    }
+
+    pub fn pause_and_drain(&self) -> Result<(), String> {
+        self.call(proto::OP_PAUSE_AND_DRAIN, &[]).map(|_| ())
+    }
+
+    pub fn reset_and_resume(&self) -> Result<(), String> {
+        self.call(proto::OP_RESET_AND_RESUME, &[]).map(|_| ())
+    }
+
+    pub fn stat(&self, which: i32) -> u64 {
+        let mut w = proto::Writer::default();
+        w.i32(which);
+        self.call(proto::OP_STAT, &w.0)
+            .ok()
+            .and_then(|r| r.try_into().ok())
+            .map(u64::from_le_bytes)
+            .unwrap_or(0)
+    }
+}
