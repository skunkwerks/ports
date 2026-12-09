--- examples/lua/acme-cloudflare.lua.orig	1970-01-01 00:00:00 UTC
+++ examples/lua/acme-cloudflare.lua
@@ -0,0 +1,148 @@
+-- ACME dns-01 provider for the Cloudflare DNS API, on top of acme-dns01.lua
+--
+-- HAProxy Configuration:
+--
+-- global
+--     lua-prepend-path /usr/local/etc/haproxy/?.lua
+--     lua-load /usr/local/etc/haproxy/acme-cloudflare.lua
+--
+-- acme letsencrypt
+--     directory https://acme-v02.api.letsencrypt.org/directory
+--     contact admin@example.com
+--     challenge dns-01
+--     challenge-ready cli,dns
+--     provider-name cloudflare
+--
+-- crt-store certs
+--     crt-base /usr/local/etc/haproxy/ssl
+--     key-base /usr/local/etc/haproxy/ssl
+--     load crt "example.com.pem" acme letsencrypt domains "example.com,*.example.com"
+--
+-- Start HAProxy with CLOUDFLARE_DNS_API_TOKEN in its environment. The
+-- token needs Zone:DNS:Edit on the zones holding the challenge names
+-- (https://dash.cloudflare.com/profile/api-tokens). With delegation the
+-- token only needs access to the zone the challenges are delegated to.
+-- When the variable is missing the provider is left disabled and HAProxy
+-- still starts. See acme-dns01.lua for the "acme-vars" keys, delegation
+-- and the manual fallback.
+--
+-- CLOUDFLARE_API_URL overrides the API base URL, for tests.
+
+local acme = require("acme-dns01")
+
+local CF_API_URL = os.getenv("CLOUDFLARE_API_URL") or "https://api.cloudflare.com/client/v4"
+local CF_TOKEN
+
+-- zone name -> zone id, filled lazily
+local zone_cache = {}
+
+local function headers(with_body)
+    local h = {
+        ["Authorization"] = { "Bearer " .. CF_TOKEN },
+        ["Accept"]        = { "application/json" },
+    }
+    if with_body then
+        h["Content-Type"] = { "application/json" }
+    end
+    return h
+end
+
+-- Look a zone up by name. Returns its id when the account holds it.
+local function probe(zone)
+    local url = string.format("%s/zones?name=%s&status=active", CF_API_URL, zone)
+    local res = core.httpclient():get({ url = url, headers = headers(false) })
+
+    if not res or res.status ~= 200 then
+        core.log(core.warning, string.format(
+            "acme: Cloudflare zone lookup for %s returned status %s",
+            zone, res and res.status or "nil"))
+        return nil
+    end
+    if not res.body or res.body:find('"result"%s*:%s*%[%s*%]') then
+        return nil
+    end
+
+    local id = res.body:match('"id"%s*:%s*"(%x+)"')
+    if id and #id == 32 then
+        return id
+    end
+    return nil
+end
+
+-- Add one TXT record. Several records may share a name, which is what an
+-- apex and its wildcard need.
+local function set_txt(fqdn, value)
+    local _, zone_id = acme.find_zone(fqdn, zone_cache, probe)
+    if not zone_id then
+        return nil, "no zone found"
+    end
+
+    local url  = string.format("%s/zones/%s/dns_records", CF_API_URL, zone_id)
+    local body = string.format(
+        '{"type":"TXT","name":%s,"content":%s,"ttl":60,"comment":"haproxy acme dns-01"}',
+        acme.json_str(fqdn), acme.json_str(value))
+
+    local res = core.httpclient():post({ url = url, headers = headers(true), body = body })
+
+    -- 81058: an identical record is already there. The CA will see it.
+    if res and res.status == 400 and res.body and res.body:find('"code"%s*:%s*81058') then
+        core.log(core.info, string.format("acme: TXT record already present at %s", fqdn))
+        return true
+    end
+
+    if not res or res.status ~= 200 then
+        return nil, string.format("POST %s returned status %s: %s",
+            url, res and res.status or "nil", res and res.body or "")
+    end
+    return true
+end
+
+-- Delete every TXT record at <fqdn>. Records are listed rather than
+-- remembered so ones left behind by a restart go too.
+local function del_txt(fqdn)
+    local _, zone_id = acme.find_zone(fqdn, zone_cache, probe)
+    if not zone_id then
+        return nil, "no zone found"
+    end
+
+    local url = string.format("%s/zones/%s/dns_records?type=TXT&name=%s&per_page=100",
+        CF_API_URL, zone_id, fqdn)
+    local res = core.httpclient():get({ url = url, headers = headers(false) })
+    if not res or res.status ~= 200 or not res.body then
+        return nil, string.format("GET %s returned status %s", url, res and res.status or "nil")
+    end
+
+    local failed = 0
+    for rid in res.body:gmatch('"id"%s*:%s*"(%x+)"') do
+        if #rid == 32 and rid ~= zone_id then
+            local durl = string.format("%s/zones/%s/dns_records/%s", CF_API_URL, zone_id, rid)
+            local dres = core.httpclient():delete({ url = durl, headers = headers(false) })
+            if not dres or dres.status ~= 200 then
+                failed = failed + 1
+                core.log(core.alert, string.format(
+                    "acme: Cloudflare DELETE failed for %s id=%s (status=%s)",
+                    fqdn, rid, dres and dres.status or "nil"))
+            end
+        end
+    end
+
+    if failed > 0 then
+        return nil, string.format("%d record(s) could not be deleted", failed)
+    end
+    return true
+end
+
+local function setup()
+    CF_TOKEN = os.getenv("CLOUDFLARE_DNS_API_TOKEN")
+    if not CF_TOKEN then
+        return nil, "CLOUDFLARE_DNS_API_TOKEN is not set in the environment"
+    end
+    return true
+end
+
+acme.register{
+    name    = "cloudflare",
+    setup   = setup,
+    set_txt = set_txt,
+    del_txt = del_txt,
+}
