-- The Bayou: a muddy swamp. From the shore, through three murky pools you
-- wade across slowly (lily pads hold you up for a moment; an alligator
-- lies in the big one like a log), under a boardwalk on stilts, past a
-- shack, to the cypresses on the far bank. Swamp gas bubbles up in the
-- pools: shoot a fat bubble and it goes up in a fireball. Herons,
-- dragonflies and frogs; fog, rain or night. The swamp jug band gathers in
-- a mud cave under the cypress roots (map/swampband).

import 'levels/levels'

local gfx <const> = playdate.graphics
local floor <const>, sin <const> = math.floor, math.sin

-- tile ids
local MUD <const>, MUDFILL <const>, SILT <const>, PLANK <const>, STILT <const> = 1, 2, 3, 4, 5
local TRUNK <const>, CROWN <const>, MOSS <const>, CATTAIL <const>, FLYTRAP <const> = 6, 7, 8, 9, 10
local MUSHROOM <const>, SHACK <const>, ROOF <const>, SIGN <const>, BOOT <const> = 11, 12, 13, 14, 15

local function mud(y0)
    ditherBlack(0.65)
    gfx.fillRect(0, y0, 20, 20 - y0)
    gfx.setColor(gfx.kColorBlack)
end

local DRAW = {}

-- the bank: wet mud, puddle glints, tufts of grass
DRAW[MUD] = function()
    mud(2)
    gfx.drawLine(0, 1, 19, 1)
    for x = 0, 19 do
        if x % 5 ~= 2 then gfx.drawPixel(x, 2 + floor(sin(x / 3) + 0.5)) end
    end
    gfx.setColor(gfx.kColorWhite)
    gfx.drawLine(4, 6, 8, 6)                 -- puddles
    gfx.drawLine(13, 10, 16, 10)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(2, 1, 1, -2)                -- grass
    gfx.drawLine(3, 1, 4, -2)
    gfx.drawLine(15, 1, 16, -1)
end

DRAW[MUDFILL] = function()
    mud(0)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawLine(3, 8, 7, 12)                -- an old root
    gfx.drawLine(7, 12, 12, 11)
    gfx.setColor(gfx.kColorBlack)
end

-- the pools' floor: dark silt, pebbles
DRAW[SILT] = function()
    ditherBlack(0.8)
    gfx.fillRect(0, 0, 20, 20)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(0, 0, 19, 0)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawEllipseInRect(4, 4, 4, 3)
    gfx.drawEllipseInRect(13, 9, 3, 2)
    gfx.setColor(gfx.kColorBlack)
end

-- the boardwalk: planks across, a rope rail's posts
DRAW[PLANK] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 0, 20, 7)
    ditherBlack(0.4)
    gfx.fillRect(0, 2, 20, 5)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(0, 0, 20, 7)
    for x = 5, 19, 6 do gfx.drawLine(x, 0, x, 6) end
    gfx.drawLine(0, 7, 19, 9)                -- a sagging beam under it
end

-- a stilt: a post down into the mud
DRAW[STILT] = function()
    ditherBlack(0.6)
    gfx.fillRect(8, 0, 4, 20)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(8, 0, 8, 19)
    gfx.drawLine(11, 0, 11, 19)
    gfx.drawLine(8, 6, 11, 9)                -- a cross-brace stub
end

-- a cypress trunk, flaring at the foot, knees poking up beside it
DRAW[TRUNK] = function()
    ditherBlack(0.55)
    gfx.fillPolygon(7, 0, 13, 0, 14, 12, 18, 20, 2, 20, 6, 12)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPolygon(7, 0, 13, 0, 14, 12, 18, 20, 2, 20, 6, 12)
    gfx.drawLine(9, 2, 9, 16)                -- bark
    gfx.fillTriangle(0, 20, 1, 15, 2, 20)    -- knees
    gfx.fillTriangle(18, 20, 19, 16, 20, 20)
end

-- its crown: flat branches with moss hanging off them
DRAW[CROWN] = function()
    gfx.setLineWidth(2)
    gfx.drawLine(10, 20, 10, 8)
    gfx.drawLine(10, 10, 0, 6)
    gfx.drawLine(10, 9, 20, 5)
    gfx.setLineWidth(1)
    ditherBlack(0.5)
    gfx.fillEllipseInRect(-2, 0, 14, 7)      -- needles in flat sprays
    gfx.fillEllipseInRect(9, -1, 13, 7)
    gfx.setColor(gfx.kColorBlack)
    for x = 2, 18, 4 do gfx.drawLine(x, 6, x + 1, 13 + x % 3) end   -- moss
end

-- Spanish moss hanging down
DRAW[MOSS] = function()
    for x = 2, 18, 3 do
        gfx.drawLine(x, 0, x + (x % 2), 6 + (x * 7) % 9)
    end
end

DRAW[CATTAIL] = function()
    for _, c in ipairs({{5, 6}, {11, 2}, {16, 8}}) do
        gfx.drawLine(c[1], c[2], c[1], 19)
        gfx.fillRoundRect(c[1] - 1, c[2] + 2, 3, 6, 1)   -- the brown head
        gfx.drawLine(c[1], c[2], c[1], c[2] - 2)
    end
    gfx.drawLine(8, 19, 4, 10)               -- a leaf
    gfx.drawLine(14, 19, 19, 12)
end

-- a Venus flytrap, jaws open, spines round them
DRAW[FLYTRAP] = function()
    gfx.drawLine(10, 19, 10, 11)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillTriangle(10, 11, 3, 5, 5, 11)
    gfx.fillTriangle(10, 11, 17, 4, 16, 11)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawTriangle(10, 11, 3, 5, 5, 11)
    gfx.drawTriangle(10, 11, 17, 4, 16, 11)
    for _, p in ipairs({{3, 5}, {4, 7}, {17, 4}, {17, 7}}) do gfx.drawLine(p[1], p[2], p[1] + (p[1] < 10 and -2 or 2), p[2] - 1) end
    gfx.drawLine(7, 19, 4, 15)               -- leaves
    gfx.drawLine(13, 19, 16, 16)
end

-- a giant mushroom, spotted
DRAW[MUSHROOM] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(8, 9, 4, 11)
    gfx.fillEllipseInRect(1, 1, 18, 10)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(8, 9, 4, 11)
    gfx.drawEllipseInRect(1, 1, 18, 10)
    gfx.drawLine(2, 7, 17, 7)
    gfx.fillEllipseInRect(5, 3, 3, 2)
    gfx.fillEllipseInRect(11, 2, 3, 2)
    gfx.fillEllipseInRect(14, 4, 2, 2)
end

-- the shack: weathered planks, a crooked window
DRAW[SHACK] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 0, 20, 20)
    ditherBlack(0.25)
    gfx.fillRect(0, 0, 20, 20)
    gfx.setColor(gfx.kColorBlack)
    for y = 4, 19, 5 do gfx.drawLine(0, y, 19, y) end
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(6, 5, 8, 7)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(6, 5, 8, 7)
    gfx.drawLine(10, 5, 10, 11)
    gfx.drawLine(6, 8, 13, 8)
end

-- its tin roof, corrugated, rusted through in places
DRAW[ROOF] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillPolygon(-2, 20, 22, 20, 22, 12, -2, 6)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPolygon(-2, 20, 22, 20, 22, 12, -2, 6)
    for x = 1, 19, 3 do gfx.drawLine(x, 7 + x * 6 // 24, x, 19) end
    gfx.fillRect(12, 15, 2, 2)               -- a rust hole
end

-- a NO FISHING sign full of bullet holes
DRAW[SIGN] = function()
    gfx.drawLine(10, 11, 10, 19)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(1, 1, 18, 10)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(1, 1, 18, 10)
    -- a fish, crossed out
    gfx.fillEllipseInRect(5, 4, 7, 4)
    gfx.fillTriangle(11, 6, 14, 3, 14, 9)
    gfx.drawLine(3, 9, 16, 2)
    gfx.setColor(gfx.kColorWhite)
    for _, h in ipairs({{4, 3}, {15, 7}, {8, 8}}) do gfx.drawPixel(h[1], h[2]) end   -- bullet holes
    gfx.setColor(gfx.kColorBlack)
end

-- a rubber boot stuck in the mud
DRAW[BOOT] = function()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(7, 8, 6, 12)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(7, 8, 6, 12)
    gfx.fillRect(6, 7, 8, 2)                 -- the top rim
    gfx.drawLine(13, 17, 16, 19)             -- the toe, sunk
end

local function tileset()
    local drawers = {}
    for id = 1, #DRAW do drawers[id] = DRAW[id] end
    return Levels.drawTiles(drawers)
end

-- ground heights per column (the pools' floors are a row lower than their banks)
local HEIGHTS <const> = Levels.heights({
    {1, 2, 9}, {3, 10, 12}, {11, 12, 11}, {13, 18, 12}, {19, 24, 11}, {25, 32, 12}, {33, 40, 11},
    {41, 46, 12}, {47, 55, 11}, {56, 56, 9},
})
local POOL_COLUMNS <const> = {{13, 18}, {25, 32}, {41, 46}}
local SILT_COLUMNS = {}
for _, p in ipairs(POOL_COLUMNS) do
    for col = p[1], p[2] do SILT_COLUMNS[col] = true end
end
local TREES <const> = {5, 21, 38, 51}

local function tiles()
    local place = {}
    local function add(col, row, id) place[#place + 1] = {col, row, id} end
    -- the boardwalk on stilts, over the big pool
    for col = 26, 31 do add(col, 8, PLANK) end
    for _, col in ipairs({26, 31}) do
        for row = 9, 11 do add(col, row, STILT) end
    end
    -- cypresses, moss hanging off their crowns
    for _, col in ipairs(TREES) do
        local h = HEIGHTS[col]
        add(col, h - 1, TRUNK)
        add(col, h - 2, TRUNK)
        add(col, h - 3, CROWN)
        add(col - 1, h - 3, MOSS)
        add(col + 1, h - 2, MOSS)
    end
    -- the shack on its stilts
    for _, col in ipairs({35, 36}) do
        add(col, 10, STILT)
        add(col, 9, SHACK)
        add(col, 8, ROOF)
    end
    for _, col in ipairs({11, 19, 33, 47, 54}) do add(col, HEIGHTS[col] - 1, CATTAIL) end
    for _, col in ipairs({8, 23, 49}) do add(col, HEIGHTS[col] - 1, FLYTRAP) end
    for _, col in ipairs({3, 40}) do add(col, HEIGHTS[col] - 1, MUSHROOM) end
    add(24, HEIGHTS[24] - 1, SIGN)
    add(53, HEIGHTS[53] - 1, BOOT)
    return Levels.layout(HEIGHTS,
        function(col) return SILT_COLUMNS[col] and SILT or MUD end,
        function(col) return SILT_COLUMNS[col] and SILT or MUDFILL end,
        place)
end

local POOL_FLOOR <const> = 11 * TILE_SIZE    -- the top of the bottom row
local SURFACE <const> = POOL_FLOOR - 14      -- the water's surface: it comes up your shins
local function poolX(cols) return (cols[1] - 1) * TILE_SIZE, cols[2] * TILE_SIZE end

local POOLS = {}
for i, cols in ipairs(POOL_COLUMNS) do
    local x1, x2 = poolX(cols)
    POOLS[i] = {x1, x2, SURFACE, POOL_FLOOR}
end

local DECOR <const> = {STILT, TRUNK, CROWN, MOSS, CATTAIL, FLYTRAP, MUSHROOM, SHACK, ROOF, SIGN, BOOT}

Levels.swamp = {
    name = "swamp",
    title = "THE BAYOU",
    tileset = tileset,
    tiles = tiles,
    passable = DECOR,
    destructible = Levels.set({CATTAIL, FLYTRAP, MUSHROOM, MOSS, SIGN, BOOT}),
    bridge = {500, 620},                  -- the boardwalk
    background = "swamp",
    songs = {"saints", "turkey in the straw", "cotton eye joe"},
    general = "airboat",                  -- the general's airboat, a big fan on the back
    band = "swamp",                       -- the swamp jug band (map/swampband)
    skies = {"fog", "rain", "night"},
    physics = {wade = true},              -- (wading: Player:footing)
    setup = function(map)
        map:addBayou({
            pools = POOLS,
            pads = {{280, SURFACE - 2}, {330, SURFACE - 2}, {850, SURFACE - 2}, {885, SURFACE - 2}},
            gas = {{300, SURFACE}, {590, SURFACE}, {870, SURFACE}},
            gators = {2},
            heron = {{378, 200}, {960, 200}, {470, 200}},
            dragonflies = {{300, 150}, {860, 150}},
            frogs = {{232, 200, 270}, {942, 200, 905}},
        })
    end,
}
