local control = require("./control.luau")
local busy = false
local message = ""
local startTime = "20:00"
local endTime = "07:00"
local temperature = 4000
local function section(title, child)
    return ui.column({ gap = 6 }, { ui.label({ text = title, color = "on_surface_variant" }), child })
end
local function apply(changes)
    if busy then return end
    busy = true
    control.apply(changes, function(ok)
        busy = false
        message = if ok then "Settings saved." else "Could not save: check the notification."
        render()
    end)
    render()
end
local function validTime(value)
    local h, m = string.match(value, "^(%d%d):(%d%d)$")
    return h ~= nil and tonumber(h) < 24 and tonumber(m) < 60
end
function render()
    local enabled = control.on()
    local forced = control.get("nightlight.force") == true
    local custom = control.get("location.custom_schedule") == true
    local status = if not enabled then "Off" elseif forced then "On manually" elseif custom then "Custom schedule" else "Sunset to sunrise"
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
                    control.toggle(function() busy = false; render() end)
                    render()
                end }),
                ui.button({ text = "Resume schedule", onClick = function()
                    apply({ { "nightlight.enabled", true }, { "nightlight.force", false } })
                end }),
            }),
            section("Temperature: " .. tostring(temperature) .. " K · fewer Kelvin = warmer", ui.column({ gap = 6 }, {
                ui.slider({ min = 1500, max = 6400, step = 100, value = temperature, onChange = function(v)
                    temperature = math.clamp(math.floor((tonumber(v) or 4000) / 100) * 100, 1500, 6400)
                    render()
                end }),
                ui.button({ text = "Apply temperature", onClick = function()
                    -- Keep native day/night validation valid even with a customized day temperature.
                    apply({ { "nightlight.temperature_day", 6500 }, { "nightlight.temperature_night", temperature } })
                end }),
            })),
            section("Schedule", ui.column({ gap = 8 }, {
                ui.button({ text = "Use sunset and sunrise", onClick = function()
                    apply({ { "location.custom_schedule", false }, { "nightlight.enabled", true }, { "nightlight.force", false } })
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
                    apply({ { "location.sunset", startTime }, { "location.sunrise", endTime }, { "location.custom_schedule", true }, { "nightlight.enabled", true }, { "nightlight.force", false } })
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
    temperature = tonumber(control.get("nightlight.temperature_night")) or 4000
    startTime = control.get("location.sunset") or "20:00"
    endTime = control.get("location.sunrise") or "07:00"
    render()
end
function update() render() end
noctalia.setUpdateInterval(1000)
