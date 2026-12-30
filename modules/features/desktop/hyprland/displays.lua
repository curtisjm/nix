local function lid_closed()
  for _, name in ipairs({ "LID", "LID0", "LID1" }) do
    local lid = io.open("/proc/acpi/button/lid/" .. name .. "/state")
    if lid then
      local status = lid:read("*a")
      lid:close()
      return status:find("closed") ~= nil
    end
  end
  return false
end

return function(attached, attach, release_workspace_block, external_first)
  local panel_slot, desk_slot, panel_name
  local closed, disabled = lid_closed(), false
  for _, m in ipairs(hl.get_monitors({ all = true })) do
    if m.name:match("^eDP") then panel_name = m.name end
  end

  local function reconcile(removed)
    local panel, external = nil, {}
    for _, m in ipairs(hl.get_monitors()) do
      if m.name ~= removed and m.name ~= "FALLBACK" and not m.is_mirror then
        if m.name:match("^eDP") then
          panel, panel_name = m, m.name
        else
          table.insert(external, m)
        end
      end
    end

    local hide = closed and (disabled or #external > 0)
    if panel_name and hide ~= disabled then
      disabled = hide
      if hide and panel and panel.active_workspace then panel_slot = panel.active_workspace.id end
      -- Hyprland 0.57.2 hlMonitor copies the existing output rule before applying fields (LuaBindingsConfigRules.cpp).
      hl.monitor({ output = panel_name, disabled = hide })
    end

    local desk = #external == 1 and external[1]
    if desk and not panel and not hide and attached[desk.name] == 1 then return end
    if desk and not panel and hide then
      if attached[desk.name] ~= 1 then
        desk_slot = desk.active_workspace and desk.active_workspace.id
        release_workspace_block(desk)
        attach(desk, 1, panel_slot)
        panel_slot = nil
      end
      return
    end

    for _, m in ipairs(external) do
      if attached[m.name] == 1 then
        panel_slot = m.active_workspace and m.active_workspace.id
        release_workspace_block(m)
      end
      if not attached[m.name] then
        attach(m, external_first(m), desk_slot)
        desk_slot = nil
      end
    end
    if panel and not attached[panel.name] then
      attach(panel, 1, panel_slot)
      panel_slot = nil
    end
  end

  local function lid_binding(event, value)
    hl.bind("switch:" .. event .. ":Lid Switch", function()
      closed = value
      reconcile()
    end, { locked = true, ignore_mods = true, description = value and "Close laptop lid" or "Open laptop lid" })
  end
  lid_binding("on", true)
  lid_binding("off", false)
  hl.on("monitor.added", function() reconcile() end)
  hl.on("monitor.removed", function(m)
    release_workspace_block(m)
    reconcile(m.name)
  end)
  return reconcile
end
