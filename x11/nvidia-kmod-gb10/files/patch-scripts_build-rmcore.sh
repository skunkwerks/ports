--- scripts/build-rmcore.sh.orig
+++ scripts/build-rmcore.sh
@@ -259,21 +259,12 @@
 fi
 # git_safe, like every git call here: a leaked GIT_DIR must not answer for
 # a decoy repository while the clean-tree checks look at the real one.
-got_commit=$(git_safe git -C "$SRC" rev-parse HEAD 2>/dev/null) || {
-	echo "build-rmcore: $SRC is not a git checkout" >&2
-	exit 1
-}
-if [ "$got_commit" != "$want_commit" ]; then
-	echo "build-rmcore: commit mismatch for $SRC: SOURCES pins $want_commit, checkout is at $got_commit" >&2
+# FreeBSD port: the sources are a distfile checked against distinfo, not a
+# git checkout, so the commit and clean-tree checks do not apply.
+if [ ! -f "$SRC/Makefile" ]; then
+	echo "build-rmcore: $SRC is not an open-gpu-kernel-modules tree" >&2
 	exit 1
 fi
-# The pinned commit alone is not evidence: the tracked tree must also match
-# HEAD, or what is copied and built is not the pin. Shared with
-# fetch-sources.sh, which checks the same checkout (scripts/lib.sh).
-git_tree_is_clean build-rmcore git "$SRC" || exit 1
-# The copy must be exactly the pin: refuse untracked or ignored files too,
-# which a recursive copy would silently carry into the build.
-git_tree_has_no_extra_files build-rmcore git "$SRC" || exit 1
 
 # Path safety before anything destructive: BUILDDIR must resolve strictly
 # under $WORK/build, must not be a symlink, and must carry the $MARKER file
