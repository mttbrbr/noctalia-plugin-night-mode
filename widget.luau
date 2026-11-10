local control = require("./control.luau")
function update()
    barWidget.setGlyph(if control.on() then "moon" else "sun")
    barWidget.setText(tostring(control.get("nightlight.temperature_night") or 4000) .. " K")
    barWidget.setTooltip("Modalità notte: clic per il pannello, clic destro per attivare/disattivare")
end
function onClick() control.open() end
function onRightClick() control.toggle(update) end
function onIpc(event)
    if event == "toggle" then control.toggle(update)
    elseif event == "open" then control.open() end
end
noctalia.setUpdateInterval(1000)
update()
