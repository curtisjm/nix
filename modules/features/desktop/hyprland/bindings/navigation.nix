{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.extraLuaFiles."bindings.navigation" =
    ''
      local window = hl.dsp.window
      local function bind(keys, description, action, options)
        options = options or {}
        options.description = description
        hl.bind(keys, action, options)
      end

      local function direction(key, side, dx, dy, resize)
        bind("SUPER + " .. key, "Focus " .. side, hl.dsp.focus({ direction = side }))
        bind("SUPER + SHIFT + " .. key, "Move " .. side, window.move({ direction = side }))
        bind("SUPER + CTRL + " .. key, resize,
             window.resize({ x = dx, y = dy, relative = true }), { repeating = true })
        bind("SUPER + " .. side, "Focus " .. side, hl.dsp.focus({ direction = side }))
        bind("SUPER + SHIFT + " .. side, "Swap " .. side, window.swap({ direction = side }))
      end
      direction("H", "left", -25, 0, "Shrink width")
      direction("J", "down", 0, 25, "Increase height")
      direction("K", "up", 0, -25, "Shrink height")
      direction("L", "right", 25, 0, "Increase width")

      local layouts = { "dwindle", "master", "scrolling" }
      local function cycle(delta)
        return function()
          local ws = hl.get_active_workspace()
          if not ws or not ws.id then return end
          for i, layout in ipairs(layouts) do
            if layout == ws.tiled_layout then
              hl.workspace_rule({
                workspace = tostring(ws.id),
                layout = layouts[(i - 1 + delta) % #layouts + 1],
              })
              return
            end
          end
        end
      end
      bind("SUPER + ALT + J", "Toggle split direction", hl.dsp.layout("togglesplit"))
      bind("SUPER + ALT + L", "Next workspace layout", cycle(1))
      bind("SUPER + ALT + SHIFT + L", "Previous workspace layout", cycle(-1))
      bind("SUPER + Q", "Close window", window.close())
      bind("SUPER + W", "Close window", window.close())
      bind("SUPER + T", "Toggle floating", window.float({ action = "toggle" }))
      bind("SUPER + F", "Toggle full screen", window.fullscreen({ mode = "fullscreen" }))
      bind("SUPER + ALT + F", "Toggle maximized", window.fullscreen({ mode = "maximized" }))
      bind("SUPER + mouse:272", "Drag window", window.drag(), { mouse = true })
      bind("SUPER + mouse:273", "Resize window", window.resize(), { mouse = true })
      bind("SUPER + G", "Toggle window group", hl.dsp.group.toggle())
      bind("SUPER + ALT + Tab", "Next grouped window", hl.dsp.group.next())
      bind("SUPER + CTRL + Left", "Previous grouped window", hl.dsp.group.prev())
      bind("SUPER + CTRL + Right", "Next grouped window", hl.dsp.group.next())
      bind("ALT + Tab", "Next window", hl.dsp.exec_cmd("noctalia msg window-switcher hold"))
      bind("ALT + SHIFT + Tab", "Previous window", hl.dsp.exec_cmd("noctalia msg window-switcher hold reverse"))
      bind("CTRL + ALT + Tab", "Next monitor", hl.dsp.focus({ monitor = "+1" }))
      bind("CTRL + ALT + SHIFT + Tab", "Previous monitor", hl.dsp.focus({ monitor = "-1" }))
    '';
}
