--- maki-providers/src/providers/anthropic/shared.rs.orig	2026-11-29 10:02:20 UTC
+++ maki-providers/src/providers/anthropic/shared.rs
@@ -232,6 +232,16 @@ fn wire_block<'a>(
     block: &'a ContentBlock,
     unreferenced: &mut HashSet<&str>,
 ) -> (WireBlock<'a>, Option<Value>) {
+    // Sessions saved before the parser forced an object can still hold a
+    // null input, and the API rejects the whole request over it.
+    if let ContentBlock::ToolUse {
+        id, name, input, ..
+    } = block
+        && !input.is_object()
+    {
+        let fixed = json!({"type": "tool_use", "id": id, "name": name, "input": {}});
+        return (WireBlock::Rebuilt(fixed), None);
+    }
     let ContentBlock::ToolResult {
         tool_use_id,
         content,
@@ -519,7 +529,11 @@ impl EventParser {
                 }) = self.content_blocks.get_mut(self.current_block_idx)
                 {
                     match parse_tool_input(name, &self.current_tool_json) {
-                        Ok(v) => *input = v,
+                        Ok(v) if v.is_object() => *input = v,
+                        Ok(_) => {
+                            warn!(json = %self.current_tool_json, "tool input is not an object, falling back to {{}}");
+                            *input = Value::Object(Default::default());
+                        }
                         Err(error) => {
                             *input = Value::Object(Default::default());
                             *input_error = Some(error);
@@ -578,7 +592,17 @@ impl EventParser {
         Ok(ControlFlow::Continue(()))
     }
 
-    pub fn finish(self) -> StreamResponse {
+    /// A stream cut before `content_block_stop` leaves the open tool call
+    /// with its placeholder null input, which the API refuses on replay.
+    pub fn finish(mut self) -> StreamResponse {
+        for block in &mut self.content_blocks {
+            if let ContentBlock::ToolUse { input, .. } = block
+                && !input.is_object()
+            {
+                warn!("tool input never completed, falling back to {{}}");
+                *input = Value::Object(Default::default());
+            }
+        }
         StreamResponse {
             message: Message {
                 role: Role::Assistant,
