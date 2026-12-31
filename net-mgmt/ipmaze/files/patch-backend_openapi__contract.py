--- backend/openapi_contract.py.orig	2026-12-23 15:56:46 UTC
+++ backend/openapi_contract.py
@@ -21,7 +21,7 @@ import re
 from __future__ import annotations
 
 import re
-from typing import Any, Callable
+from typing import Any, Callable, Iterable, Iterator
 
 from fastapi import FastAPI
 from fastapi.routing import APIRoute
@@ -31,7 +31,31 @@ UNSAFE = {"POST", "PUT", "PATCH", "DELETE"}
 
 UNSAFE = {"POST", "PUT", "PATCH", "DELETE"}
 
+try:
+    from fastapi.routing import iter_route_contexts
+except ImportError:  # an older FastAPI keeps every route flat in app.routes
+    def iter_route_contexts(routes: Iterable[Any]) -> Iterator[Any]:
+        return iter(routes)
 
+
+def route_contexts(app: FastAPI) -> Iterator[Any]:
+    """Every route of the app, the included routers' ones too. A newer
+    FastAPI keeps each included router as one entry of `app.routes`; this
+    yields its routes, with the attributes the app serves them with."""
+    return iter_route_contexts(app.router.routes)
+
+
+def api_routes(app: FastAPI) -> list[Any]:
+    """Every `APIRoute` of the app (`route_contexts`)."""
+    return [r for r in route_contexts(app) if isinstance(getattr(r, "original_route", r), APIRoute)]
+
+
+def path_matches(route: Any, path: str) -> bool:
+    """Whether the route serves this path, whatever the method."""
+    regex = getattr(route, "path_regex", None)
+    return regex is not None and regex.match(path) is not None
+
+
 def datetime_query(description: str):
     """A `datetime` query parameter documented as what it accepts (#419):
     an ISO 8601 date-time — or a Unix timestamp in seconds, which pydantic
@@ -132,7 +156,7 @@ _ERRORS: dict[int, str] = {
 }
 
 
-def _calls(route: APIRoute) -> set[Callable[..., Any]]:
+def _calls(route: Any) -> set[Callable[..., Any]]:
     """Every dependency the route resolves, recursively."""
     found: set[Callable[..., Any]] = set()
     stack = [route.dependant]
@@ -190,8 +214,8 @@ def enrich(app: FastAPI, schema: dict) -> dict:
 
     from dependencies import get_context, verify_jwt
 
-    for route in app.routes:
-        if not isinstance(route, APIRoute) or not route.include_in_schema:
+    for route in api_routes(app):
+        if not route.include_in_schema:
             continue
         calls = _calls(route)
         auth = "context" if get_context in calls else "user" if verify_jwt in calls else "public"
