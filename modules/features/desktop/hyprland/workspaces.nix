{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.extraLuaFiles.workspaces = {
    autoLoad = false;
    content = ''
      local slots = 10
      local workspace = hl.dsp.workspace
      local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
      local file = state .. "/hypr-monitors"
      local blocks, attached, rules = {}, {}, {}

      local saved = io.open(file)
      if saved then
        for identity in saved:lines() do table.insert(blocks, identity) end
        saved:close()
      end

      local function workspace_block_offset(monitor)
        if monitor.name:match("^eDP") then return 0 end
        local identity = monitor.description
        if monitor.serial == "" then identity = identity .. " " .. monitor.name end
        identity = identity:gsub("[\r\n]", " ")
        for i, name in ipairs(blocks) do
          if name == identity then return slots * i end
        end
        table.insert(blocks, identity)
        local out = assert(io.open(file, "a"))
        out:write(identity, "\n")
        out:close()
        return slots * #blocks
      end

      local function label(id)
        return tostring((id - 1) % slots + 1)
      end

      local function rename(id)
        local ws = hl.get_workspace(id)
        if ws and ws.name ~= label(id) then
          hl.dispatch(workspace.rename({ workspace = id, name = label(id) }))
        end
      end

      local function attach(monitor)
        if monitor.is_mirror or attached[monitor.name] then return end
        local first = workspace_block_offset(monitor) + 1
        attached[monitor.name] = first
        for id = first, first + slots - 1 do
          rules[id] = hl.workspace_rule({
            workspace = tostring(id), monitor = monitor.name,
            default_name = label(id), persistent = true, default = id == first,
          })
          rename(id)
        end
        local ws = monitor.active_workspace
        if not ws or not ws.id or ws.id < first or ws.id >= first + slots then
          monitor:set_workspace(first)
        end
      end

      local function detach(monitor)
        local first = attached[monitor.name]
        if not first then return end
        attached[monitor.name] = nil
        -- Hyprland carries occupied workspaces to a surviving output. Keep them
        -- reachable via m+1/m-1 but release all empty placeholders until redock.
        for id = first, first + slots - 1 do
          rules[id]:set_enabled(false)
          local guest = hl.get_workspace(id)
          if guest and not guest.is_empty then
            hl.dispatch(workspace.rename({ workspace = id, name = "+" .. label(id) }))
          end
        end
      end

      hl.on("monitor.added", attach)
      hl.on("monitor.removed", detach)
      hl.on("config.reloaded", function()
        for _, ws in ipairs(hl.get_workspaces()) do
          if ws.id and ws.tiled_layout ~= "dwindle" then
            hl.workspace_rule({ workspace = tostring(ws.id), layout = ws.tiled_layout })
          end
        end
        for _, monitor in ipairs(hl.get_monitors()) do attach(monitor) end
      end)

      local function local_id(slot)
        local monitor = hl.get_active_monitor()
        local first = monitor and attached[monitor.name]
        if first then return first + slot - 1 end
      end

      local function empty_slot_or_active(target, first, id)
        for i = 0, slots - 1 do
          local candidate = hl.get_workspace(first + (id - 1 + i) % slots)
          if candidate and candidate.is_empty then return candidate end
        end
        return target.active_workspace
      end

      local function move_workspace(side)
        local target = hl.get_monitor(side)
        local ws = hl.get_active_workspace()
        if not target or not ws or not ws.id or ws.monitor.name == target.name then return end
        local first = attached[target.name]
        if not first then return end
        local destination = empty_slot_or_active(target, first, ws.id)
        if not destination or not destination.id then return end
        local origin, from, to = ws.monitor.name, ws.id, destination.id
        local spare = (#blocks + 1) * slots + 1
        while hl.get_workspace(spare) do spare = spare + 1 end
        hl.dispatch(workspace.change_id({ workspace = to, id = spare }))
        hl.dispatch(workspace.change_id({ workspace = from, id = to }))
        hl.dispatch(workspace.change_id({ workspace = spare, id = from }))
        rename(from)
        rename(to)
        hl.dispatch(workspace.move({ workspace = to, monitor = target.name }))
        hl.dispatch(workspace.move({ workspace = from, monitor = origin }))
        hl.dispatch(hl.dsp.focus({ workspace = to }))
      end

      return { slots = slots, local_id = local_id, move_workspace = move_workspace }
    '';
  };
}
