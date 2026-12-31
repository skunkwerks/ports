--- git-arc.sh.orig	2026-12-12 16:42:50 UTC
+++ git-arc.sh
@@ -101,9 +101,14 @@ setup()
 #
 setup()
 {
-    [ -x "${ARC_CMD}" ] || err "arc is required, install devel/arcanist-lib"
+    [ -x "${ARC_CMD}" ] || err "${ARC_CMD} is required, install devel/patchy-cli"
     which jq >/dev/null 2>&1 || err "jq is required, install textproc/jq"
 
+    # The review site, as the client finds it in .arcconfig and in the
+    # user's configuration.  arc itself has no such command.
+    REVIEW_URI=$(${ARC_CMD} uri 2>/dev/null) ||
+        REVIEW_URI=https://reviews.freebsd.org/
+
     if [ "$VERBOSE" ]; then
         exec 3>&1
     else
@@ -154,7 +159,7 @@ setup()
 #
 : "${LOCALBASE:=$(sysctl -n user.localbase)}"
 : "${LOCALBASE:=/usr/local}"
-: "${ARC_CMD:=${LOCALBASE}/lib/php/arcanist/bin/arc}"
+: "${ARC_CMD:=${LOCALBASE}/bin/patchy}"
 arc()
 {
     ${ARC_CMD} "$@"
@@ -244,7 +249,7 @@ log2diff()
     local diff
 
     diff=$(git show -s --format=%B "$commit" |
-        sed -nE '/^Differential Revision:[[:space:]]+(https:\/\/reviews.freebsd.org\/)?(D[0-9]+)$/{s//\2/;p;}')
+        sed -nE '/^Differential Revision:[[:space:]]+(https?:\/\/[^[:space:]]+\/)?(D[0-9]+)$/{s//\2/;p;}')
     if [ -n "$diff" ] && [ "$(echo "$diff" | wc -l)" -eq 1 ]; then
         echo "$diff"
     else
@@ -572,7 +577,7 @@ gitarc__diff()
         diff=$(commit2diff "$commit")
 
         rawdiff=$(xmktemp)
-        fetch -q -o "$rawdiff" "https://reviews.freebsd.org/$diff.diff" ||
+        arc export --git --revision "${diff#D}" > "$rawdiff" ||
             err "could not fetch ${diff}.diff"
 
         rtree=$(
@@ -794,7 +799,7 @@ patch_commit()
         printf "Reviewed by:\t%s\n" "${reviewers}" >> "$tmp"
     fi
     # XXX TODO refactor with gitarc__stage maybe?
-    printf "Differential Revision:\thttps://reviews.freebsd.org/%s\n" "${diff}" >> "$tmp"
+    printf "Differential Revision:\t${REVIEW_URI}%s\n" "${diff}" >> "$tmp"
     git commit --author "${author}" --file "$tmp"
 }
 
@@ -818,7 +823,7 @@ apply_rev()
     # If a patch fails to apply, the corresponding command below will exit
     # with a non-zero status and terminate the script.
     if $raw; then
-        fetch -o /dev/stdout "https://reviews.freebsd.org/${rev}.diff" | \
+        arc export --git --revision "${rev#D}" | \
             git -C "$(git rev-parse --show-toplevel)" apply --index --reject
     else
         arc patch --skip-dependencies --nobranch --nocommit --force $rev
@@ -926,7 +931,7 @@ gitarc__stage()
             if [ -n "$reviewers" ]; then
                 printf "Reviewed by:\t%s\n" "${reviewers}" >> "$tmp"
             fi
-            printf "Differential Revision:\thttps://reviews.freebsd.org/%s" "${diff}" >> "$tmp"
+            printf "Differential Revision:\t${REVIEW_URI}%s" "${diff}" >> "$tmp"
         fi
         author=$(git show -s --format='%an <%ae>' "${commit}")
         if ! git cherry-pick --no-commit "${commit}"; then
