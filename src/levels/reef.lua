-- The coral reef: underwater, with patrol boats on the surface instead of
-- helicopters, and the general in a sub.
-- Sand and reef rock, coral, kelp and anemones, a sunken ship to stand on,
-- floaty swimming, bubbles, and sharks cruising past.

import 'levels/levels'

local gfx <const> = playdate.graphics
local floor <const>, sin <const>, pi <const> = math.floor, math.sin, math.pi

Levels.REEF_SURFACE_Y = 78   -- the water's surface (world y)

-- tile ids
local SAND_TOP <const>, SAND <const>, ROCK_TOP <const>, ROCK <const> = 1, 2, 3, 4
local BOW <const>, HULL <const>, PORTHOLE <const>, STERN <const>, DECK <const> = 5, 6, 7, 8, 9
local RAIL <const>, MAST <const>, MAST_TOP <const> = 10, 11, 12
local CORAL <const>, BRAIN <const>, KELP <const>, KELP_TOP <const>, ANEMONE <const>, CHEST <const> = 13, 14, 15, 16, 17, 18

local function sandLine(x) return 4 + floor(sin(x * pi / 10) + 0.5) end
local function rockLine(x) return 2 + floor(sin(x * pi / 5) * 1.5 + 0.5) end

local function sand(y0)
    ditherBlack(0.2)
    gfx.fillRect(0, y0, 20, 20 - y0)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPixel(4, y0 + 6)                  -- grains and little shells
    gfx.drawPixel(13, y0 + 3)
    gfx.drawPixel(16, y0 + 10)
end

local function rock(y0)
    ditherBlack(0.7)
    gfx.fillRect(0, y0, 20, 20 - y0)
    gfx.setColor(gfx.kColorWhite)            -- pitted, porous reef rock
    gfx.fillCircleAtPoint(5, y0 + 6, 2)
    gfx.fillCircleAtPoint(14, y0 + 12, 2)
    gfx.drawPixel(10, y0 + 3)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawCircleAtPoint(5, y0 + 6, 2)
    gfx.drawCircleAtPoint(14, y0 + 12, 2)
end

local function planks()
    ditherBlack(0.5)
    gfx.fillRect(0, 0, 20, 20)
    gfx.setColor(gfx.kColorBlack)
    for y = 0, 19, 5 do gfx.drawLine(0, y, 19, y) end
    gfx.drawPixel(3, 2)                       -- rivets
    gfx.drawPixel(16, 7)
    gfx.drawPixel(8, 12)
end

local DRAW = {}

DRAW[SAND_TOP] = function()
    for x = 0, 19 do
        local top = sandLine(x)
        ditherBlack(0.2)
        gfx.drawLine(x, top + 1, x, 19)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawPixel(x, top)
    end
    gfx.drawPixel(6, 11)
    gfx.drawPixel(15, 15)
end
DRAW[SAND] = function() sand(0) end

DRAW[ROCK_TOP] = function()
    rock(5)
    for x = 0, 19 do
        local top = rockLine(x)
        ditherBlack(0.7)
        gfx.drawLine(x, top, x, 5)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawPixel(x, top)
    end
end
DRAW[ROCK] = function() rock(0) end

DRAW[HULL] = planks
DRAW[PORTHOLE] = function()
    planks()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(10, 10, 5)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawCircleAtPoint(10, 10, 5)
    gfx.setLineWidth(1)
end
DRAW[DECK] = function()
    planks()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 20, 3)                 -- the deck's edge
end
-- the hull's slanted ends: planks below the diagonal
local function hullEnd(flip)
    planks()
    gfx.setColor(gfx.kColorClear)
    if flip then
        gfx.fillTriangle(20, 0, 20, 20, 0, 20)   -- clear the outside of the stern: "/" edge
        gfx.setColor(gfx.kColorBlack)
        gfx.drawLine(19, 0, 0, 19)
        gfx.drawLine(18, 0, 0, 18)
    else
        gfx.fillTriangle(0, 0, 0, 20, 20, 20)    -- the bow: "\" edge
        gfx.setColor(gfx.kColorBlack)
        gfx.drawLine(0, 0, 19, 19)
        gfx.drawLine(1, 0, 19, 18)
    end
end
DRAW[BOW] = function() hullEnd(false) end
DRAW[STERN] = function() hullEnd(true) end

DRAW[RAIL] = function()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 6, 20, 2)                 -- the rail
    gfx.fillRect(2, 6, 2, 14)                 -- posts
    gfx.fillRect(13, 8, 2, 12)
    gfx.drawLine(15, 6, 19, 9)                -- a broken end
end

DRAW[MAST] = function()
    ditherBlack(0.6)
    gfx.fillRect(8, 0, 5, 20)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(8, 0, 8, 19)
    gfx.drawLine(12, 0, 12, 19)
    gfx.drawLine(2, 4, 18, 4)                 -- a yard arm
end

DRAW[MAST_TOP] = function()
    ditherBlack(0.6)
    gfx.fillPolygon(8, 20, 12, 20, 12, 8, 10, 11, 9, 6, 8, 9)   -- snapped off
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPolygon(8, 20, 8, 9, 9, 6, 10, 11, 12, 8, 12, 20)
    -- a torn flag
    gfx.fillPolygon(12, 10, 19, 12, 16, 14, 19, 17, 12, 16)
end

DRAW[CORAL] = function()
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawLine(10, 20, 10, 9)
    gfx.drawLine(10, 14, 4, 7)
    gfx.drawLine(10, 12, 16, 5)
    gfx.drawLine(4, 7, 3, 3)
    gfx.drawLine(16, 5, 17, 2)
    gfx.drawLine(10, 9, 11, 4)
    gfx.setLineWidth(1)
    for _, p in ipairs({{3, 3}, {17, 2}, {11, 4}}) do
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(p[1], p[2], 2)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(p[1], p[2], 2)
    end
end

DRAW[BRAIN] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillEllipseInRect(1, 8, 18, 16)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawEllipseInRect(1, 8, 18, 16)
    -- the maze of ridges
    gfx.drawLine(4, 14, 8, 12)
    gfx.drawLine(8, 12, 11, 15)
    gfx.drawLine(11, 15, 15, 12)
    gfx.drawLine(5, 18, 9, 16)
    gfx.drawLine(9, 16, 14, 18)
end

-- two swaying kelp fronds: a thick stalk with blades sloping up and out
local function strands(tip)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    for _, s in ipairs({{6, 3}, {13, 0}}) do
        local px, py = s[1], 20
        local stop = tip and 3 + s[2] * 2 or 0
        for y = 18, stop, -2 do
            local x = s[1] + floor(sin((y + s[2] * 7) / 4) * 1.5 + 0.5)
            gfx.drawLine(px, py, x, y)
            px, py = x, y
        end
        gfx.setLineWidth(1)
        for y = 17, stop + 2, -5 do
            local x = s[1] + floor(sin((y + s[2] * 7) / 4) * 1.5 + 0.5)
            local side = (y // 5) % 2 == 0 and 1 or -1
            gfx.drawLine(x, y, x + side * 4, y - 3)     -- a blade
            gfx.drawLine(x, y + 1, x + side * 4, y - 2)
        end
        gfx.setLineWidth(2)
    end
    gfx.setLineWidth(1)
end
DRAW[KELP] = function() strands(false) end
DRAW[KELP_TOP] = function() strands(true) end

DRAW[ANEMONE] = function()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(7, 15, 7, 5)                 -- stalk
    for i = -4, 4 do
        local x = 10 + i * 2
        gfx.drawLine(10, 15, x, 8 + math.abs(i))
        gfx.setColor(gfx.kColorWhite)
        gfx.drawPixel(x, 8 + math.abs(i))
        gfx.setColor(gfx.kColorBlack)
    end
end

DRAW[CHEST] = function()
    ditherBlack(0.5)
    gfx.fillRect(3, 10, 14, 10)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(3, 6, 14, 5)                 -- the lid, ajar
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(3, 10, 14, 10)
    gfx.drawRect(3, 6, 14, 5)
    gfx.fillRect(9, 12, 2, 3)                 -- lock
    gfx.drawPixel(6, 9)                       -- glinting coins
    gfx.drawPixel(13, 8)
end

local function tileset()
    local drawers = {}
    for id = 1, #DRAW do drawers[id] = DRAW[id] end
    return Levels.drawTiles(drawers)
end

local HEIGHTS <const> = Levels.heights({
    {1, 1, 5}, {2, 2, 7}, {3, 12, 12}, {13, 14, 11}, {15, 15, 10}, {16, 40, 12},
    {41, 42, 11}, {43, 44, 9}, {45, 46, 11}, {47, 54, 12}, {55, 55, 7}, {56, 56, 5},
})
local ROCK_COLUMNS <const> = Levels.set({1, 2, 13, 14, 15, 41, 42, 43, 44, 45, 46, 55, 56})

local function tiles()
    local place = {}
    local function add(col, row, id) place[#place + 1] = {col, row, id} end
    -- the sunken ship: deck on row 9, hull tapering down to the sand
    add(19, 9, BOW); add(20, 10, BOW); add(21, 11, BOW)
    add(31, 9, STERN); add(30, 10, STERN); add(29, 11, STERN)
    for col = 20, 30 do add(col, 9, DECK) end
    for col = 21, 29 do add(col, 10, (col == 23 or col == 27) and PORTHOLE or HULL) end
    for col = 22, 28 do add(col, 11, HULL) end
    for _, col in ipairs({20, 21, 23, 24, 26, 29, 30}) do add(col, 8, RAIL) end
    add(28, 8, CHEST)
    add(25, 8, MAST); add(25, 7, MAST); add(25, 6, MAST); add(25, 5, MAST_TOP)
    -- reef life
    for _, c in ipairs({{5, CORAL}, {8, BRAIN}, {11, ANEMONE}, {17, CORAL}, {34, BRAIN}, {37, CORAL},
                        {39, ANEMONE}, {48, CORAL}, {51, BRAIN}, {14, CORAL}, {44, ANEMONE}}) do
        add(c[1], HEIGHTS[c[1]] - 1, c[2])
    end
    for _, col in ipairs({3, 10, 33, 49, 53}) do
        add(col, HEIGHTS[col] - 1, KELP)
        add(col, HEIGHTS[col] - 2, KELP)
        add(col, HEIGHTS[col] - 3, KELP_TOP)
    end
    return Levels.layout(HEIGHTS,
        function(col) return ROCK_COLUMNS[col] and ROCK_TOP or SAND_TOP end,
        function(col) return ROCK_COLUMNS[col] and ROCK or SAND end,
        place)
end

local SCENERY <const> = {RAIL, MAST, MAST_TOP, CORAL, BRAIN, KELP, KELP_TOP, ANEMONE, CHEST}

Levels.reef = {
    name = "reef",
    title = "CORAL REEF",
    tileset = tileset,
    tiles = tiles,
    passable = SCENERY,
    destructible = Levels.set(SCENERY),
    pits = {},
    bridge = {380, 620},                  -- the ship's deck
    background = "reef",
    songs = {"drunken sailor", "sailors hornpipe", "aquarium"},
    skies = {"clear", "night"},           -- no rain or snow underwater
    general = "nr1",                      -- the general comes in a sub
    boats = true,                         -- patrol boats on the surface instead of helicopters
    physics = {swim = true, surfaceY = Levels.REEF_SURFACE_Y},
    setup = function(map)
        map:addReefLife({90, 330, 760, 1010})
    end,
}
