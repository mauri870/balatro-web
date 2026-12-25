-- Persists Balatro's settings and saves in the browser.

local filesystem_changed = false

for _, name in ipairs({'write', 'append', 'remove', 'createDirectory'}) do
  local original = love.filesystem[name]
  love.filesystem[name] = function(...)
    filesystem_changed = true
    return original(...)
  end
end

-- Balatro holds a change back until 30 seconds after its last write, and love.js
-- mounts the save directory on IndexedDB but only writes it back when the page
-- exits. A reload would lose the change in both cases, so do each within a second.
local FLUSH_SECONDS = 1
local last_save, last_flush = 0, 0
local _step = love.timer.step
function love.timer.step(...)
  local now = love.timer.getTime()
  local queued = G and G.FILE_HANDLER
  if queued and (queued.settings or queued.progress or queued.metrics or queued.run)
      and now - last_save >= FLUSH_SECONDS then
    queued.force, last_save = true, now
  end
  if filesystem_changed and now - last_flush >= FLUSH_SECONDS then
    filesystem_changed, last_flush = false, now
    love.js.eval('window.Module.FS.syncfs(false, function(err) { if (err) console.warn(err); });')
  end
  return _step(...)
end
