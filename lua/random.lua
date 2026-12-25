-- love.js runs PUC Lua 5.1, whose math.randomseed truncates the seed to an
-- integer. Balatro is written for LuaJIT and passes fractions below 1, which
-- would all become seed 0 and make every "random" pick the same.
if not jit then
  local _randomseed = math.randomseed
  function math.randomseed(seed)
    if seed > -1 and seed < 1 then
      seed = seed * 2147483647
    end
    return _randomseed(seed)
  end
end
