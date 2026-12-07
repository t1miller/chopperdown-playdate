-- The snow level: snowy ground over frozen earth, slippery ice patches,
-- pines and snowmen, a log bridge over a crevasse, snowdrifts that slow you
-- down, mountains behind, and snowfall.

import 'levels/levels'

local gfx <const> = playdate.graphics
local floor <const>, sin <const>, pi <const> = math.floor, math.sin, math.pi

-- tile ids
local SNOW <const>, EARTH <const>, ICE <const>, LOG <const> = 1, 2, 3, 4
local PINE_TOP <const>, PINE_MID <const>, PINE_TRUNK <const> = 5, 6, 7
local SNOWMAN_BODY <const>, SNOWMAN_HEAD <const>, ROCK <const>, ICICLES <const> = 8, 9, 10, 11

-- the ground's snowy surface: a soft, bumpy line that tiles seamlessly
local function snowLine(x)
    return 3 + floor(sin(x * pi / 10) * 1.2 + 0.5)
end

local function earth(y0)
    ditherBlack(0.5)
    gfx.fillRect(0, y0, 20, 20 - y0)
    gfx.setColor(gfx.kColorBlack)
end

-- a pebble: white with a black outline
local function pebble(x, y, w, h)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillEllipseInRect(x, y, w, h)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawEllipseInRect(x, y, w, h)
end

local DRAW = {}

DRAW[SNOW] = function()
    earth(11)
    for x = 0, 19 do
        local top = snowLine(x)
        local depth = 11 + (x % 7 == 3 and 2 or 0) + (x % 5 == 1 and 1 or 0)   -- a ragged underside
        gfx.setColor(gfx.kColorWhite)
        gfx.drawLine(x, top, x, depth)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawPixel(x, top)
        if x % 6 == 2 then gfx.drawPixel(x, top + 3) end   -- a little texture in the snow
    end
end

DRAW[EARTH] = function()
    earth(0)
    pebble(3, 5, 5, 4)
    pebble(12, 13, 6, 4)
end

DRAW[ICE] = function()
    earth(12)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 2, 20, 10)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(0, 1, 19, 1)                 -- hard, flat top: you can tell it's ice
    gfx.drawLine(0, 12, 19, 12)
    gfx.drawLine(3, 9, 7, 4)                  -- shine
    gfx.drawLine(6, 9, 9, 6)
    ditherBlack(0.25)
    gfx.fillRect(0, 9, 20, 3)
end

DRAW[LOG] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 4, 20, 12)
    ditherBlack(0.6)
    gfx.fillRect(0, 8, 20, 8)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(0, 16, 19, 16)
    gfx.drawLine(2, 11, 9, 11)                -- grain
    gfx.drawLine(12, 13, 18, 13)
    gfx.drawLine(0, 7, 0, 16)                 -- the gap between logs
    for x = 0, 19 do gfx.drawPixel(x, snowLine(x) + 1) end   -- snow on top
end

local function pineLayer(halfTop, halfBottom, tip)
    local cx = 10
    local top = tip and 1 or 0
    ditherBlack(0.7)
    gfx.fillTriangle(cx, top, cx - halfBottom, 19, cx + halfBottom, 19)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(cx, top, cx - halfBottom, 19)
    gfx.drawLine(cx, top, cx + halfBottom, 19)
    -- snow resting on the branches
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(cx - halfBottom + 2, 16, 4, 2)
    gfx.fillRect(cx + halfBottom - 6, 15, 4, 2)
    if tip then gfx.fillRect(cx - 1, 2, 3, 3) end
    gfx.setColor(gfx.kColorBlack)
end

DRAW[PINE_TOP] = function() pineLayer(0, 6, true) end
DRAW[PINE_MID] = function() pineLayer(3, 9, false) end

DRAW[PINE_TRUNK] = function()
    ditherBlack(0.8)
    gfx.fillRect(8, 0, 4, 18)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(8, 0, 8, 18)
    gfx.drawLine(11, 0, 11, 18)
    pineLayer(5, 9, false)                    -- the lowest branches
end

DRAW[SNOWMAN_BODY] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(10, 11, 8)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawCircleAtPoint(10, 11, 8)
    gfx.fillRect(9, 6, 2, 2)                  -- coal buttons
    gfx.fillRect(9, 11, 2, 2)
    gfx.drawLine(2, 7, -2, 2)                 -- stick arms
    gfx.drawLine(18, 7, 21, 1)
end

DRAW[SNOWMAN_HEAD] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(10, 15, 5)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawCircleAtPoint(10, 15, 5)
    gfx.drawPixel(8, 14)                      -- eyes
    gfx.drawPixel(11, 14)
    gfx.fillTriangle(10, 15, 10, 17, 15, 16)  -- carrot
    gfx.fillRect(6, 9, 9, 2)                  -- hat brim
    gfx.fillRect(7, 3, 7, 6)                  -- hat
end

DRAW[ROCK] = function()
    ditherBlack(0.55)
    gfx.fillEllipseInRect(2, 9, 16, 12)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawEllipseInRect(2, 9, 16, 12)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillEllipseInRect(5, 9, 9, 4)         -- snow cap
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(5, 10, 8, 9)
end

DRAW[ICICLES] = function()
    for _, ic in ipairs({{2, 9}, {6, 5}, {9, 13}, {13, 7}, {17, 10}}) do
        local x, len = ic[1], ic[2]
        gfx.setColor(gfx.kColorWhite)
        gfx.fillTriangle(x - 2, 0, x + 2, 0, x, len)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawLine(x - 2, 0, x, len)
        gfx.drawLine(x + 2, 0, x, len)
    end
end

local function tileset()
    local drawers = {}
    for id = 1, #DRAW do drawers[id] = DRAW[id] end
    return Levels.drawTiles(drawers)
end

-- ground heights per column (row of the surface; nil = the crevasse)
local HEIGHTS <const> = Levels.heights({
    {1, 1, 9}, {2, 2, 10}, {3, 13, 12}, {14, 17, 11}, {18, 20, 10}, {21, 23, 11},
    {29, 31, 11}, {32, 39, 12}, {40, 42, 11}, {43, 45, 10}, {46, 51, 12}, {52, 55, 11}, {56, 56, 9},
})
local ICE_COLUMNS <const> = Levels.set({18, 19, 20, 34, 35, 36, 37, 38})

local function tiles()
    local place = {}
    local function add(col, row, id) place[#place + 1] = {col, row, id} end
    -- the log bridge over the crevasse, icicles hanging underneath
    for col = 23, 29 do add(col, 10, LOG) end
    for col = 24, 28 do add(col, 11, ICICLES) end
    for _, col in ipairs({4, 10, 16, 33, 48, 54}) do
        local h = HEIGHTS[col]
        add(col, h - 1, PINE_TRUNK)
        add(col, h - 2, PINE_MID)
        add(col, h - 3, PINE_TOP)
    end
    for _, col in ipairs({12, 41}) do
        add(col, HEIGHTS[col] - 1, SNOWMAN_BODY)
        add(col, HEIGHTS[col] - 2, SNOWMAN_HEAD)
    end
    for _, col in ipairs({7, 31, 50}) do add(col, HEIGHTS[col] - 1, ROCK) end
    return Levels.layout(HEIGHTS,
        function(col) return ICE_COLUMNS[col] and ICE or SNOW end,
        function() return EARTH end,
        place)
end

Levels.snow = {
    name = "snow",
    title = "SNOWFIELD",
    tileset = tileset,
    tiles = tiles,
    passable = {PINE_TOP, PINE_MID, PINE_TRUNK, SNOWMAN_BODY, SNOWMAN_HEAD, ROCK, ICICLES},
    destructible = Levels.set({PINE_TOP, PINE_MID, PINE_TRUNK, SNOWMAN_BODY, SNOWMAN_HEAD, ROCK, ICICLES}),
    pits = {{460, 560}},                  -- the crevasse under the log bridge
    bridge = {440, 580},
    background = "snow",
    songs = {"mountain king", "skaters waltz", "jingle bells"},
    general = "bv206",                    -- the general drives a tracked snow carrier
    skies = {"snow", "clear", "night"},
    physics = {ice = Levels.set({ICE})},
    setup = function(map)
        map:addDrifts({190, 330, 880, 1000})
    end,
}
