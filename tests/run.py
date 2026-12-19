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
local writes = 0
local runtime = {enabled = false, force = false}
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
   -- One sh process running config-set per key/value pair, like control.apply.
   assert(argv[1] == "sh" and argv[2] == "-c", "writes must run in a single process")
   local ok = not fail
   local i = 5
   while ok and argv[i + 1] ~= nil do
    -- Like the real config-set, parse the value as a TOML literal: strings must be quoted.
    local v = argv[i + 1]
    local quoted = string.match(v, '^"(.*)"$')
    local value = if v == "true" then true elseif v == "false" then false
     elseif quoted then quoted else tonumber(v)
    ok = value ~= nil
    if ok then settings[argv[i]] = value end
    i += 2
   end
   writes += 1
   callback({exitCode = if ok then 0 else 1, timedOut = false, stderr = "mock"})
  end
  return true
 end,
 -- Runtime-only native service: it does not write settings.
 nightlight = {
  state = function() return {enabled = runtime.enabled, force = runtime.force, active = runtime.enabled and runtime.force} end,
  setEnabled = function(v) runtime.enabled = v end,
  setForce = function(v) runtime.force = v end,
  setTemperature = function() end,
 },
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
assert(settings["nightlight.enabled"] and settings["nightlight.force"], "toggle on must persist both keys")
assert(runtime.enabled and runtime.force, "toggle on must act at runtime")
control.toggle()
assert(not settings["nightlight.enabled"] and not settings["nightlight.force"], "toggle off must persist both keys")
fail = true
control.toggle()
assert(errors == 1 and not settings["nightlight.enabled"])
fail = false
runtime.enabled = false; runtime.force = false
onOpen()
find("start", "input").onChange("25:00")
local before = writes
find("Usa questi orari", "button").onClick()
assert(writes == before and not settings["location.custom_schedule"])
find("start", "input").onChange("22:30")
find("end", "input").onChange("06:15")
before = writes
find("Usa questi orari", "button").onClick()
assert(writes == before + 1, "schedule must be written in one process")
assert(settings["location.custom_schedule"] == true)
assert(settings["location.sunset"] == "22:30" and settings["location.sunrise"] == "06:15")
assert(settings["nightlight.enabled"] and not settings["nightlight.force"])
find("Usa tramonto e alba", "button").onClick()
assert(settings["location.custom_schedule"] == false)
settings["nightlight.force"] = true
find("Riprendi routine", "button").onClick()
assert(settings["nightlight.enabled"] and not settings["nightlight.force"])
local function slider(node)
 if node.kind == "slider" then return node.props end
 for _, child in node.children do local result = slider(child); if result then return result end end
end
slider(tree).onChange("1500")
find("Applica temperatura", "button").onClick()
assert(settings["nightlight.temperature_night"] == 1500 and settings["nightlight.temperature_day"] == 6500)
print("PASS: manual toggle, IPC failure, invalid times, overnight routine, solar mode, resume, temperature")
'''
with tempfile.TemporaryDirectory() as tmp:
    script = Path(tmp) / 'test.luau'
    script.write_text(mock + '\nlocal control = (function()\n' + control + '\nend)()\n' + panel + checks)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(script)], check=True)
