--- libpkg/pkg_jobs_universe.c.orig	2026-12-08 13:14:24 UTC
+++ libpkg/pkg_jobs_universe.c
@@ -450,6 +450,8 @@ add_remote:
 add_remote:
 			if (pkg_jobs_universe_process_item(universe, rpkg,
 			    &unit) != EPKG_OK) {
+				if (pkg_in_universe(universe, rpkg))
+					rpkg = NULL;
 				continue;
 			}
 
@@ -476,6 +478,8 @@ add_remote:
 				}
 				if (pkg_jobs_universe_process_item(universe, rpkg,
 						&unit) != EPKG_OK) {
+					if (pkg_in_universe(universe, rpkg))
+						rpkg = NULL;
 					continue;
 				}
 				if (unit != NULL) {
@@ -500,7 +504,8 @@ add_remote:
 					&unit);
 
 			if (rc != EPKG_OK) {
-				pkg_free(rpkg);
+				if (!pkg_in_universe(universe, rpkg))
+					pkg_free(rpkg);
 				return (rc);
 			}
 
