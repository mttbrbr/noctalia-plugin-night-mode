"""Exercise the actual Luau entries against a deterministic Noctalia API mock.
Usage: python3 tests/run.py /path/to/luau
"""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
mock = r'''
local settings = { ["nightlight.enabled"] = false, ["nightlight.force"] = false,
 ["nightlight.temperature_night"] = 4000, ["location.sunset"] = "20:00", ["location.sunrise"] = "07:00" }
local fail = false
local errors = 0
local tree
local ui = setmetatable({}, {__index = function(_, kind)
 return function(props, children) return {kind = kind, props = props, children = children or {}} end
end})
local panel = {render = function(t) tree = t end, close = function() end}
local noctalia = {
 getSetting = function(key) return settings[key] end,
 runAsync = function(argv, callback)
  assert(type(argv) == "table", "must use argv")
  if callback then
   if not fail then
    local v = argv[5]
    settings[argv[4]] = if v == "true" then true elseif v == "false" then false else tonumber(v) or v
   end
   callback({exitCode = if fail then 1 else 0, timedOut = false, stderr = "mock"})
  end
  return true
 end,
 notifyError = function() errors += 1 end,
 togglePanel = function() end,
 setUpdateInterval = function() end,
}
local function find(text, kind, node)
 node = node or tree
 if (not kind or node.kind == kind) and (node.props.text == text or node.props.key == text) then return node.props end
 for _, child in node.children do local result = find(text, kind, child); if result then return result end end
 return nil
end
'''
control = (root / 'control.luau').read_text()
panel = (root / 'panel.luau').read_text().replace('local control = require("./control.luau")', '')
checks = r'''
control.toggle()
assert(settings["nightlight.enabled"] and settings["nightlight.force"])
control.toggle()
assert(not settings["nightlight.enabled"] and not settings["nightlight.force"])
fail = true
control.toggle()
assert(errors == 1 and not settings["nightlight.enabled"])
fail = false
onOpen()
find("start", "input").onChange("25:00")
find("Usa questi orari", "button").onClick()
assert(not settings["location.custom_schedule"])
find("start", "input").onChange("22:30")
find("end", "input").onChange("06:15")
find("Usa questi orari", "button").onClick()
assert(settings["location.custom_schedule"] == true)
assert(settings["location.sunset"] == "22:30" and settings["location.sunrise"] == "06:15")
assert(settings["nightlight.enabled"] and not settings["nightlight.force"])
find("Usa tramonto e alba", "button").onClick()
assert(settings["location.custom_schedule"] == false)
local function slider(node)
 if node.kind == "slider" then return node.props end
 for _, child in node.children do local result = slider(child); if result then return result end end
end
slider(tree).onChange("1500")
find("Applica temperatura", "button").onClick()
assert(settings["nightlight.temperature_night"] == 1500 and settings["nightlight.temperature_day"] == 6500)
print("PASS: manual toggle, IPC failure, invalid times, overnight routine, solar mode, temperature")
'''
with tempfile.TemporaryDirectory() as tmp:
    script = Path(tmp) / 'test.luau'
    script.write_text(mock + '\nlocal control = (function()\n' + control + '\nend)()\n' + panel + checks)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(script)], check=True)
