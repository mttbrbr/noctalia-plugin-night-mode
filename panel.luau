local control = require("./control.luau")
local busy = false
local message = ""
local startTime = "20:00"
local endTime = "07:00"
local temperature = 4000
local function section(title, child)
    return ui.column({ gap = 6 }, { ui.label({ text = title, color = "on_surface_variant" }), child })
end
local function apply(changes, enable, okText)
    if busy then return end
    local function finished(ok)
        busy = false
        message = if ok then (okText or "Settings saved.") else "Could not save: check the notification."
        render()
    end
    -- enable: turn the service on in schedule mode, in the same write as changes.
    busy = true
    local pending = if enable then control.mode(true, false, changes, finished) else control.apply(changes, finished)
    if not pending then busy = false end
    render()
end
-- Also runs at load: since Noctalia 5.8 the entry reloads when a setting it reads changes.
local function load()
    temperature = math.clamp(tonumber(control.get("nightlight.temperature_night")) or 4000, 1500, 6400)
    -- Unset schedule keys read back as nil or "": both mean "use the defaults".
    local sunset, sunrise = control.get("location.sunset"), control.get("location.sunrise")
    startTime = if type(sunset) == "string" and sunset ~= "" then sunset else "20:00"
    endTime = if type(sunrise) == "string" and sunrise ~= "" then sunrise else "07:00"
end
local function validTime(value)
    local h, m = string.match(value, "^(%d%d):(%d%d)$")
    return h ~= nil and tonumber(h) < 24 and tonumber(m) < 60
end
function render()
    local state = control.state()
    local custom = control.get("location.custom_schedule") == true
    local status = if state.enabled ~= true then "Off"
        elseif state.force == true then "On manually"
        elseif custom then "Custom schedule"
        else "Sunset to sunrise"
    if state.enabled == true and state.force ~= true then
        status ..= if state.active == true then " · filter active" else " · waiting for night"
    end
    panel.render(ui.column({ gap = 14, flexGrow = 1 }, {
        ui.row({ justify = "space_between" }, {
            ui.label({ text = "Night mode", fontSize = 20, fontWeight = "bold" }),
            ui.button({ glyph = "close", onClick = function() panel.close() end }),
        }),
        ui.scroll({ gap = 14, flexGrow = 1 }, {
            ui.label({ text = status .. " · all compatible monitors", color = "primary" }),
            ui.row({ gap = 10 }, {
                ui.button({ text = "Turn on / off", onClick = function()
                    if busy then return end
                    busy = true
                    if not control.toggle(function() busy = false; render() end) then busy = false end
                    render()
                end }),
                ui.button({ text = "Resume schedule", onClick = function()
                    apply({}, true)
                end }),
            }),
            section("Temperature: " .. tostring(temperature) .. " K · fewer Kelvin = warmer", ui.column({ gap = 6 }, {
                ui.slider({ min = 1500, max = 6400, step = 100, value = temperature, onChange = function(v)
                    temperature = math.clamp(math.floor((tonumber(v) or 4000) / 100) * 100, 1500, 6400)
                    render()
                end }),
                ui.button({ text = "Apply temperature", onClick = function()
                    -- Keep native day/night validation valid even with a customized day temperature.
                    -- A runtime override (nightlight-temperature-set) would hide the saved value.
                    control.clearOverride()
                    apply({ { "nightlight.temperature_day", 6500 }, { "nightlight.temperature_night", temperature } }, false,
                        if control.filtering() then "Temperature applied."
                        else "Temperature saved: the filter is off now, turn it on to see it.")
                end }),
            })),
            section("Schedule", ui.column({ gap = 8 }, {
                ui.button({ text = "Use sunset and sunrise", onClick = function()
                    apply({ { "location.custom_schedule", false } }, true)
                end }),
                ui.row({ gap = 8 }, {
                    ui.input({ key = "start", value = startTime, placeholder = "Start HH:MM", onChange = function(v) startTime = v end }),
                    ui.input({ key = "end", value = endTime, placeholder = "End HH:MM", onChange = function(v) endTime = v end }),
                }),
                ui.button({ text = "Use these times", onClick = function()
                    if not validTime(startTime) or not validTime(endTime) or startTime == endTime then
                        message = "Enter two different times in HH:MM format (00:00–23:59)."
                        render()
                        return
                    end
                    apply({ { "location.sunset", startTime }, { "location.sunrise", endTime }, { "location.custom_schedule", true } }, true)
                end }),
            })),
            ui.label({ text = "The schedule uses Noctalia’s global location and times, so it also affects the automatic theme. The native transition lasts one hour, centered on the chosen time." }),
            ui.button({ text = "Set location for sunset", onClick = function()
                noctalia.runAsync({ "noctalia", "msg", "settings-open", "location" })
            end }),
            ui.label({ text = if busy then "Saving…" else message, color = "on_surface_variant" }),
        }),
    }))
end
function onOpen()
    load()
    render()
end
function update() render() end
load()
noctalia.setUpdateInterval(1000)
