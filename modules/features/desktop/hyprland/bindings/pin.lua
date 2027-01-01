local window = hl.dsp.window
local saved = {}

hl.on("window.close", function(w) saved[w.address] = nil end)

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
end, { description = "Toggle picture-in-picture pin" })
