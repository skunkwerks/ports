Return nil for an update with no rlimits, so podman update keeps the
container's rlimits and asks the runtime for nothing. ocijail has no
update command, so every podman update failed. Backported from
upstream main.

https://github.com/podman-container-tools/podman/commit/e59b9dae8fd7d0a2a3f079b970c9f47909c11af9

--- pkg/api/handlers/libpod/containers.go.orig	2026-11-29 23:35:59 UTC
+++ pkg/api/handlers/libpod/containers.go
@@ -533,8 +533,13 @@ func UpdateContainer(w http.ResponseWriter, r *http.Re
 }
 
 // parseRLimits parses slice of WirePOSIXRlimit to slice of specs.POSIXRlimit.
+// Returns nil when rLimits is empty so that the caller can distinguish if
+// limits are set. Otherwise rlimits will be wiped on every run.
 func parseRLimits(rLimits []WirePOSIXRlimit) ([]specs.POSIXRlimit, error) {
-	rl := []specs.POSIXRlimit{}
+	if len(rLimits) == 0 {
+		return nil, nil
+	}
+	rl := make([]specs.POSIXRlimit, 0, len(rLimits))
 	for _, rLimit := range rLimits {
 		if rLimit.Type == "" {
 			return nil, fmt.Errorf("invalid value for POSIXRlimit.type: empty")
