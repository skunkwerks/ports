--- backend/main.py.orig	2026-12-23 15:56:46 UTC
+++ backend/main.py
@@ -785,12 +785,9 @@ def _allowed_methods(request: Request) -> list[str]:
     """Every method some route serves on this path. Starlette's 405 lists
     only the first route that matched the path, and each method here is a
     route of its own."""
-    from starlette.routing import Match
-
-    scope = {"type": "http", "path": request.url.path, "method": request.method, "root_path": ""}
     methods: set[str] = set()
-    for route in app.router.routes:
-        if route.matches(scope)[0] in (Match.PARTIAL, Match.FULL):
+    for route in openapi_contract.route_contexts(app):
+        if openapi_contract.path_matches(route, request.url.path):
             methods |= set(getattr(route, "methods", None) or ())
     return sorted(methods)
 
