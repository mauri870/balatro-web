-- Persists Balatro's settings and saves in the browser.

local filesystem_changed = false

for _, name in ipairs({'write', 'append', 'remove', 'createDirectory'}) do
  local original = love.filesystem[name]
  love.filesystem[name] = function(...)
    filesystem_changed = true
    return original(...)
  end
end

-- love.js mounts the save directory on IndexedDB, but only writes it back when
-- the page exits, which browsers do not guarantee to wait for.
local FLUSH_SECONDS = 1
local last_flush = 0
local _step = love.timer.step
function love.timer.step(...)
  local now = love.timer.getTime()
  if filesystem_changed and now - last_flush >= FLUSH_SECONDS then
    filesystem_changed, last_flush = false, now
    love.js.eval('window.Module.FS.syncfs(false, function(err) { if (err) console.warn(err); });')
  end
  return _step(...)
end
