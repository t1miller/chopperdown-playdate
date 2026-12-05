-- The levels the game rotates through (Director.level picks one per wave).
-- Each level file adds an entry to Levels:
--   name, title          id and the name shown on the banner
--   tileset, tiles()     imagetable path and a 56 x 12 tile list (0 = empty)
--   passable             tile ids that aren't walls
--   destructible         tile ids big blasts flatten (set)
--   pits, bridge         x ranges with no ground / a high platform for crates
--   background           which parallax background to draw
--   physics              optional: {friction, iceTiles, swim, gravity} for the player
--   setup(map)           adds the level's critters and hazards
--   skies                optional list of weathers (default clear, rain, night)

Levels = {}
Level = {current = nil}   -- the level being played

-- tile ids -> set
function Levels.set(list)
    local s = {}
    for _, id in ipairs(list) do s[id] = true end
    return s
end
