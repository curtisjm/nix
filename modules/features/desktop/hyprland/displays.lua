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

return function(attached, attach, detach, external_first)
  local closed, disabled = lid_closed(), false
  local panel_slot, desk_slot

  local function reconcile(removed)
    local panel, external = nil, {}
    for _, m in ipairs(hl.get_monitors()) do
      if m.name ~= removed and m.name ~= "FALLBACK" and not m.is_mirror then
        if m.name == "eDP-1" then panel = m else table.insert(external, m) end
      end
    end

    local hide = closed and #external > 0
    if hide ~= disabled then
      disabled = hide
      if hide and panel and panel.active_workspace then panel_slot = panel.active_workspace.id end
      hl.monitor({ output = "eDP-1", disabled = hide })
    end

    local desk = #external == 1 and external[1]
    if desk and not panel and not hide and attached[desk.name] == 1 then return end
    if desk and not panel and hide then
      if attached[desk.name] ~= 1 then
        desk_slot = desk.active_workspace and desk.active_workspace.id
        detach(desk)
        attach(desk, 1, panel_slot)
        panel_slot = nil
      end
      return
    end

    for _, m in ipairs(external) do
      if attached[m.name] == 1 then
        panel_slot = m.active_workspace and m.active_workspace.id
        detach(m)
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
    end, { locked = true, description = value and "Close laptop lid" or "Open laptop lid" })
  end
  lid_binding("on", true)
  lid_binding("off", false)
  hl.on("monitor.added", function() reconcile() end)
  hl.on("monitor.removed", function(m)
    detach(m)
    reconcile(m.name)
  end)
  return reconcile
end
