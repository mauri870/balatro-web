-- There is nothing to quit to in a browser, and quitting only freezes the page,
-- so leave the button out of the main menu, as the game does on consoles.
local _step = love.timer.step
function love.timer.step(...)
  if G then G.F_QUIT_BUTTON = false end
  return _step(...)
end
