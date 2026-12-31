--- examples/lua/acme-dns01.lua.orig	1970-01-01 00:00:00 UTC
+++ examples/lua/acme-dns01.lua
@@ -0,0 +1,450 @@
+-- Provider-neutral dns-01 automation for the HAProxy ACME client.
+--
+-- This module does everything a dns-01 handler needs except talk to a DNS
+-- provider. It subscribes to the ACME_DEPLOY and ACME_NEWCERT events,
+-- works out which name must hold the TXT record, writes one record per
+-- challenge, tells HAProxy when a certificate's challenges are ready, and
+-- removes the records once the certificate is installed.
+--
+-- A provider script supplies the HTTP calls for one DNS API and registers
+-- them here. The acme-*.lua files next to this one are such providers,
+-- acme-gandi-livedns.lua for one.
+--
+-- Requires HAProxy >= 3.5 for the ACME event family. On older versions the
+-- subscription fails, the failure is logged, and dns-01 challenges must be
+-- answered by hand on the master CLI:
+--
+--     acme challenge_ready <crt> domain <domain>
+--
+-- HAProxy configuration:
+--
+-- global
+--     lua-prepend-path /usr/local/etc/haproxy/?.lua
+--     lua-load /usr/local/etc/haproxy/acme-gandi-livedns.lua
+--
+-- acme letsencrypt
+--     directory https://acme-v02.api.letsencrypt.org/directory
+--     contact admin@example.com
+--     challenge dns-01
+--     challenge-ready cli,dns
+--     provider-name gandi
+--     acme-vars "delegate.example.com=acme.example.org"
+--
+-- "provider-name" picks the provider when more than one is loaded. With a
+-- single provider it may be left out.
+--
+-- "acme-vars" is a comma separated list of key=value pairs. The keys this
+-- module reads:
+--
+--     delegate.<domain>=<fqdn>  write the TXT record for <domain> at <fqdn>
+--                               instead of _acme-challenge.<domain>
+--     delegate=<fqdn>           the same, for every domain of the section
+--
+-- Delegation needs a CNAME from _acme-challenge.<domain> to <fqdn>, set
+-- once by hand. The provider's API token then only needs write access to
+-- the zone holding <fqdn>.
+--
+-- Provider interface
+-- ------------------
+--
+-- A provider is a table with these fields:
+--
+--     name     string, matched against "provider-name"
+--     setup    optional function() -> true | nil, err
+--              Called once at registration. Return nil, err to leave the
+--              provider disabled, for example when its API token is not in
+--              the environment.
+--     set_txt  function(fqdn, value) -> true | nil, err
+--              Add a TXT record <fqdn> = <value>. Other TXT values at the
+--              same name must be kept: an apex and its wildcard share one
+--              name and need two records at once.
+--     del_txt  function(fqdn) -> true | nil, err
+--              Remove every TXT record at <fqdn>.
+--
+-- Register it with:
+--
+--     local acme = require("acme-dns01")
+--     acme.register(provider)
+--
+-- The module also offers helpers that providers share: labels(),
+-- find_zone(), json_str() and json_strings().
+
+local M = {}
+
+-- Overridable so tests can run without a live ACME task.
+M.challenge_ready = ACME and ACME.challenge_ready
+
+local providers  = {}
+local nproviders = 0
+local subscribed = false
+local pending    = 0
+
+-- Run <fn> in a task and keep count of tasks still running, so tests can
+-- wait for the module to go idle.
+local function spawn(fn)
+    pending = pending + 1
+    core.register_task(function()
+        local ok, err = pcall(fn)
+        pending = pending - 1
+        if not ok then
+            core.log(core.alert, "acme: task failed: " .. tostring(err))
+        end
+    end)
+end
+
+-- Per certificate work state, keyed by crt name:
+--   queue   pending challenges, each { domain, identifier, fqdn, record }
+--   running true while a worker task drains the queue
+--   names   fqdn -> true for every record written for this certificate
+--   swept   fqdn -> true once stale records at fqdn were removed
+--   ready   identifier -> true once challenge_ready() accepted it
+--   provider the provider every record of this certificate went to
+local state = {}
+
+-- ---------------------------------------------------------------------------
+-- Helpers shared with providers
+-- ---------------------------------------------------------------------------
+
+-- Split a name into its labels.
+function M.labels(fqdn)
+    local labels = {}
+    for label in fqdn:gmatch("[^.]+") do
+        labels[#labels + 1] = label
+    end
+    return labels
+end
+
+-- Find the zone holding <fqdn>. Candidate zones are the parents of <fqdn>,
+-- longest first, down to two labels. <probe>(zone) returns a provider
+-- specific handle (an id, or true) when the zone exists, or nil. Hits and
+-- misses are both kept in <cache>, which the provider owns, so a zone
+-- created after start-up is only seen after a reload. Returns zone,
+-- handle or nil, nil.
+function M.find_zone(fqdn, cache, probe)
+    local labels = M.labels(fqdn)
+
+    for i = 2, #labels - 1 do
+        local zone = table.concat(labels, ".", i)
+        local handle = cache[zone]
+        if handle == nil then
+            core.log(core.debug, string.format("acme: probing zone %s", zone))
+            handle = probe(zone) or false
+            cache[zone] = handle
+        end
+        if handle then
+            core.log(core.info, string.format("acme: %s is in zone %s", fqdn, zone))
+            return zone, handle
+        end
+    end
+
+    core.log(core.alert, string.format("acme: no zone found for %s", fqdn))
+    return nil, nil
+end
+
+-- Encode a string as a JSON string literal.
+function M.json_str(s)
+    return '"' .. s:gsub('[%c"\\]', function(c)
+        return string.format("\\u%04x", c:byte())
+    end) .. '"'
+end
+
+-- Return the string literals of the JSON array stored under <key> in
+-- <body>, still encoded, so they can be sent back as they are. Escaped
+-- quotes inside a literal are honoured. Returns an empty list when the
+-- key is absent.
+function M.json_strings(body, key)
+    local out = {}
+    local pos = body:find('"' .. key .. '"%s*:%s*%[')
+    if not pos then
+        return out
+    end
+    pos = body:find("%[", pos) + 1
+
+    while true do
+        local c = body:sub(pos, pos)
+        if c == "" or c == "]" then
+            return out
+        elseif c == '"' then
+            local start = pos
+            pos = pos + 1
+            while true do
+                c = body:sub(pos, pos)
+                if c == "" then
+                    return out
+                elseif c == "\\" then
+                    pos = pos + 2
+                elseif c == '"' then
+                    out[#out + 1] = body:sub(start, pos)
+                    pos = pos + 1
+                    break
+                else
+                    pos = pos + 1
+                end
+            end
+        else
+            pos = pos + 1
+        end
+    end
+end
+
+-- Parse an "acme-vars" string into a table. Pairs are separated by commas,
+-- keys and values by the first "=". Spaces around either are dropped.
+function M.parse_vars(vars)
+    local out = {}
+    if not vars then
+        return out
+    end
+    for pair in vars:gmatch("[^,]+") do
+        local k, v = pair:match("^%s*([^=]-)%s*=%s*(.-)%s*$")
+        if k and k ~= "" then
+            out[k] = v
+        end
+    end
+    return out
+end
+
+-- The name that must hold the TXT record for <domain>. A wildcard and
+-- its apex publish at the same owner, so a leading "*." is dropped (for
+-- events or tests that pass the identifier here). The wildcard bit is
+-- only used when signalling readiness, never in the DNS owner.
+function M.challenge_fqdn(domain, vars)
+    local base   = domain:gsub("^%*%.", "")
+    local target = vars["delegate." .. base] or vars["delegate"]
+    if target then
+        core.log(core.debug, string.format("acme: %s delegates to %s", base, target))
+        return target
+    end
+    return "_acme-challenge." .. base
+end
+
+-- ---------------------------------------------------------------------------
+-- Work
+-- ---------------------------------------------------------------------------
+
+local function pick_provider(data)
+    if data.provider then
+        local p = providers[data.provider]
+        if not p then
+            core.log(core.alert, string.format(
+                "acme: crt=%s names provider %q but it is not loaded",
+                data.crtname, data.provider))
+        end
+        return p
+    end
+    if nproviders == 1 then
+        local _, p = next(providers)
+        return p
+    end
+    core.log(core.alert, string.format(
+        "acme: crt=%s: %d providers are loaded, set provider-name in the acme section",
+        data.crtname, nproviders))
+    return nil
+end
+
+-- Mark the authorization <identifier> ready and log the outcome. The
+-- identifier is the exact authorization id: "*.example.com" for a
+-- wildcard, "example.com" for its apex. challenge_ready() marks a single
+-- authorization, so a second call for the same identifier reports it as
+-- not found. That is only an error when this module never marked it.
+local function signal(st, crt, identifier)
+    local ok, ret = pcall(M.challenge_ready, crt, identifier)
+    if ok then
+        st.ready[identifier] = true
+        if ret == 0 then
+            core.log(core.notice, string.format(
+                "acme: all challenges ready for crt=%s, validation starting", crt))
+        else
+            core.log(core.info, string.format(
+                "acme: crt=%s ready for %s, %d challenge(s) still pending",
+                crt, identifier, ret))
+        end
+    elseif st.ready[identifier] and tostring(ret):find("not found") then
+        core.log(core.info, string.format(
+            "acme: crt=%s %s was already marked ready", crt, identifier))
+    else
+        core.log(core.alert, string.format(
+            "acme: challenge_ready failed for crt=%s %s: %s", crt, identifier, ret))
+    end
+end
+
+-- Drain the queue of one certificate. Every record is written before any
+-- authorization is signalled, so an apex and its wildcard both have their
+-- TXT record in place before HAProxy may start validation.
+local function worker(crt)
+    local st = state[crt]
+    if not st then
+        return
+    end
+
+    repeat
+        local auths = {}
+        local seen  = {}
+
+        while #st.queue > 0 do
+            local job = table.remove(st.queue, 1)
+            local p   = st.provider
+
+            if not st.swept[job.fqdn] then
+                st.swept[job.fqdn] = true
+                local ok, err = p.del_txt(job.fqdn)
+                if not ok then
+                    core.log(core.warning, string.format(
+                        "acme: could not remove stale TXT records at %s: %s",
+                        job.fqdn, err or "unknown error"))
+                end
+            end
+
+            local ok, err = p.set_txt(job.fqdn, job.record)
+            if ok then
+                st.names[job.fqdn] = true
+                core.log(core.notice, string.format(
+                    "acme: TXT record set for crt=%s domain=%s at %s",
+                    crt, job.domain, job.fqdn))
+                if not seen[job.identifier] then
+                    seen[job.identifier] = true
+                    auths[#auths + 1] = job.identifier
+                end
+            else
+                core.log(core.alert, string.format(
+                    "acme: TXT record failed for crt=%s domain=%s at %s: %s",
+                    crt, job.domain, job.fqdn, err or "unknown error"))
+            end
+        end
+
+        for _, identifier in ipairs(auths) do
+            signal(st, crt, identifier)
+        end
+    until #st.queue == 0
+end
+
+-- Handle one ACME_DEPLOY event. Exposed so tests can feed events in.
+function M.deploy(data)
+    local crt = data.crtname
+    local p   = pick_provider(data)
+    if not p then
+        return
+    end
+
+    local st = state[crt]
+    if not st then
+        st = { queue = {}, running = false, names = {}, swept = {}, ready = {},
+               provider = p }
+        state[crt] = st
+    end
+
+    local vars = M.parse_vars(data.vars)
+    -- The authorization identifier passed to challenge_ready(): the base
+    -- domain with a "*." prefix for a wildcard authorization. The TXT
+    -- record owner stays the base domain regardless.
+    local identifier = (data.wildcard and "*." or "") .. data.domain
+    st.queue[#st.queue + 1] = {
+        domain     = data.domain,
+        identifier = identifier,
+        fqdn       = M.challenge_fqdn(data.domain, vars),
+        record     = data.dns_record,
+    }
+
+    if not st.running then
+        st.running = true
+        spawn(function()
+            local ok, err = pcall(worker, crt)
+            st.running = false
+            if not ok then
+                error(err, 0)
+            end
+        end)
+    end
+end
+
+-- Handle one ACME_NEWCERT event: remove every record written for the
+-- certificate. Exposed so tests can feed events in.
+function M.newcert(data)
+    local crt = data.crtname
+    local st  = state[crt]
+    if not st then
+        return
+    end
+    state[crt] = nil
+
+    spawn(function()
+        for fqdn, _ in pairs(st.names) do
+            local ok, err = st.provider.del_txt(fqdn)
+            if ok then
+                core.log(core.notice, string.format(
+                    "acme: TXT records removed for crt=%s at %s", crt, fqdn))
+            else
+                core.log(core.alert, string.format(
+                    "acme: could not remove TXT records for crt=%s at %s: %s",
+                    crt, fqdn, err or "unknown error"))
+            end
+        end
+    end)
+end
+
+-- True while a deploy or cleanup task is still running. Used by tests.
+function M.busy()
+    return pending > 0
+end
+
+-- ---------------------------------------------------------------------------
+-- Registration
+-- ---------------------------------------------------------------------------
+
+local function on_deploy(event, data, sub, when)
+    M.deploy(data)
+end
+
+local function on_newcert(event, data, sub, when)
+    M.newcert(data)
+end
+
+local function subscribe()
+    if subscribed then
+        return true
+    end
+    local ok, err = pcall(core.event_sub, {"ACME_DEPLOY"}, on_deploy)
+    if not ok then
+        core.log(core.alert, string.format(
+            "acme: dns-01 automation disabled (%s); "
+            .. "answer challenges with 'acme challenge_ready' on the master CLI",
+            tostring(err)))
+        return false
+    end
+    core.event_sub({"ACME_NEWCERT"}, on_newcert)
+    subscribed = true
+    return true
+end
+
+-- Register a provider. Returns true when it is active, or false when it
+-- was left disabled. A disabled provider is never fatal: the FreeBSD rc
+-- script runs "haproxy -c" before the service environment is exported,
+-- and a hard error there would stop the service from starting at all.
+function M.register(p)
+    assert(type(p) == "table" and type(p.name) == "string", "acme: provider needs a name")
+    assert(type(p.set_txt) == "function", "acme: provider " .. p.name .. " needs set_txt")
+    assert(type(p.del_txt) == "function", "acme: provider " .. p.name .. " needs del_txt")
+
+    if p.setup then
+        local ok, err = p.setup()
+        if not ok then
+            core.log(core.alert, string.format(
+                "acme: provider %s disabled (%s); "
+                .. "answer challenges with 'acme challenge_ready' on the master CLI",
+                p.name, tostring(err)))
+            return false
+        end
+    end
+
+    if not providers[p.name] then
+        nproviders = nproviders + 1
+    end
+    providers[p.name] = p
+
+    if not subscribe() then
+        return false
+    end
+    core.log(core.info, string.format("acme: dns-01 provider %s registered", p.name))
+    return true
+end
+
+return M
