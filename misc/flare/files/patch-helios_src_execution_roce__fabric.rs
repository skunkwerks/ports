--- helios/src/execution/roce_fabric.rs.orig
+++ helios/src/execution/roce_fabric.rs
@@ -668,8 +668,25 @@ fn interface_prefix(device: &str, address: Ipv4Addr) -> Option<u8> {
 }
 
 /// Discover this host's RoCE devices within `selection`.
+///
+/// `FLARE_RDMA_SYSFS` names another `class/infiniband` directory, written by `flare-roced` where
+/// the kernel's sysfs has none; the prefix of each address is then read from
+/// `<that>/../net/<netdev>/flare_ipv4/<address>`.
 #[cfg(target_os = "linux")]
 pub fn discover(selection: &Selection) -> Result<Fabric> {
+    if let Some(root) = std::env::var_os("FLARE_RDMA_SYSFS").filter(|r| !r.is_empty()) {
+        let root = std::path::PathBuf::from(root);
+        let net = root.join("../net");
+        return discover_in(
+            &root,
+            selection,
+            |netdev, address| {
+                read(&net.join(netdev).join("flare_ipv4").join(address.to_string()))
+                    .and_then(|text| text.parse().ok())
+            },
+            lldp_neighbors,
+        );
+    }
     discover_in(
         Path::new("/sys/class/infiniband"),
         selection,
