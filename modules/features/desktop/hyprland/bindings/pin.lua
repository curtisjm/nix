local window = hl.dsp.window
local saved = {}

hl.on("window.close", function(w) saved[w.address] = nil end)

local function focus_workspace(ws)
  local active = hl.get_active_window()
  if not active or not active.pinned or active.workspace ~= ws then return end

  local previous, best = nil, math.huge
  for _, candidate in ipairs(ws:get_windows()) do
    if not candidate.pinned and candidate.mapped and not candidate.hidden and candidate.accepts_input then
      local rank = candidate.focus_history_id
      if not previous or (rank >= 0 and rank < best) then
        previous, best = candidate, rank >= 0 and rank or math.huge
      end
    end
  end
  if previous then hl.dispatch(hl.dsp.focus({ window = previous })) end
end

hl.on("workspace.active", focus_workspace)

hl.bind("SUPER + P", function()
  local w = hl.get_active_window()
  if not w or not w.monitor or w.fullscreen ~= 0 then return end
  local m = w.monitor
  local origin = m.position

  if w.pinned then
    hl.dispatch(window.pin({ window = w }))
    local old = saved[w.address]
    saved[w.address] = nil
    if old and old.size then
      hl.dispatch(window.resize({ window = w, x = old.size.x, y = old.size.y }))
      hl.dispatch(window.move({ window = w, x = origin.x + old.x, y = origin.y + old.y }))
    elseif old then
      hl.dispatch(window.float({ window = w }))
    end
    return
  end

  if w.floating then
    saved[w.address] = { size = w.size, x = w.at.x - origin.x, y = w.at.y - origin.y }
  else
    saved[w.address] = {}
    hl.dispatch(window.float({ window = w }))
  end

  local width = math.floor(m.size.width / m.scale)
  local height = math.floor(m.size.height / m.scale)
  local units = math.floor(math.min(width * 0.3 / 16, height * 0.35 / 9, 40))
  hl.dispatch(window.resize({ window = w, x = 16 * units, y = 9 * units }))
  hl.dispatch(window.move({
    window = w,
    x = origin.x + width - m.reserved.right - w.size.x - 16,
    y = origin.y + height - m.reserved.bottom - w.size.y - 16,
  }))
  hl.dispatch(window.pin({ window = w }))
  focus_workspace(w.workspace)
end, { description = "Toggle picture-in-picture pin" })
