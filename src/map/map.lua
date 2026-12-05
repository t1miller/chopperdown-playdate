import 'levels/levels'
import 'map/toucan'
import 'map/background'
import 'map/river'
import 'map/bigfoot'

local gfx <const> = playdate.graphics
local rand <const> = math.random

-- A level on screen: its scrolling tilemap, wall colliders, background,
-- and whatever critters and hazards the level adds (see levels/*.lua).
-- Everything it creates is tracked so the level can be swapped mid-game.
class("Map").extends(gfx.sprite)

function Map:init(level)
    Map.super.init(self)
    Map.current = self   -- explosions find the map through this
    Level.current = level
    self.level = level
    self.parts = {}      -- sprites this level added
    self.timers = {}     -- timers this level started

    self.tiles = level.tiles()
    self.columns = TILE_PER_ROW - 1
    self.tilemap = gfx.tilemap.new()
    self.tilemap:setImageTable(Assets.imagetable(level.tileset))
    self.tilemap:setTiles(self.tiles, self.columns)

    self:setCenter(0, 0)
    self:setZIndex(Z.MAP)
    self:setTilemap(self.tilemap)
    self:add()

    for _, wall in ipairs(gfx.sprite.addWallSprites(self.tilemap, level.passable)) do
        wall.tag = "wall"
        self.parts[#self.parts + 1] = wall
    end
    if level.background then self:addPart(Background(level.background)) end
    if level.canopy ~= false then self:addPart(Canopy(self.columns * TILE_SIZE)) end
    if level.setup then level.setup(self) end
end

function Map:addPart(sprite)
    self.parts[#self.parts + 1] = sprite
    return sprite
end

-- removes the level and everything it added (for a level swap)
function Map:destroy()
    for _, t in ipairs(self.timers) do t:remove() end
    for _, sprite in ipairs(self.parts) do sprite:remove() end
    self:remove()
end

function Map:spawnToucans()
    self:addPart(Toucan(-30, 30, 3))
    self:addPart(Toucan(-30, 90, 5))
    local perched = self:addPart(Toucan(50, 145, 0))   -- on the left plant
    self.timers[#self.timers + 1] = perched:startIdling()

    -- now and then another one flies across
    local delay = rand(20000, 30000)
    self.timers[#self.timers + 1] = playdate.timer.keyRepeatTimerWithDelay(delay, delay, function()
        self:addPart(Toucan(-30, rand(10, 90), rand(3, 7)))
    end)
end

-- water between x1 and x2 below surfaceY, with a couple of sharks
function Map:addRiver(x1, x2, surfaceY)
    self.water = self:addPart(Water(x1, x2, surfaceY))
    self.sharks = {}
    for i = 1, 2 do
        self.sharks[i] = self:addPart(Shark(self.water))
    end
end

function Map:addBigfoot()
    self.bigfoot = self:addPart(Bigfoot(220))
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
            if (cx - x) ^ 2 + (cy - y) ^ 2 <= radius * radius and self.level.destructible[self.tiles[index]] then
                self.tiles[index] = 0   -- empty: the background shows through
                self.tilemap:setTileAtPosition(col, row, 0)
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
