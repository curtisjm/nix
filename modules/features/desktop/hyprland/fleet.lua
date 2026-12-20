local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
local path = state .. "/fleet/current/hyprland.lua"
local file, err, errno = io.open(path)
-- Home Manager can replace the catalog before fleet-theme restores the selection.
if errno == 2 then
  path = "@defaultTheme@"
  file, err = io.open(path)
end
local source = assert(file, err):read("*a")
file:close()
local theme = assert(load(source, "@" .. path, "t"))()

hl.config({
  general = {
    gaps_in = theme.gaps,
    border_size = theme.borderSize,
    col = { active_border = "rgb(" .. theme.accent .. ")", inactive_border = "rgb(" .. theme.border .. ")" },
  },
  decoration = {
    rounding = theme.rounding,
    active_opacity = theme.active.opacity,
    inactive_opacity = theme.inactive.opacity,
    fullscreen_opacity = theme.fullscreen.opacity,
    blur = theme.blur,
  },
  animations = { enabled = theme.animations },
})

hl.animation({ leaf = "workspaces", enabled = false })

local function shell_layer(name, namespace, blur)
  hl.layer_rule({
    name = name, match = { namespace = "^noctalia-" .. namespace .. "$" },
    ignore_alpha = 0.5, blur = blur, blur_popups = blur,
  })
end
shell_layer("bar", "bar-.+", theme.bar.blur)
shell_layer("dock", "dock", theme.dock.blur)
shell_layer("panels", "(panel|attached-panel|window-switcher)", theme.blurPanels)
shell_layer("notifications", "notification", theme.blurNotifications)
hl.window_rule({
  name = "ghostty-opacity", match = { class = "^com[.]mitchellh[.]ghostty([.]Dropdown)?$" },
  opacity = "1 override 1 override 1 override",
})
