-- The weather for the current wave: clear, dusk, rain or night. Each is an
-- overlay sprite in screen coordinates (it ignores the camera).
--
-- For black, setDitherPattern's alpha is coverage: 0 clear, 1 solid.

local gfx <const> = playdate.graphics
local rand <const> = math.random

-- ------------------------------------------------------------------ dusk

-- a band of dither across the top of the sky, thinning toward the ground
class("DuskOverlay").extends(gfx.sprite)

function DuskOverlay:init()
    DuskOverlay.super.init(self)
    local h = 110
    local img = gfx.image.new(DISPLAY_WIDTH, h, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        for y = 0, h - 1, 10 do
            gfx.setDitherPattern(0.45 * (1 - y / h), gfx.image.kDitherTypeBayer8x8)
            gfx.fillRect(0, y, DISPLAY_WIDTH, 10)
        end
    gfx.popContext()
    self:setImage(img)
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    self:moveTo(0, 0)
    self:setZIndex(Z.SKY)
    self:add()
end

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
    self:markDirty()
end

function RainOverlay:draw()
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(1)
    for _, d in ipairs(self.drops) do
        gfx.drawLine(d.x, d.y, d.x - d.len / 3, d.y + d.len)
    end
end

-- ----------------------------------------------------------------- night

local LIGHT_SPREAD <const> = 46    -- half-width of a searchlight where it hits the ground

-- Darkness over the jungle with a searchlight cone under each helicopter.
-- The overlay sits just above the map, so sprites stay visible on top.
class("NightOverlay").extends(gfx.sprite)

function NightOverlay:init()
    NightOverlay.super.init(self)
    self.image = gfx.image.new(DISPLAY_WIDTH, DISPLAY_HEIGHT, gfx.kColorClear)
    self.lights = {}
    self.frame = 0
    self:setImage(self.image)
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    self:moveTo(0, 0)
    self:setZIndex(Z.SKY)
    self:add()
end

-- lights: list of {x, y} world positions (helicopter belly) aiming at (tx, ty)
function NightOverlay:setLights(lights)
    self.lights = lights
end

function NightOverlay:update()
    self.frame += 1
    if self.frame % 2 == 1 then return end   -- redraw every other frame
    local ox = gfx.getDrawOffset()
    local img = self.image
    img:clear(gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        gfx.setDitherPattern(0.55, gfx.image.kDitherTypeBayer8x8)
        gfx.fillRect(0, 0, DISPLAY_WIDTH, DISPLAY_HEIGHT)
        gfx.setColor(gfx.kColorClear)
        for _, l in ipairs(self.lights) do
            local x, y, tx, ty = l.x + ox, l.y, l.tx + ox, l.ty
            gfx.fillPolygon(x - 4, y, x + 4, y, tx + LIGHT_SPREAD, ty, tx - LIGHT_SPREAD, ty)
            gfx.fillEllipseInRect(tx - LIGHT_SPREAD, ty - 12, LIGHT_SPREAD * 2, 24)
        end
    gfx.popContext()
    self:markDirty()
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
    if kind == "dusk" then
        self.overlay = DuskOverlay()
    elseif kind == "rain" then
        self.overlay = RainOverlay()
    elseif kind == "night" then
        self.overlay = NightOverlay()
    end
end

-- helicopters carry searchlights at night, pointed at the player
function Sky:update(helicopters, playerX, playerY)
    if self.kind ~= "night" then return end
    local lights = {}
    for _, heli in ipairs(helicopters) do
        if not heli.exploded then
            local cx = heli.x + heli.width / 2
            lights[#lights + 1] = {x = cx, y = heli.y + heli.height * 0.8, tx = playerX, ty = playerY}
        end
    end
    self.overlay:setLights(lights)
end
