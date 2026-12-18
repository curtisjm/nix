{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.extraLuaFiles."bindings.workspaces" =
    ''
      local displays = require("workspaces")
      local function bind(chord, description, action)
        hl.bind("SUPER + " .. chord, action, { description = description })
      end

      for slot = 1, displays.slots do
        local key = tostring(slot % 10)
        bind(key, "Focus workspace " .. slot, function()
          local id = displays.local_id(slot)
          if id then hl.dispatch(hl.dsp.focus({ workspace = id })) end
        end)
        local function move(follow)
          return function()
            local id = displays.local_id(slot)
            if id then hl.dispatch(hl.dsp.window.move({ workspace = id, follow = follow })) end
          end
        end
        bind("SHIFT + " .. key, "Move and follow to workspace " .. slot, move(true))
        bind("SHIFT + ALT + " .. key, "Send to workspace " .. slot, move(false))
      end
      bind("Tab", "Next workspace", hl.dsp.focus({ workspace = "m+1" }))
      bind("SHIFT + Tab", "Previous workspace", hl.dsp.focus({ workspace = "m-1" }))
      bind("CTRL + Tab", "Last workspace on this monitor", hl.dsp.focus({ workspace = "previous_per_monitor" }))
      bind("mouse_down", "Next workspace", hl.dsp.focus({ workspace = "m+1" }))
      bind("mouse_up", "Previous workspace", hl.dsp.focus({ workspace = "m-1" }))

      for _, side in ipairs({ "left", "right", "up", "down" }) do
        bind("SHIFT + CTRL + " .. side, "Move window to monitor " .. side, function()
          local target = hl.get_monitor(side:sub(1, 1))
          if target then hl.dispatch(hl.dsp.window.move({ monitor = target.name })) end
        end)
        bind("SHIFT + ALT + " .. side, "Move workspace to monitor " .. side, function()
          displays.move_workspace(side:sub(1, 1))
        end)
      end

      bind("S", "Toggle scratchpad", hl.dsp.workspace.toggle_special("scratchpad"))
      bind("ALT + S", "Send to scratchpad",
           hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))
      bind("grave", "Toggle dropdown terminal", hl.dsp.workspace.toggle_special("dropdown"))
      hl.on("workspace.special_active", function(ws)
        if ws and ws.addressable_name == "special:dropdown" and ws.is_empty then
          hl.exec_cmd("ghostty --gtk-single-instance=false --class=com.mitchellh.ghostty.Dropdown")
        end
      end)
    '';
}
