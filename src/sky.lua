-- The weather for the current wave: clear, rain, snow, ash or fog. Each is an
-- overlay sprite in screen coordinates (it ignores the camera).
--
-- Dithers use ditherBlack(coverage) from utils: 0 clear, 1 solid.

import 'crank'
import 'settings'

local gfx <const> = playdate.graphics
local rand <const>, floor <const> = math.random, math.floor
local cos <const>, sin <const>, rad <const> = math.cos, math.sin, math.rad

-- ------------------------------------------------------------------ rain

local DROPS <const> = 36

-- slanted streaks falling in front of everything
class("RainOverlay").extends(gfx.sprite)

function RainOverlay:init()
    RainOverlay.super.init(self)
    self.drops = {}
    for i = 1, DROPS do
        self.drops[i] = {x = rand(0, DISPLAY_WIDTH + 40), y = rand(-20, DISPLAY_HEIGHT), len = rand(6, 12), speed = rand(9, 14)}
    end
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    self:setSize(DISPLAY_WIDTH, DISPLAY_HEIGHT - Hud.HEIGHT)
    self:moveTo(0, 0)
    self:setZIndex(Z.WEATHER)
    self:add()
end

function RainOverlay:update()
    for _, d in ipairs(self.drops) do
        d.x -= d.speed / 3
        d.y += d.speed
        if d.y > self.height then
            d.y, d.x = rand(-20, 0), rand(0, DISPLAY_WIDTH + 40)
        end
    end
    -- (one redraw of the whole thing: dirtying each drop's spot made the
    -- Playdate call draw for every spot, 80 times a frame)
    self:markDirty()
end

function RainOverlay:draw()
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(1)
    for _, d in ipairs(self.drops) do
        gfx.drawLine(d.x, d.y, d.x - d.len / 3, d.y + d.len)
    end
end

-- ------------------------------------------------------------------ snow

local FLAKES <const> = 40

-- big soft flakes drifting down, swaying
class("SnowOverlay").extends(gfx.sprite)

-- ash: grey flecks and specks falling slower, for Ember Crags
function SnowOverlay:init(ash)
    SnowOverlay.super.init(self)
    self.ash = ash
    self.flakes = {}
    for i = 1, FLAKES do
        self.flakes[i] = {x = rand(0, DISPLAY_WIDTH), y = rand(-10, DISPLAY_HEIGHT), speed = 0.6 + rand() * 1.0,
                          phase = rand() * 6, size = rand(1, 2)}
    end
    self.frame = 0
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    self:setSize(DISPLAY_WIDTH, DISPLAY_HEIGHT - Hud.HEIGHT)
    self:moveTo(0, 0)
    self:setZIndex(Z.WEATHER)
    self:add()
end

function SnowOverlay:update()
    self.frame += 1
    for _, f in ipairs(self.flakes) do
        f.y += self.ash and f.speed * 0.6 or f.speed
        f.x += math.sin(self.frame / 25 + f.phase) * 0.5 - 0.15
        if f.y > self.height then f.y, f.x = rand(-10, 0), rand(0, DISPLAY_WIDTH + 30) end
        if f.x < -4 then f.x = DISPLAY_WIDTH end
    end
    self:markDirty()
end

function SnowOverlay:draw()
    -- Flakes are thin crosses and single dots, inverted against whatever is
    -- behind them, so they show on snow and sky alike and never look like
    -- the helicopters' solid square bullets.
    gfx.setColor(gfx.kColorXOR)
    for _, f in ipairs(self.flakes) do
        local x, y = floor(f.x), floor(f.y)
        if self.ash then
            gfx.fillRect(x, y, f.size, 1)              -- a fleck of ash, tumbling
            if f.size == 2 then gfx.fillRect(x + 1 - (floor(f.y / 9) % 2) * 2, y + 1, 1, 1) end
        elseif f.size == 2 then
            gfx.fillRect(x - 2, y, 5, 1)
            gfx.fillRect(x, y - 2, 1, 2)
            gfx.fillRect(x, y + 1, 1, 2)
        else
            gfx.fillRect(x, y, 1, 1)
        end
    end
    gfx.setColor(gfx.kColorBlack)
end

-- ------------------------------------------------------------ fog

-- The Bayou's fog: a white haze over everything but a clear patch round
-- you, so helicopters loom out of it. One image, drawn once, slid along to
-- keep the clear patch on the player.
local FOG_W <const>, FOG_H <const> = DISPLAY_WIDTH * 2, DISPLAY_HEIGHT * 2
local FOG_CLEAR_W <const>, FOG_CLEAR_H <const> = 200, 150

local fogImage = nil
local function makeFog()
    local img = gfx.image.new(FOG_W, FOG_H, gfx.kColorClear)
    local cx, cy = FOG_W // 2, FOG_H // 2
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorWhite)
        ditherBlack(0.6, gfx.image.kDitherTypeBayer8x8)
        gfx.fillRect(0, 0, FOG_W, FOG_H)
        -- the clear patch, thinning to it through a ring of lighter haze
        gfx.setColor(gfx.kColorClear)
        gfx.fillEllipseInRect(cx - FOG_CLEAR_W * 0.75, cy - FOG_CLEAR_H * 0.75, FOG_CLEAR_W * 1.5, FOG_CLEAR_H * 1.5)
        gfx.setColor(gfx.kColorWhite)
        ditherBlack(0.3, gfx.image.kDitherTypeBayer8x8)
        gfx.fillEllipseInRect(cx - FOG_CLEAR_W * 0.75, cy - FOG_CLEAR_H * 0.75, FOG_CLEAR_W * 1.5, FOG_CLEAR_H * 1.5)
        gfx.setColor(gfx.kColorClear)
        gfx.fillEllipseInRect(cx - FOG_CLEAR_W / 2, cy - FOG_CLEAR_H / 2, FOG_CLEAR_W, FOG_CLEAR_H)
    gfx.popContext()
    return img
end

class("FogOverlay").extends(gfx.sprite)

function FogOverlay:init()
    fogImage = fogImage or makeFog()
    FogOverlay.super.init(self, fogImage)
    self:setIgnoresDrawOffset(true)
    self:setZIndex(Z.WEATHER)
    self:setClipRect(0, 0, DISPLAY_WIDTH, DISPLAY_HEIGHT - Hud.HEIGHT)
    self:add()
    self:update()
end

function FogOverlay:update()
    local p = Player.current
    local ox, oy = gfx.getDrawOffset()
    local x = p and p.position.x + ox or DISPLAY_WIDTH / 2
    local y = p and p.position.y - 20 + oy or DISPLAY_HEIGHT / 2
    x, y = math.floor(x / 2) * 2, math.floor(y / 2) * 2   -- (even: the dither stays put)
    if x ~= self.x or y ~= self.y then self:moveTo(x, y) end
end

-- ------------------------------------------------------------------- sky

class("Sky").extends()

function Sky:init()
    Sky.super.init(self)
    self.kind = "clear"
end

function Sky:set(kind)
    if kind == self.kind then return end
    if self.overlay then self.overlay:remove() end
    self.overlay = nil
    self.kind = kind
    if kind == "rain" then
        self.overlay = RainOverlay()
    elseif kind == "snow" then
        self.overlay = SnowOverlay()
    elseif kind == "ash" then
        self.overlay = SnowOverlay(true)
    elseif kind == "fog" then
        self.overlay = FogOverlay()
    end
end

-- (the weather overlays move themselves; nothing to do each frame)
function Sky:update()
end
