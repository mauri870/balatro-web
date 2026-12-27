-- Debugging aid for freezes, loaded when the page URL has ?debug=1.
if love.timer then
  local STALL_SECONDS = 5
  local HEARTBEAT_SECONDS = 5
  local getTime = love.timer.getTime
  local frame_start, frames, last_beat, last_state = getTime(), 0, getTime(), ''

  local function log(msg)
    print('[watchdog] '..msg)
    io.stdout:flush()
  end

  local reported = 0
  debug.sethook(function()
    local elapsed = getTime() - frame_start
    if elapsed > STALL_SECONDS * (reported + 1) then
      reported = reported + 1
      log(string.format('frame stuck for %.0fs\n%s', elapsed, debug.traceback()))
    end
  end, '', 100000)

  local function keys(t)
    local out = {}
    for k in pairs(t or {}) do out[#out + 1] = tostring(k) end
    table.sort(out)
    return table.concat(out, ',')
  end

  local function describe()
    if not (G and G.STATES) then return 'no game' end
    local name = tostring(G.STATE)
    for k, v in pairs(G.STATES) do
      if v == G.STATE then name = k end
    end
    local tutorial = G.SETTINGS and G.SETTINGS.tutorial_progress
    return string.format('state=%s round=%s paused=%s locks=%s tutorial_complete=%s section=%s done=[%s]',
      name,
      tostring(G.GAME and G.GAME.round),
      tostring(G.SETTINGS and G.SETTINGS.paused),
      keys(G.CONTROLLER and (function()
        local held = {}
        for k, v in pairs(G.CONTROLLER.locks) do
          if v then held[k] = true end
        end
        return held
      end)()),
      tostring(G.SETTINGS and G.SETTINGS.tutorial_complete),
      tostring(tutorial and tutorial.section),
      keys(tutorial and tutorial.completed_parts))
  end

  local _step = love.timer.step
  function love.timer.step(...)
    frame_start, reported = getTime(), 0
    frames = frames + 1
    local state = describe()
    if state ~= last_state then
      last_state = state
      log(state)
    end
    if frame_start - last_beat >= HEARTBEAT_SECONDS then
      local queued = 0
      for _, queue in pairs(G and G.E_MANAGER and G.E_MANAGER.queues or {}) do
        queued = queued + #queue
      end
      log(string.format('alive frames=%d events=%d', frames, queued))
      frames, last_beat = 0, frame_start
    end
    return _step(...)
  end

  for _, name in ipairs({'errorhandler', 'threaderror'}) do
    local original = love[name]
    love[name] = function(a, b)
      log(name..': '..tostring(a)..' '..tostring(b or '')..'\n'..debug.traceback())
      if original then return original(a, b) end
    end
  end
end
