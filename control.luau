-- Shared by each isolated entry VM. All mutations use argv: the shell below only
-- receives keys and values as positional parameters, never interpolated.
--
-- Since Noctalia 5.8 an entry is reloaded as soon as a setting it read through
-- getSetting changes. A chain of async config-set calls driven from Luau is cut
-- after its first write, so every multi-key write runs in one external process.
-- The native noctalia.nightlight setters act at once but only at runtime (they
-- do not touch settings.toml), so on/off uses both.
local M = {}
local busy = false
local NAME = "Modalità notte"
local nl = noctalia.nightlight
function M.get(key)
    return noctalia.getSetting(key)
end
function M.state()
    if nl and nl.state then
        local ok, s = pcall(nl.state)
        if ok and type(s) == "table" then return s end
    end
    return {
        enabled = M.get("nightlight.enabled") == true,
        force = M.get("nightlight.force") == true,
        active = false,
        nightTemperature = M.get("nightlight.temperature_night"),
    }
end
-- config-set parses its value as a TOML literal: a bare 20:00 is a TOML time,
-- not a string, and the native schema rejects it. Quote strings explicitly.
function M.encode(value)
    if type(value) == "string" then
        return '"' .. string.gsub(string.gsub(value, "\\", "\\\\"), '"', '\\"') .. '"'
    end
    return tostring(value)
end
-- The service filters the screen only when enabled; force alone does nothing.
function M.on()
    return M.state().enabled == true
end
function M.filtering()
    local s = M.state()
    return s.enabled == true and (s.force == true or s.active == true)
end
-- Sets enabled/force (plus any other changes) and persists everything at once.
function M.mode(enabled, force, changes, done)
    if nl and nl.setEnabled and nl.setForce then
        -- Immediate effect; failure is not fatal, the persisted write follows.
        pcall(function()
            if enabled then nl.setEnabled(true); nl.setForce(force) else nl.setForce(false); nl.setEnabled(false) end
        end)
    end
    local all = table.clone(changes or {})
    -- Enable first when turning on, drop force first when turning off.
    if enabled then
        table.insert(all, { "nightlight.enabled", true }); table.insert(all, { "nightlight.force", force })
    else
        table.insert(all, { "nightlight.force", false }); table.insert(all, { "nightlight.enabled", false })
    end
    return M.apply(all, done)
end
-- Writes every key in one process; done() may never run if this entry reloads
-- meanwhile, but the writes themselves always complete. Returns true while a
-- write is pending (done() will be called later), false otherwise.
function M.apply(changes, done)
    if busy then return false end
    if #changes == 0 then
        if done then done(true) end
        return false
    end
    busy = true
    local argv = { "sh", "-c", 'while [ "$#" -gt 1 ]; do noctalia msg config-set "$1" "$2" || exit 1; shift 2; done', "night-mode" }
    for _, change in changes do
        table.insert(argv, change[1])
        table.insert(argv, M.encode(change[2]))
    end
    local started = noctalia.runAsync(argv, function(result)
        busy = false
        local ok = result.exitCode == 0 and not result.timedOut
        if not ok then
            noctalia.notifyError(NAME, "Impossibile salvare le impostazioni: " .. tostring(result.stderr))
        end
        if done then done(ok) end
    end)
    if not started then
        busy = false
        noctalia.notifyError(NAME, "Impossibile avviare noctalia msg.")
        if done then done(false) end
    end
    return started
end
function M.clearOverride()
    if nl and nl.setTemperature then pcall(nl.setTemperature, nil) end
end
function M.toggle(done)
    -- Manual actions persist until the user resumes the selected schedule.
    if M.filtering() then return M.mode(false, false, nil, done) end
    return M.mode(true, true, nil, done)
end
function M.open()
    noctalia.togglePanel("mttbrbr/night-mode:panel")
end
return M
