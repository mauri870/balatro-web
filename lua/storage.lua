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

-- Balatro saves from a thread, which never starts in this build. Run the same
-- save manager as a coroutine that resumes on every request instead.
local _getChannel = love.thread.getChannel
local worker

local inbox = {
  demand = function() return coroutine.yield() end,
  push = function() end,
}

local function start_worker()
  local chunk = assert(love.filesystem.load('engine/save_manager.lua'))
  local resume = coroutine.wrap(chunk)
  local getChannel = love.thread.getChannel
  love.thread.getChannel = function() return inbox end
  -- runs until the first demand()
  resume()
  love.thread.getChannel = getChannel
  return resume
end

local outbox = {
  push = function(_, request)
    worker = worker or start_worker()
    worker(request)
  end,
}

function love.thread.getChannel(name)
  if name == 'save_request' then
    return outbox
  end
  return _getChannel(name)
end
