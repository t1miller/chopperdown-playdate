import 'map/toucan'

local gfx <const> = playdate.graphics
local rand <const> = math.random

-- Tile ids from images/map/map that are see-through scenery: everything
-- else becomes a wall the player stands on and shots collide with.
local PASSABLE_TILES <const> = {
     5,  60, -- blank
     6,   7,   8,   9,  10,  11,  12,  13,  14, -- bridge
    22,  23,  24,  25,  26,  27,  28,  29,  30, -- bridge
    54,  70,  76,  59,  54,  75, -- wall foliage edges
    33,  34,  49,  50,  65,  66,  81,  82,  97,  98,  99, 113, 114, 115, -- large plant
    90,  91, 106, 107, 122, 123, -- medium plant
   103, 119, 120, -- medium bush
   105, 121, -- small bush
   102, 118, -- medium bush
    84,  85, 100, 101, -- medium bush
    86,  87,  88, 131, 132, -- grass
     4,  19,  20,  21,  35,  36,  37,
     1,   2,   3, -- small bush
    93, 108, 109, 110, 124, 125, 126,
   129, 130, 145, 146, 147, 148, 161, 162, 163, 186, -- vine
}

-- Scenery that big explosions flatten: plants, bushes, grass, vines and the
-- bridge's rails and posts. The ground and the bridge deck stay, so nobody
-- can fall out of the level.
local DESTRUCTIBLE = {}
for _, id in ipairs({
     6,   7,   8,   9,  10,  11,  12,  13,  14,  22,  23,  24,  25,  26,  27,  28,  29,  30,
    33,  34,  49,  50,  65,  66,  81,  82,  97,  98,  99, 113, 114, 115,
    90,  91, 106, 107, 122, 123, 103, 119, 120, 105, 121, 102, 118, 84,  85, 100, 101,
    86,  87,  88, 131, 132,   1,   2,   3,   4,  19,  20,  21,  35,  36,  37,
    93, 108, 109, 110, 124, 125, 126, 129, 130, 145, 146, 147, 148, 161, 162, 163, 186,
}) do DESTRUCTIBLE[id] = true end
local BLANK_TILE <const> = 5

-- The jungle level: a scrolling tilemap, its wall colliders, and toucans.
class("Map").extends(gfx.sprite)

function Map:init()
    Map.super.init(self)
    Map.current = self   -- explosions find the map through this

    self.tiles = {
         5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,
         5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,
         5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,
        33,  34,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,
        49,  50,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,
        65,  66,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   4,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   1,   2,   3,
        81,  82,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,  19,  20,  21,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,  54,  55,  56,
        97,  98,  99,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5, 102,   6,   7,   8,   9,  10,  11,  12,  13,  14,   5,   5,   5,   5,   5,   5,   5,   5,   5,  102,  5,   5,   5,   5,  35,  36,  37,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,   5,  70,  72,  72,
       113, 114, 115,   5,   5,   5,   5,   5,   5,  90,  91,   5,   5, 118,  22,  23,  24,  25,  26,  27,  28,  29,  30,   5,   5,  90,  91,  84,  85,  87,  87,  87,  118, 87,  87, 131, 132,  78,  68,  67,  59,   5,   5,   5,   5,   5,   5,  93,   5,   5,   5,   5,   5,  70,  72,  72,
        55,  58,  59, 105, 105, 103,   5,   5,   5, 106, 107,   5,  54,  55,  38,  39,  40,  41,  42,  43,  44,  45,  46,  59, 105, 106, 107, 100, 101,  78,  68,  69,  67,  68,  69,  67,  68,  72,  76,  60,   5,   5,   5,   5,   5,   5, 108, 109, 110,   5,   5,  54,  55,  56,  72,  72,
        31,  32,   5, 121, 121, 119, 120,   5,   5, 122, 123,   5,  70,  80, 129, 130,   5,   5,   5,   5,   5,  70,  71,  77, 121, 122, 123,  78,  68,  73,  73,  74,  31,  32,  31,  32,  74,  73,  59,   5,   5,   5,   5,   5,   5,   5, 124, 125, 126,  54,  55,  56,  72,  72,  72,  72,
        47,  48,  69,  67,  68,  69,  67,  68,  69,  67,  68,  69,  67,  80, 145, 146, 147, 148,   5,   5,   5,  54,  74,  72,  67,  68,  69,  73,  74,  72,  72,  73,  47,  48,  47,  48,  74,  73,  69,  67,  68,  69,  67,  68,  69,  67,  68,  69,  67,  68,  71,  72,  72,  72,  72,  72,
    }


    self.tilemap = gfx.tilemap.new()
    self.tilemap:setImageTable(Assets.imagetable("images/map/map"))
    self.columns = TILE_PER_ROW - 1
    self.tilemap:setTiles(self.tiles, self.columns)

    self:setCenter(0, 0)
    self:setZIndex(Z.MAP)
    self:setTilemap(self.tilemap)
    self:add()

    for _, wall in ipairs(gfx.sprite.addWallSprites(self.tilemap, PASSABLE_TILES)) do
        wall.tag = "wall"
    end

    self:spawnToucans()
end

function Map:spawnToucans()
    Toucan(-30, 30, 3)
    Toucan(-30, 90, 5)
    Toucan(50, 145, 0):startIdling()   -- perched on the left plant

    -- now and then another one flies across
    local delay = rand(20000, 30000)
    playdate.timer.keyRepeatTimerWithDelay(delay, delay, function()
        Toucan(-30, rand(10, 90), rand(3, 7))
    end)
end

-- Flattens destructible scenery within `radius` of (x, y). Only see-through
-- tiles are affected, so the walls don't change. Returns how many tiles
-- were destroyed.
function Map:blast(x, y, radius)
    local destroyed = 0
    local c1, c2 = math.floor((x - radius) / TILE_SIZE) + 1, math.floor((x + radius) / TILE_SIZE) + 1
    local r1, r2 = math.floor((y - radius) / TILE_SIZE) + 1, math.floor((y + radius) / TILE_SIZE) + 1
    local rows = #self.tiles // self.columns
    for row = math.max(r1, 1), math.min(r2, rows) do
        for col = math.max(c1, 1), math.min(c2, self.columns) do
            local cx, cy = (col - 0.5) * TILE_SIZE, (row - 0.5) * TILE_SIZE
            local index = (row - 1) * self.columns + col
            if (cx - x) ^ 2 + (cy - y) ^ 2 <= radius * radius and DESTRUCTIBLE[self.tiles[index]] then
                self.tiles[index] = BLANK_TILE
                self.tilemap:setTileAtPosition(col, row, BLANK_TILE)
                destroyed += 1
            end
        end
    end
    if destroyed > 0 then self:markDirty() end
    return destroyed
end

function Map:tileAt(x, y)
    local col, row = math.floor(x / TILE_SIZE) + 1, math.floor(y / TILE_SIZE) + 1
    return self.tiles[(row - 1) * self.columns + col]
end
