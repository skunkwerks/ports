--- examples/lua/acme-gandi-livedns.lua.orig	2026-12-04 21:44:18 UTC
+++ examples/lua/acme-gandi-livedns.lua
@@ -1,18 +1,17 @@
--- ACME dns-01 automation via event_hdl callbacks using the Gandi LiveDNS API v5
+-- ACME dns-01 provider for the Gandi LiveDNS API v5, on top of acme-dns01.lua
 --
 -- HAProxy Configuration:
 --
 -- global
---     expose-experimental-directives
---     tune.lua.bool-sample-conversion normal
---     lua-load examples/lua/acme-gandi-livedns.lua
---     log stderr local0
+--     lua-prepend-path /usr/local/etc/haproxy/?.lua
+--     lua-load /usr/local/etc/haproxy/acme-gandi-livedns.lua
 --
 -- acme LE
 --     directory https://acme-staging-v02.api.letsencrypt.org/directory
 --     contact foobar@example.com
 --     challenge dns-01
 --     challenge-ready cli,dns
+--     provider-name gandi
 --
 -- crt-store
 --     load crt foobar.pem acme LE domains *.foobar.example.com
@@ -21,145 +20,124 @@ --
 --
 -- GANDI_API_KEY=fer89wf498w4f98we74f98wwiw787f8we4f8 ./haproxy -W -f haproxy.cfg
 --
--- Gandi Personal Access Token (https://account.gandi.net -> Security -> Personal Access Tokens).
--- Set the GANDI_API_KEY environment variable before starting HAProxy.
-local GANDI_API_KEY = os.getenv("GANDI_API_KEY") or error("GANDI_API_KEY environment variable is not set")
+-- Gandi Personal Access Token (https://account.gandi.net -> Security ->
+-- Personal Access Tokens). When the variable is missing the provider is
+-- left disabled and HAProxy still starts. See acme-dns01.lua for the
+-- "acme-vars" keys, delegation and the manual fallback.
+--
+-- GANDI_API_URL overrides the API base URL, for tests.
 
--- Gandi LiveDNS API base URL.
-local GANDI_API_URL = "https://api.gandi.net/v5/livedns"
+local acme = require("acme-dns01")
 
--- ---------------------------------------------------------------------------
--- Gandi LiveDNS helpers
--- ---------------------------------------------------------------------------
+local GANDI_API_URL = os.getenv("GANDI_API_URL") or "https://api.gandi.net/v5/livedns"
+local GANDI_API_KEY
 
--- Try to set the _acme-challenge TXT records for <domain> to <txt_values>.
--- Probes each possible parent zone (longest first) until Gandi accepts one.
--- Returns the zone and record name on success, or nil on failure.
-local function dns_set_txt(domain, txt_values)
-    local labels = {}
-    for label in domain:gmatch("[^.]+") do
-        labels[#labels + 1] = label
+-- zone name -> true, filled lazily
+local zone_cache = {}
+
+local function headers(with_body)
+    local h = {
+        ["Authorization"] = { "Bearer " .. GANDI_API_KEY },
+        ["Accept"]        = { "application/json" },
+    }
+    if with_body then
+        h["Content-Type"] = { "application/json" }
     end
+    return h
+end
 
-    for i = 1, #labels - 1 do
-        local zone = table.concat(labels, ".", i + 1)
-        local name = "_acme-challenge." .. table.concat(labels, ".", 1, i)
-        local url  = string.format("%s/domains/%s/records/%s/TXT", GANDI_API_URL, zone, name)
-        local body = string.format('{"rrset_values":["%s"],"rrset_ttl":300}', table.concat(txt_values, '","'))
+-- A zone is one the account manages when GET /domains/<zone> succeeds.
+local function probe(zone)
+    local url = string.format("%s/domains/%s", GANDI_API_URL, zone)
+    local res = core.httpclient():get({ url = url, headers = headers(false) })
+    if res and res.status == 200 then
+        return true
+    end
+    if res and res.status ~= 404 then
+        core.log(core.warning, string.format(
+            "acme: Gandi zone lookup for %s returned status %s", zone, res.status))
+    end
+    return nil
+end
 
-        core.log(core.debug, string.format("acme: trying PUT %s", url))
+-- The URL of the TXT rrset for <fqdn>. Gandi names records relative to
+-- the zone. Returns nil when no zone holds <fqdn>.
+local function rrset_url(fqdn)
+    local zone = acme.find_zone(fqdn, zone_cache, probe)
+    if not zone then
+        return nil
+    end
+    local name = fqdn:sub(1, #fqdn - #zone - 1)
+    return string.format("%s/domains/%s/records/%s/TXT", GANDI_API_URL, zone, name)
+end
 
-        local hc  = core.httpclient()
-        local res = hc:put({
-            url     = url,
-            headers = {
-                ["Authorization"] = { "Bearer " .. GANDI_API_KEY },
-                ["Content-Type"]  = { "application/json" },
-            },
-            body = body,
-        })
-
-        if res and (res.status == 200 or res.status == 201) then
-            core.log(core.notice, string.format(
-                "acme: TXT record set: %s in zone %s", name, zone))
-            return zone, name
+-- Gandi stores TXT values with surrounding quotes, so a value may come
+-- back either bare or quoted.
+local function has_value(values, value)
+    local bare   = acme.json_str(value)
+    local quoted = acme.json_str('"' .. value .. '"')
+    for _, v in ipairs(values) do
+        if v == bare or v == quoted then
+            return true
         end
     end
-
-    core.log(core.alert, string.format(
-        "acme: failed to set TXT record for _acme-challenge.%s: no valid zone found", domain))
-    return nil, nil
+    return false
 end
 
--- Deletes the TXT record identified by <zone> and <name>.
-local function dns_del_txt(zone, name)
-    local url = string.format("%s/domains/%s/records/%s/TXT", GANDI_API_URL, zone, name)
+-- A PUT replaces the whole rrset, so read the values that are there and
+-- add ours. An apex and its wildcard need both values at once.
+local function set_txt(fqdn, value)
+    local url = rrset_url(fqdn)
+    if not url then
+        return nil, "no zone found"
+    end
 
-    core.log(core.notice, string.format("acme: DELETE %s", url))
+    local values = {}
+    local res = core.httpclient():get({ url = url, headers = headers(false) })
+    if res and res.status == 200 and res.body then
+        values = acme.json_strings(res.body, "rrset_values")
+    elseif not res or res.status ~= 404 then
+        return nil, string.format("GET %s returned status %s", url, res and res.status or "nil")
+    end
 
-    local hc  = core.httpclient()
-    local res = hc:delete({
-        url     = url,
-        headers = {
-            ["Authorization"] = { "Bearer " .. GANDI_API_KEY },
-        },
-    })
-
-    if not res or res.status ~= 204 then
-        local status = res and res.status or "nil"
-        core.log(core.alert, string.format(
-            "acme: Gandi DELETE failed for %s/%s (status=%s)", zone, name, status))
-        return false
+    if not has_value(values, value) then
+        values[#values + 1] = acme.json_str(value)
     end
 
-    core.log(core.notice, string.format(
-        "acme: TXT record deleted: %s in zone %s", name, zone))
+    local body = string.format('{"rrset_values":[%s],"rrset_ttl":300}', table.concat(values, ","))
+    res = core.httpclient():put({ url = url, headers = headers(true), body = body })
+    if not res or (res.status ~= 200 and res.status ~= 201) then
+        return nil, string.format("PUT %s returned status %s: %s",
+            url, res and res.status or "nil", res and res.body or "")
+    end
     return true
 end
 
--- ---------------------------------------------------------------------------
--- Tasks
--- ---------------------------------------------------------------------------
+-- Remove the TXT rrset. A missing rrset counts as removed.
+local function del_txt(fqdn)
+    local url = rrset_url(fqdn)
+    if not url then
+        return nil, "no zone found"
+    end
 
--- Track deployed TXT records per cert path so they can be cleaned up.
--- deployed[crt][domain] = { values = {...}, lock = queue, zone = ..., name = ... }
-local deployed = {}
+    local res = core.httpclient():delete({ url = url, headers = headers(false) })
+    if not res or (res.status ~= 204 and res.status ~= 404) then
+        return nil, string.format("DELETE %s returned status %s", url, res and res.status or "nil")
+    end
+    return true
+end
 
--- Spawn a background task per ACME_DEPLOY event to set the TXT record and
--- signal challenge readiness.  Using register_task keeps HTTP calls in a
--- plain task context.
-core.event_sub({"ACME_DEPLOY"}, function(event, data, sub, when)
-    local crt    = data.crtname
-    local domain = data.domain
-    local record = data.dns_record
-    local identifier = data.wildcard and ("*." .. domain) or domain
-    if not deployed[crt] then deployed[crt] = {} end
-    local rec = deployed[crt][domain]
-    if not rec then
-        rec = { values = {}, lock = core.queue() }
-        rec.lock:push(true)
-        deployed[crt][domain] = rec
+local function setup()
+    GANDI_API_KEY = os.getenv("GANDI_API_KEY")
+    if not GANDI_API_KEY then
+        return nil, "GANDI_API_KEY is not set in the environment"
     end
-    rec.values[#rec.values + 1] = record
+    return true
+end
 
-    core.register_task(function()
-        rec.lock:pop_wait()
-        local ok, zone, name = pcall(dns_set_txt, domain, rec.values)
-        rec.lock:push(true)
-        if not ok or not zone then
-            core.log(core.alert, string.format(
-                "acme: aborting challenge for crt=%s domain=%s: %s", crt, identifier, tostring(zone)))
-            return
-        end
-
-        -- Remember this record for cleanup on ACME_NEWCERT.
-        rec.zone, rec.name = zone, name
-
-        -- Signal HAProxy that the dns-01 challenge for this domain is ready.
-        local ok, ret = pcall(ACME.challenge_ready, crt, identifier)
-        if not ok then
-            core.log(core.alert, string.format(
-                "acme: challenge_ready error for crt=%s domain=%s: %s", crt, identifier, ret))
-        elseif ret == 0 then
-            core.log(core.notice, string.format(
-                "acme: all challenges ready for crt=%s, validation starting", crt))
-        else
-            core.log(core.info, string.format(
-                "acme: crt=%s domain=%s ready, %d challenge(s) still pending",
-                crt, identifier, ret))
-        end
-    end)
-end)
-
--- ACME_NEWCERT: remove the TXT records that were set for this certificate.
-core.event_sub({"ACME_NEWCERT"}, function(event, data, sub, when)
-    local crt = data.crtname
-    if not deployed[crt] then return end
-
-    core.register_task(function()
-        for _, rec in pairs(deployed[crt]) do
-            if rec.zone then dns_del_txt(rec.zone, rec.name) end
-        end
-        deployed[crt] = nil
-    end)
-end)
+acme.register{
+    name    = "gandi",
+    setup   = setup,
+    set_txt = set_txt,
+    del_txt = del_txt,
+}
