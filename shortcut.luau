local control = require("./control.luau")
function update()
    shortcut.setLabel(if control.on() then "Night mode · on" else "Night mode · off")
    shortcut.setIcon("moon", "sun")
    shortcut.setActive(control.on())
    shortcut.setEnabled(true)
end
function onClick()
    control.toggle(update)
end
function onRightClick()
    control.open()
end
noctalia.setUpdateInterval(1000)
update()
