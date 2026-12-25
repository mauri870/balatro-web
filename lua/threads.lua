-- Balatro saves and plays sound from threads, which never start in this build.
-- Run the same scripts as coroutines that resume on every request instead.

local scripts = {
  save_request = 'engine/save_manager.lua',
  sound_request = 'engine/sound_manager.lua',
}

local _getChannel = love.thread.getChannel

-- Stands in for the channel a script listens on.
local function worker(name)
  local resume

  local inbox = {
    demand = function() return coroutine.yield() end,
    push = function() end,
  }

  local function getChannel(channel)
    if channel == name then
      return inbox
    end
    return _getChannel(channel)
  end

  -- A thread has its own globals. sound_manager.lua redefines functions such as
  -- PLAY_SOUND that the game also has, so keep each script's globals apart.
  local thread = setmetatable({getChannel = getChannel}, {__index = love.thread})
  local env = setmetatable({
    love = setmetatable({thread = thread}, {__index = love}),
  }, {__index = _G})

  local function start()
    local chunk = assert(love.filesystem.load(scripts[name]))
    resume = coroutine.wrap(setfenv(chunk, env))
    -- runs until the first demand()
    resume()
  end

  return {
    push = function(_, request)
      if not resume then
        start()
      end
      resume(request)
    end,
  }
end

local workers = {}
for name in pairs(scripts) do
  workers[name] = worker(name)
end

function love.thread.getChannel(name)
  return workers[name] or _getChannel(name)
end
