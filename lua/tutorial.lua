-- Adds a button that ends the whole tutorial. Balatro's own "Skip" only skips
-- the part being shown.

local function add_buttons()
  local original = tutorial_info

  G.FUNCS.skip_whole_tutorial = function(e)
    G.FUNCS.skip_tutorial_section(e)
    G.SETTINGS.tutorial_complete = true
    G.SETTINGS.tutorial_progress = nil
    G:save_settings()
  end

  -- the same overlay the game builds, with two buttons; it then reuses this one
  function tutorial_info(args)
    if not G.OVERLAY_TUTORIAL then
      local colour = {0.32, 0.36, 0.41, 0}
      ease_value(colour, 4, 0.6, nil, 'REAL', true, 0.4)
      local function button(label, func, width)
        return UIBox_button{label = {label}, button = func, minw = width, maxw = width, scale = 0.45, colour = G.C.JOKER_GREY, col = true}
      end
      G.OVERLAY_TUTORIAL = UIBox{
        definition = {n = G.UIT.ROOT, config = {align = "cm", padding = 32.05, r = 0.1, colour = colour, emboss = 0.05}, nodes = {
          {n = G.UIT.R, config = {align = "tr", minh = G.ROOM.T.h, minw = G.ROOM.T.w, padding = 0.1}, nodes = {
            button('Skip tutorial >>', 'skip_whole_tutorial', 2.8),
            button(localize('b_skip') .. ' >', 'skip_tutorial_section', 1.3),
          }}
        }},
        config = {align = "cm", offset = {x = 0, y = 3.2}, major = G.ROOM_ATTACH, bond = 'Weak'}
      }
    end
    return original(args)
  end
end

-- the game defines what is wrapped here only after this file has run
local added = false
local _step = love.timer.step
function love.timer.step(...)
  if not added and tutorial_info and G and G.FUNCS and G.FUNCS.skip_tutorial_section then
    added = true
    add_buttons()
  end
  return _step(...)
end
