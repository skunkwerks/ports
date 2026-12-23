--- plugins/platforms/irc/adapter.py.orig	2026-12-18 05:08:39 UTC
+++ plugins/platforms/irc/adapter.py
@@ -1,12 +1,14 @@ config.yaml ``gateway.platforms.irc.extra`` keys: serv
 """IRC Platform Adapter for Hermes Agent — stdlib asyncio only, zero external dependencies.
 
 config.yaml ``gateway.platforms.irc.extra`` keys: server, port (6697), nickname (hermes-bot), channel,
-use_tls (true), server_password, nickserv_password, allowed_users ([] = allow all), max_message_length (450).
+use_tls (true), server_password, nickserv_password, sasl_username (nickname), sasl_password,
+allowed_users ([] = allow all), max_message_length (450).
 Env vars override config.yaml: IRC_SERVER, IRC_PORT, IRC_NICKNAME, IRC_CHANNEL, IRC_USE_TLS,
-IRC_SERVER_PASSWORD, IRC_NICKSERV_PASSWORD.
+IRC_SERVER_PASSWORD, IRC_NICKSERV_PASSWORD, IRC_SASL_USERNAME, IRC_SASL_PASSWORD.
 """
 
 import asyncio
+import base64
 import datetime
 import contextlib
 import logging
@@ -117,6 +119,22 @@ def _ssl_ctx(use_tls: bool) -> Optional[ssl.SSLContext
     return ssl.create_default_context() if use_tls else None
 
 
+_SASL_FAIL = {"902", "904", "905", "906", "908"}
+
+
+def _sasl_step(command: str, params: list, username: str, password: str) -> Optional[list[str]]:
+    """Lines to send for one step of SASL PLAIN, or None when the line is not part of it."""
+    if command == "CAP" and len(params) >= 3 and params[1] in ("ACK", "NAK"):
+        return ["AUTHENTICATE PLAIN"] if params[1] == "ACK" and "sasl" in params[2].split() else ["CAP END"]
+    if command == "AUTHENTICATE" and params and params[0] == "+":
+        token = base64.b64encode(f"{username}\0{username}\0{password}".encode()).decode()
+        lines = [f"AUTHENTICATE {token[i:i + 400]}" for i in range(0, len(token), 400)]
+        return lines + ["AUTHENTICATE +"] if len(token) % 400 == 0 else lines
+    if command == "903" or command in _SASL_FAIL:
+        return ["CAP END"]
+    return None
+
+
 # ── IRC Adapter ──────────────────────────────────────────────────────────────
 
 class IRCAdapter(BasePlatformAdapter):
@@ -135,6 +153,8 @@ class IRCAdapter(BasePlatformAdapter):
         self.use_tls = _use_tls_raw.lower() in _TRUTHY if _use_tls_raw else extra.get("use_tls", True)
         self.server_password = _env_or_extra(extra, "IRC_SERVER_PASSWORD", "server_password")
         self.nickserv_password = _env_or_extra(extra, "IRC_NICKSERV_PASSWORD", "nickserv_password")
+        self.sasl_username = _env_or_extra(extra, "IRC_SASL_USERNAME", "sasl_username") or self.nickname
+        self.sasl_password = _env_or_extra(extra, "IRC_SASL_PASSWORD", "sasl_password")
         self.allowed_users: list = extra.get("allowed_users", [])
         # IRC nicks are case-insensitive — normalise for lookups
         self._allowed_users_lower: set = {u.lower() for u in self.allowed_users if isinstance(u, str)}
@@ -175,6 +195,8 @@ class IRCAdapter(BasePlatformAdapter):
             return self._fail("connect_failed", str(e), retryable=True)
         if self.server_password:
             await self._send_raw(f"PASS {self.server_password}")
+        if self.sasl_password:
+            await self._send_raw("CAP REQ :sasl")
         await self._send_raw(f"NICK {self.nickname}")
         await self._send_raw(f"USER {self.nickname} 0 * :Hermes Agent")
         self._recv_task = asyncio.create_task(self._receive_loop())
@@ -293,6 +315,11 @@ class IRCAdapter(BasePlatformAdapter):
             await self._handle_privmsg(_extract_nick(msg["prefix"]), params[0], params[1])
         elif command == "NICK" and params and _extract_nick(msg["prefix"]).lower() == self._current_nick.lower():
             self._current_nick = params[0]  # track our own nick changes
+        elif self.sasl_password and (lines := _sasl_step(command, params, self.sasl_username, self.sasl_password)):
+            if command in _SASL_FAIL:
+                logger.error("IRC: SASL login as %s failed (%s)", self.sasl_username, command)
+            for line in lines:
+                await self._send_raw(line)
 
     async def _handle_privmsg(self, sender_nick: str, target: str, text: str) -> None:
         if sender_nick.lower() == self._current_nick.lower():
@@ -473,7 +500,7 @@ class _StandaloneConn:
             msg = _parse_irc_message(raw_line.decode("utf-8", errors="replace").rstrip("\r\n"))
             if msg["command"] == "PING":
                 await self.raw(f"PONG :{msg['params'][0] if msg['params'] else ''}")
-            elif (result := await on_msg(msg["command"])) is not None:
+            elif (result := await on_msg(msg["command"], msg["params"])) is not None:
                 return result
         return None
 
@@ -483,14 +510,20 @@ class _StandaloneConn:
             await asyncio.wait_for(self.writer.wait_closed(), timeout=5.0)
 
 
-async def _sa_register(conn: _StandaloneConn, nick_base: str, server_password: str) -> Optional[dict[str, Any]]:
+async def _sa_register(conn: _StandaloneConn, nick_base: str, server_password: str,
+                       sasl: Optional[tuple] = None) -> Optional[dict[str, Any]]:
     """PASS/NICK/USER and wait for 001, retrying nick collisions; returns an error dict or None on success."""
     nick_attempts = 0
     standalone_nick = f"{nick_base}-cron"[:30]
 
-    async def _on_registration(cmd: str):
+    async def _on_registration(cmd: str, params: list):
         nonlocal nick_attempts, standalone_nick
-        if cmd in {"432", "433"}:
+        if sasl and (lines := _sasl_step(cmd, params, *sasl)):
+            if cmd in _SASL_FAIL:
+                return _sa_error(f"SASL login as {sasl[0]} failed ({cmd})")
+            for line in lines:
+                await conn.raw(line)
+        elif cmd in {"432", "433"}:
             nick_attempts += 1
             if nick_attempts > 5:
                 return _sa_error("too many nick collisions")
@@ -502,6 +535,8 @@ async def _sa_register(conn: _StandaloneConn, nick_bas
         return True if cmd == "001" else None
     if server_password:
         await conn.raw(f"PASS {_strip_irc_control_chars(server_password)}")
+    if sasl:
+        await conn.raw("CAP REQ :sasl")
     await conn.raw(f"NICK {standalone_nick}")
     await conn.raw(f"USER {standalone_nick} 0 * :Hermes Agent (cron)")
     registered = await conn.pump(15.0, _on_registration)
@@ -514,7 +549,7 @@ async def _sa_join(conn: _StandaloneConn, target: str)
 
 async def _sa_join(conn: _StandaloneConn, target: str) -> Optional[dict[str, Any]]:
     """JOIN a channel target (+n channels drop PRIVMSG from non-members); error dict only on explicit rejection."""
-    async def _on_join(cmd: str):
+    async def _on_join(cmd: str, params: list):
         if cmd in {"403", "405", "471", "473", "474", "475"}:
             return _sa_error(f"JOIN {target} rejected ({cmd})")
         return True if cmd in {"366", "JOIN"} else None
@@ -555,8 +590,14 @@ async def _standalone_send(pconfig, chat_id: str, mess
     except Exception as e:
         return send_error(f"IRC standalone connect failed: {e}")
     conn = _StandaloneConn(reader, writer)
+    sasl = None
+    if sasl_password := _env_or_extra(extra, "IRC_SASL_PASSWORD", "sasl_password"):
+        sasl_username = _env_or_extra(extra, "IRC_SASL_USERNAME", "sasl_username") or \
+            _env_or_extra(extra, "IRC_NICKNAME", "nickname", "hermes-bot")
+        sasl = (_strip_irc_control_chars(sasl_username), sasl_password)
     try:
-        if error := await _sa_register(conn, nick_base, _env_or_extra(extra, "IRC_SERVER_PASSWORD", "server_password")):
+        if error := await _sa_register(conn, nick_base, _env_or_extra(extra, "IRC_SERVER_PASSWORD", "server_password"),
+                                       sasl):
             return error
         if nickserv_password := _env_or_extra(extra, "IRC_NICKSERV_PASSWORD", "nickserv_password"):
             await conn.raw(f"PRIVMSG NickServ :IDENTIFY {_strip_irc_control_chars(nickserv_password)}")
