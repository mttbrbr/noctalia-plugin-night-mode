-- Shared by each isolated entry VM. All mutations use argv, never a shell.
local M = {}
local busy = false
function M.get(key)
    return noctalia.getSetting(key)
end
function M.on()
    return M.get("nightlight.enabled") == true or M.get("nightlight.force") == true
end
function M.apply(changes, done)
    if busy then return false end
    busy = true
    local function nextChange(index)
        if index > #changes then
            busy = false
            if done then done(true) end
            return
        end
        local change = changes[index]
        local started = noctalia.runAsync({ "noctalia", "msg", "config-set", change[1], tostring(change[2]) }, function(result)
            if result.exitCode ~= 0 or result.timedOut then
                busy = false
                noctalia.notifyError("Modalità notte", "Impossibile salvare " .. change[1] .. ": " .. result.stderr)
                if done then done(false) end
            else
                nextChange(index + 1)
            end
        end)
        if not started then
            busy = false
            noctalia.notifyError("Modalità notte", "Impossibile avviare noctalia msg.")
            if done then done(false) end
        end
    end
    nextChange(1)
    return true
end
function M.toggle(done)
    -- Manual actions persist until the user resumes the selected schedule.
    if M.on() then
        return M.apply({ { "nightlight.enabled", false }, { "nightlight.force", false } }, done)
    end
    return M.apply({ { "nightlight.force", true }, { "nightlight.enabled", true } }, done)
end
function M.open()
    noctalia.togglePanel("mttbrbr/night-mode:panel")
end
return M
