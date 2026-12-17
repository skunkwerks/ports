Fix podman update on FreeBSD, and revert an update the runtime rejects.

update() read c.config.Spec.Linux.Resources without checking
Spec.Linux, which is nil on FreeBSD, so every podman update and
every POST to /containers/{id}/update panicked. The revert is
backported from upstream main.

https://github.com/podman-container-tools/podman/commit/6557882bb5842b908d2acf47e60c24ab65a4912e

Past that, it decoded into a nil Spec.Linux.Resources, and it asked
the runtime to update limits for the empty resources block that the
API and the CLI send with every update. ocijail has no update
command. Make the Resources it decodes into, and take an empty block
as no change, so a restart policy alone changes in place.

--- libpod/container_internal.go.orig	2026-11-29 18:01:30 UTC
+++ libpod/container_internal.go
@@ -2808,16 +2808,25 @@ func (c *Container) update(updateOptions *entities.Con
 		return fmt.Errorf("must provide restart policy if updating restart retries: %w", define.ErrInvalidArg)
 	}
 
-	oldResources := new(spec.LinuxResources)
-	if c.config.Spec.Linux.Resources != nil {
-		if err := JSONDeepCopy(c.config.Spec.Linux.Resources, oldResources); err != nil {
-			return err
+	// The API and the CLI send an empty resources block with every update,
+	// even one that only changes the restart policy. Treat it as no change,
+	// so the runtime is not asked to update limits that did not change. A
+	// runtime with no update command, such as ocijail, would fail it.
+	if updateOptions.Resources != nil {
+		if b, err := json.Marshal(updateOptions.Resources); err == nil && string(b) == "{}" {
+			updateOptions.Resources = nil
 		}
 	}
-	oldRestart := c.config.RestartPolicy
-	oldRetries := c.config.RestartRetries
-	oldRlimits := c.config.Spec.Process.Rlimits
 
+	oldConfig := new(ContainerConfig)
+	if err := JSONDeepCopy(c.config, oldConfig); err != nil {
+		return err
+	}
+	oldConfig.rewrite = c.config.rewrite
+	revertConfig := func() {
+		c.config = oldConfig
+	}
+
 	if updateOptions.RestartPolicy != nil {
 		if err := define.ValidateRestartPolicy(*updateOptions.RestartPolicy); err != nil {
 			return err
@@ -2841,6 +2850,11 @@ func (c *Container) update(updateOptions *entities.Con
 		if c.config.Spec.Linux == nil {
 			c.config.Spec.Linux = new(spec.Linux)
 		}
+		// A spec made without limits, as on FreeBSD, has no Resources to
+		// decode into.
+		if c.config.Spec.Linux.Resources == nil {
+			c.config.Spec.Linux.Resources = new(spec.LinuxResources)
+		}
 
 		resourcesToUpdate, err := json.Marshal(updateOptions.Resources)
 		if err != nil {
@@ -2869,12 +2883,17 @@ func (c *Container) update(updateOptions *entities.Con
 	}
 	if err := c.runtime.state.SafeRewriteContainerConfig(c, "", "", c.config); err != nil {
 		// Assume DB write failed, revert to old resources block
-		c.config.Spec.Linux.Resources = oldResources
-		c.config.RestartPolicy = oldRestart
-		c.config.RestartRetries = oldRetries
-		c.config.Spec.Process.Rlimits = oldRlimits
+		revertConfig()
 		return err
 	}
+	// From here on the new config is in the database, so a failure must
+	// write the old one back, or the next start applies what failed.
+	rollbackConfig := func() {
+		revertConfig()
+		if err := c.runtime.state.RewriteContainerConfig(c, c.config); err != nil {
+			logrus.Errorf("Reverting container %s config after failed update: %v", c.ID(), err)
+		}
+	}
 
 	if c.ensureState(define.ContainerStateCreated, define.ContainerStateRunning, define.ContainerStatePaused) &&
 		(updateOptions.Resources != nil || updateOptions.Env != nil || updateOptions.UnsetEnv != nil || updateOptions.Rlimits != nil) {
@@ -2882,8 +2901,14 @@ func (c *Container) update(updateOptions *entities.Con
 		// To keep inspect accurate we need to update the on-disk OCI spec.
 		onDiskSpec, err := c.specFromState()
 		if err != nil {
+			rollbackConfig()
 			return fmt.Errorf("retrieving on-disk OCI spec to update: %w", err)
 		}
+		oldOnDiskSpec := new(spec.Spec)
+		if err := JSONDeepCopy(onDiskSpec, oldOnDiskSpec); err != nil {
+			rollbackConfig()
+			return err
+		}
 		if updateOptions.Resources != nil {
 			if onDiskSpec.Linux == nil {
 				onDiskSpec.Linux = new(spec.Linux)
@@ -2901,6 +2926,12 @@ func (c *Container) update(updateOptions *entities.Con
 		}
 
 		if err := c.ociRuntime.UpdateContainer(c, updateOptions.Resources); err != nil {
+			// The runtime rejected the update, so do not keep it in the
+			// config either, or the next start fails the same way.
+			rollbackConfig()
+			if rerr := c.saveSpec(oldOnDiskSpec); rerr != nil {
+				logrus.Errorf("Reverting container %s OCI spec after failed update: %v", c.ID(), rerr)
+			}
 			return err
 		}
 	}
