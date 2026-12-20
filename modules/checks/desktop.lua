local binds, hooks, screens, spaces = {}, {}, {}, {}
local current, last, count = nil, nil, 0
local function chord(keys)
  local parts = {}
  for token in keys:lower():gmatch("[^ +]+") do table.insert(parts, token) end
  table.sort(parts)
  return table.concat(parts, "+")
end
local function dispatcher(prefix)
  return setmetatable({}, { __index = function(_, name)
    return function(args) return { name = prefix .. name, args = args } end
  end })
end
local dsp = dispatcher("")
dsp.window, dsp.workspace, dsp.group = dispatcher("window."), dispatcher("workspace."), dispatcher("group.")
local function dispatch(action)
  last = action
  local opts = action.args
  if action.name == "workspace.change_id" then
    assert(not spaces[opts.id])
    local ws = assert(spaces[opts.workspace])
    spaces[opts.workspace], spaces[opts.id], ws.id = nil, ws, opts.id
  elseif action.name == "workspace.rename" then
    spaces[opts.workspace].name = opts.name
  elseif action.name == "workspace.move" then
    spaces[opts.workspace].monitor = screens[opts.monitor]
  elseif action.name == "focus" and type(opts.workspace) == "number" then
    local ws = assert(spaces[opts.workspace])
    current = ws.monitor
    current.active_workspace = ws
  end
end

local panel_disabled, panel_name = false, "eDP-1"
hl = {
  monitor = function(rule)
    assert(rule.output == panel_name)
    panel_disabled = rule.disabled
  end,
  get_monitors = function()
    local list = {}
    for _, screen in pairs(screens) do table.insert(list, screen) end
    return list
  end,
  dsp = dsp, dispatch = dispatch,
  bind = function(keys, action, opts)
    assert(opts.description and #opts.description > 0, keys)
    assert(not binds[chord(keys)], "duplicate chord " .. keys)
    binds[chord(keys)] = { action = action, repeating = opts.repeating }
    count = count + 1
  end,
  on = function(event, callback) hooks[event] = callback end,
  exec_cmd = function(cmd) last = cmd end,
  get_workspace = function(id) return spaces[id] end,
  get_active_monitor = function() return current end,
  get_active_workspace = function() return current.active_workspace end,
  get_monitor = function(side) return side == "r" and screens["DP-1"] or nil end,
  workspace_rule = function(rule)
    local id = tonumber(rule.workspace)
    local ws = spaces[id] or { id = id, name = tostring(id), is_empty = true, tiled_layout = "dwindle" }
    if rule.layout then ws.tiled_layout = rule.layout end
    if rule.monitor and not ws.monitor then ws.monitor = screens[rule.monitor] end
    spaces[id] = ws
    return { set_enabled = function(_, enabled) spaces[id].persistent = enabled end }
  end,
}
local function press(keys)
  local binding = assert(binds[chord(keys)], keys)
  last = nil
  if type(binding.action) == "function" then binding.action() else dispatch(binding.action) end
  return last, binding.repeating
end
local function connect(name, serial)
  local monitor = { name = name, description = "Display " .. serial, serial = serial }
  function monitor:set_workspace(id) self.active_workspace = spaces[id] end
  screens[name] = monitor
  hooks["monitor.added"](monitor)
  return monitor
end
local function disconnect(screen, backup)
  screens[screen.name] = nil
  for _, ws in pairs(spaces) do
    if ws.monitor == screen then ws.monitor = backup end
  end
  screen.active_workspace = nil
  hooks["monitor.removed"](screen)
end
package.path = os.getenv("XDG_CONFIG_HOME") .. "/hypr/?.lua;" .. package.path
local saved = assert(io.open(os.getenv("XDG_STATE_HOME") .. "/hypr-monitors", "w"))
saved:write("Display desk\nDisplay  ABC-123\nDisplay  DP-9\n")
saved:close()
for i = 1, #arg do dofile(arg[i]) end
assert(press("Print").args == "desktop-capture region")
assert(press("ALT+Print").args == "desktop-capture record")
assert(press("SUPER+CTRL+C").args == "desktop-capture menu")
assert(press("SUPER+1") == nil)
current = { name = "mirror" }
assert(press("SUPER+SHIFT+1") == nil)
local panel, external = connect("eDP-1", "panel"), connect("DP-1", "desk")
current = external
for i = 1, 10 do
  local key = tostring(i % 10)
  press("SUPER+" .. key)
  assert(current == external and current.active_workspace.id == 10+i)
  assert(current.active_workspace.name == tostring(i))
  assert(panel.active_workspace.id == 1)
  local move = press("SUPER+SHIFT+" .. key)
  assert(move.args.workspace == 10+i and move.args.follow)
  local send = press("SUPER+SHIFT+ALT+" .. key)
  assert(send.args.workspace == 10+i and send.args.follow == false)
end
assert(press("SUPER+CTRL+Tab").args.workspace == "previous_per_monitor")
assert(press("SUPER+SHIFT+Tab").args.workspace == "m-1")
assert(press("SUPER+Tab").args.workspace == "m+1")
current = panel
for key, spec in pairs({h={"left",-25,0}, j={"down",0,25}, k={"up",0,-25}, l={"right",25,0}}) do
  assert(press("SUPER+" .. key).args.direction == spec[1])
  assert(press("SUPER+SHIFT+" .. key).args.direction == spec[1])
  local resize, repeating = press("SUPER+CTRL+" .. key)
  assert(resize.name == "window.resize" and repeating and resize.args.relative)
  assert(resize.args.x == spec[2] and resize.args.y == spec[3])
end
local lock, repeating = press("SUPER+CTRL+SHIFT+L")
assert(lock.args == "noctalia msg session lock" and not repeating)
assert(press("SUPER+Return").args == "ghostty")
assert(press("SUPER+Space").args == "noctalia msg panel-toggle launcher")
assert(press("SUPER+X").args == "noctalia msg panel-toggle clipboard")
assert(press("SUPER+grave").args == "dropdown")
hooks["workspace.special_active"]({ addressable_name = "special:dropdown", is_empty = true })
assert(last:match("^ghostty "))
press("SUPER+ALT+L")
assert(spaces[1].tiled_layout == "master")
press("SUPER+SHIFT+ALT+L")
assert(spaces[1].tiled_layout == "dwindle")
assert(press("SUPER+CTRL+SHIFT+right").args.monitor == "DP-1")
local moved = spaces[1]
moved.is_empty = false
press("SUPER+ALT+SHIFT+right")
assert(current == external and moved == spaces[11])
disconnect(external, panel)
assert(moved.name == "+1" and moved.persistent == false)
local dock = connect("DP-4", "desk")
assert(moved.monitor == dock and moved.name == "1")
disconnect(dock, panel)
local anonymous = connect("DP-2", "")
local remembered = anonymous.active_workspace.id
assert(remembered == 31, "legacy connector assignment lost")
disconnect(anonymous, panel)
assert(connect("DP-3", "").active_workspace.id == remembered, "connector changed assignment")
disconnect(screens["DP-3"], panel)
local a, b = connect("DP-5", "0000"), connect("DP-6", "0000")
assert(a.active_workspace.id ~= b.active_workspace.id, "duplicate serial shared a block")
disconnect(a, panel)
disconnect(b, panel)

press("switch:on:Lid Switch")
assert(not panel_disabled, "lid disabled the only screen")
press("switch:off:Lid Switch")
current = panel
press("SUPER+3")
spaces[3].is_empty = false
local desk = connect("DP-1", "desk")
assert(panel.active_workspace.id == 3 and desk.active_workspace.id == 11)
press("switch:on:Lid Switch")
assert(panel_disabled)
disconnect(panel, desk)
current = desk
assert(desk.active_workspace.id == 3 and moved.name == "+1")
press("SUPER+4")
assert(desk.active_workspace.id == 4)
press("switch:off:Lid Switch")
assert(not panel_disabled)
panel = connect("eDP-1", "panel")
assert(spaces[3].monitor == panel and moved.monitor == desk and moved.name == "1")
assert(panel.active_workspace.id == 4 and desk.active_workspace.id == 11)
press("switch:on:Lid Switch")
disconnect(panel, desk)
disconnect(desk, nil)
assert(not panel_disabled, "unplug left laptop panel disabled")
press("switch:off:Lid Switch")
panel_name = "eDP-2"
panel = connect(panel_name, "panel")
connect("HDMI-A-1", "projector")
press("switch:on:Lid Switch")
assert(panel_disabled and panel.active_workspace.id == 1)
print(count .. " unique shortcuts, split displays, lid handoff and redock passed")
