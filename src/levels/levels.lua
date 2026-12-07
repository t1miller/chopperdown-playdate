-- The levels the game rotates through (Director.level picks one per wave).
-- Each level file adds an entry to Levels:
--   name, title          id and the name shown on the banner
--   tileset, tiles()     imagetable path and a 56 x 12 tile list (0 = empty)
--   passable             tile ids that aren't walls
--   destructible         tile ids big blasts flatten (set)
--   pits, bridge         x ranges with no ground / a high platform for crates
--   background           which parallax background to draw
--   physics              optional: {friction, iceTiles, swim, gravity} for the player
--   general              optional: what the general drives (a key of Jeep.MODELS; default "jeep")
--   boats                optional: patrol boats on the surface instead of helicopters
--   landers              optional: lunar landers instead of helicopters (no air)
--   songs                optional: the band's songs on this map, taking turns (keys of Music.SONGS)
--   band                 optional: the band that gathers in this map's cave (a key of Bands.LIST)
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

local gfx <const> = playdate.graphics

Levels.COLUMNS = 56
Levels.ROWS = 12

-- An imagetable of 20x20 tiles drawn in code: `drawers[i](w, h)` draws tile
-- i into the current context. Built once and cached.
function Levels.drawTiles(drawers)
    local table_ = gfx.imagetable.new(#drawers)
    for i, draw in ipairs(drawers) do
        local img = gfx.image.new(TILE_SIZE, TILE_SIZE, gfx.kColorClear)
        gfx.pushContext(img)
            gfx.setColor(gfx.kColorBlack)
            draw(TILE_SIZE, TILE_SIZE)
        gfx.popContext()
        table_:setImage(i, img)
    end
    return table_
end

-- Builds a 56 x 12 tile list from ground heights and features:
--   heights[col]      the row the ground's surface is on (1-12), or nil for a gap
--   top(col), fill(col, depth)   tile ids for the surface and what's under it
--   place             {col, row, id} extra tiles (scenery, platforms)
function Levels.layout(heights, top, fill, place)
    local t = {}
    for i = 1, Levels.COLUMNS * Levels.ROWS do t[i] = 0 end
    for col = 1, Levels.COLUMNS do
        local h = heights[col]
        if h then
            for row = h, Levels.ROWS do
                t[(row - 1) * Levels.COLUMNS + col] = row == h and top(col) or fill(col, row - h)
            end
        end
    end
    for _, p in ipairs(place or {}) do
        t[(p[2] - 1) * Levels.COLUMNS + p[1]] = p[3]
    end
    return t
end

-- heights from a run list: {{fromCol, toCol, row}, ...} (row nil = gap)
function Levels.heights(runs)
    local h = {}
    for _, r in ipairs(runs) do
        for col = r[1], r[2] do h[col] = r[3] end
    end
    return h
end
