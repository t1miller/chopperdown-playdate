-- Cloud Isles: islands floating in the sky. From the landing, over a gap
-- on a cloud to the beanstalk isle (a giant's boot shows at the top of the
-- stalk), across a chain bridge to the windsock isle, then cloud-hopping
-- to the last two. Clouds hold you up from above and let you jump up
-- through them; gusts of wind shove you sideways; fall off the bottom and
-- a cloud catches you (it hurts a little). Geese fly over in a V. The
-- winged ones gather in a hollow in the floating mountain (map/skyband).

import 'levels/levels'

local gfx <const> = playdate.graphics
local floor <const>, sin <const> = math.floor, math.sin

-- tile ids
local TURF <const>, ROCK <const>, UNDER <const>, CHAIN <const> = 1, 2, 3, 4
local STALK <const>, LEAF <const>, BOOT <const>, PUFF <const>, KITE <const> = 5, 6, 7, 8, 9

local function rock(y0, y1)
    ditherBlack(0.5)
    gfx.fillRect(0, y0, 20, (y1 or 20) - y0)
    gfx.setColor(gfx.kColorBlack)
end

local DRAW = {}

-- the islands' grassy top
DRAW[TURF] = function()
    rock(5)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 1, 20, 5)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(0, 0, 19, 0)
    for x = 0, 19, 2 do gfx.drawLine(x, 5, x + 1, 2 + (x * 3) % 3) end   -- grass
    gfx.drawPixel(6, 9)                      -- pebbles in the rock
    gfx.drawPixel(14, 14)
end

DRAW[ROCK] = function()
    rock(0)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawLine(3, 6, 8, 9)                 -- strata
    gfx.drawLine(11, 14, 17, 12)
    gfx.setColor(gfx.kColorBlack)
end

-- the underside: the rock tapering off, roots dangling into the air
DRAW[UNDER] = function()
    gfx.fillPolygon(0, 0, 20, 0, 15, 9, 10, 13, 5, 8)
    gfx.setColor(gfx.kColorWhite)
    ditherBlack(0.5)
    gfx.fillPolygon(0, 0, 20, 0, 15, 9, 10, 13, 5, 8)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(5, 8, 10, 13)
    gfx.drawLine(10, 13, 15, 9)
    gfx.drawLine(3, 4, 2, 15)                -- roots
    gfx.drawLine(2, 15, 3, 19)
    gfx.drawLine(10, 13, 11, 19)
    gfx.drawLine(17, 6, 18, 14)
end

-- a bridge of planks hung on chains
DRAW[CHAIN] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 0, 20, 5)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(0, 0, 20, 5)
    for x = 4, 19, 5 do gfx.drawLine(x, 0, x, 4) end
    for x = 1, 19, 4 do gfx.drawEllipseInRect(x, 6, 4, 3) end   -- the chain under it
end

-- the beanstalk: a twisting vine
DRAW[STALK] = function()
    gfx.setLineWidth(4)
    for y = 0, 19, 2 do
        local x = 10 + floor(sin(y / 3) * 3 + 0.5)
        gfx.drawLine(x, y, x, y + 2)
    end
    gfx.setLineWidth(1)
    gfx.setColor(gfx.kColorWhite)
    for y = 2, 19, 6 do gfx.drawPixel(10 + floor(sin(y / 3) * 3 + 0.5), y) end
end

-- ...with a big leaf off it
DRAW[LEAF] = function()
    DRAW[STALK]()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillEllipseInRect(11, 4, 10, 6)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawEllipseInRect(11, 4, 10, 6)
    gfx.drawLine(12, 7, 19, 7)
end

-- the sole of a giant's boot, at the top of the stalk
DRAW[BOOT] = function()
    ditherBlack(0.7)
    gfx.fillRect(0, 0, 20, 14)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 14, 20, 5)               -- the sole
    gfx.setColor(gfx.kColorWhite)
    for x = 2, 19, 5 do gfx.fillRect(x, 16, 3, 2) end   -- its tread
    gfx.setColor(gfx.kColorBlack)
end

-- puffball flowers
DRAW[PUFF] = function()
    for _, f in ipairs({{5, 8, 4}, {13, 4, 5}, {17, 11, 3}}) do
        gfx.drawLine(f[1], f[2] + f[3], f[1], 19)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(f[1], f[2], f[3])
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(f[1], f[2], f[3])
        gfx.drawPixel(f[1] - 1, f[2] - 1)
    end
end

-- a kite, snagged, its tail blowing
DRAW[KITE] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillPolygon(8, 0, 15, 6, 8, 14, 2, 6)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPolygon(8, 0, 15, 6, 8, 14, 2, 6)
    gfx.drawLine(8, 0, 8, 14)
    gfx.drawLine(2, 6, 15, 6)
    gfx.fillPolygon(8, 0, 15, 6, 8, 6)
    gfx.drawLine(8, 14, 10, 17)              -- tail, with bows
    gfx.drawLine(10, 17, 7, 20)
    gfx.drawLine(9, 16, 11, 16)
end

local function tileset()
    local drawers = {}
    for id = 1, #DRAW do drawers[id] = DRAW[id] end
    return Levels.drawTiles(drawers)
end

-- the islands: {fromCol, toCol, topRow, lastRow}; the row under the last
-- is the tapering underside (unless it reaches the bottom)
local ISLES <const> = {
    {1, 12, 11, 12},      -- the landing
    {16, 24, 9, 10},      -- the beanstalk isle
    {28, 36, 9, 10},      -- the windsock isle
    {41, 46, 10, 11},
    {50, 56, 9, 12},      -- the far isle
}

local function tiles()
    local t = {}
    for i = 1, Levels.COLUMNS * Levels.ROWS do t[i] = 0 end
    local function put(col, row, id) t[(row - 1) * Levels.COLUMNS + col] = id end
    for _, isle in ipairs(ISLES) do
        for col = isle[1], isle[2] do
            put(col, isle[3], TURF)
            for row = isle[3] + 1, isle[4] do put(col, row, ROCK) end
        end
        if isle[4] < Levels.ROWS then
            for col = isle[1] + 1, isle[2] - 1 do put(col, isle[4] + 1, UNDER) end
        end
    end
    for col = 25, 27 do put(col, 9, CHAIN) end          -- the chain bridge
    -- the beanstalk up from its isle, the giant's boot at the top
    for row = 2, 8 do put(20, row, row % 3 == 0 and LEAF or STALK) end
    for col = 19, 21 do put(col, 1, BOOT) end
    for _, c in ipairs({{5, 10}, {18, 8}, {33, 8}, {44, 9}, {53, 8}}) do put(c[1], c[2], PUFF) end
    put(35, 8, KITE)
    return t
end

local DECOR <const> = {STALK, LEAF, BOOT, PUFF, KITE}

Levels.sky = {
    name = "sky",
    title = "CLOUD ISLES",
    tileset = tileset,
    tiles = tiles,
    passable = DECOR,
    destructible = Levels.set({PUFF, KITE, LEAF}),
    pits = {{240, 300}, {720, 800}, {920, 980}},    -- the gaps between the isles
    bridge = {480, 540},                            -- the chain bridge
    background = "sky",
    songs = {"valkyries", "bumblebee", "morning mood"},
    general = "gyro",                               -- the general's gyrocopter
    band = "sky",                                   -- the winged ones (map/skyband)
    skies = {"clear", "rain", "night"},
    setup = function(map)
        map:addSky({
            clouds = {{270, 172, 60, 0}, {760, 164, 56, 22}, {950, 158, 50, 0}, {150, 120, 50, 30}, {620, 110, 56, 0}},
            windsock = 650,
        })
    end,
}
