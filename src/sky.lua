-- The weather for the current wave: clear, rain or night. Each is an
-- overlay sprite in screen coordinates (it ignores the camera).
--
-- Dithers use ditherBlack(coverage) from utils: 0 clear, 1 solid.

local gfx <const> = playdate.graphics
local rand <const>, floor <const> = math.random, math.floor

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

-- ------------------------------------------------------------------ snow

local FLAKES <const> = 40

-- big soft flakes drifting down, swaying
class("SnowOverlay").extends(gfx.sprite)

function SnowOverlay:init()
    SnowOverlay.super.init(self)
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
        f.y += f.speed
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
        if f.size == 2 then
            gfx.fillRect(x - 2, y, 5, 1)
            gfx.fillRect(x, y - 2, 1, 2)
            gfx.fillRect(x, y + 1, 1, 2)
        else
            gfx.fillRect(x, y, 1, 1)
        end
    end
    gfx.setColor(gfx.kColorBlack)
end

-- ----------------------------------------------------------------- night

local LIGHT_SPREAD <const> = 46    -- half-width of a searchlight where it hits the ground
-- where the lamp sits on the helicopter art (facing left, full size): under
-- the chin, just behind the nose
local LAMP_X <const>, LAMP_Y <const> = 30, 53

-- The searchlight lamp itself: a little housing with a bright lens, bolted
-- under the helicopter's chin at night.
local function lampImage()
    local img = gfx.image.new(8, 6, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(1, 0, 6, 4)
        gfx.fillRect(3, 4, 2, 2)           -- mount
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(2, 1, 4, 2)           -- lens
    gfx.popContext()
    return img
end
local LAMP_IMAGE <const> = lampImage()

class("SearchLamp").extends(gfx.sprite)

function SearchLamp:init()
    SearchLamp.super.init(self, LAMP_IMAGE)
    self:setZIndex(Z.HELICOPTER + 2)
    self:setCenter(0.5, 0)
    self:add()
end

-- sits on the helicopter's chin (mirrored when it faces right, scaled
-- with it); returns the lens position, where the beam starts
function SearchLamp:follow(heli)
    local scale = heli.scale or 1
    local x = LAMP_X * scale
    if not heli.facingLeft then x = heli.width - x end
    self:moveTo(heli.x + x, heli.y + LAMP_Y * scale)
    return self.x, self.y + 2
end

-- Darkness over the jungle with a searchlight cone from each helicopter's
-- lamp to the ground under the player. The overlay sits just above the
-- map, so sprites stay visible on top.
class("NightOverlay").extends(gfx.sprite)

function NightOverlay:init()
    NightOverlay.super.init(self)
    self.image = gfx.image.new(DISPLAY_WIDTH, DISPLAY_HEIGHT, gfx.kColorClear)
    self.lights = {}
    self:setImage(self.image)
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    self:moveTo(0, 0)
    self:setZIndex(Z.SKY)
    self:add()
end

-- lights: list of {x, y, tx, ty} in world coordinates: lamp to ground
function NightOverlay:setLights(lights)
    self.lights = lights
end

-- redrawn every frame so the beams stay locked to the lamps
function NightOverlay:update()
    local ox, oy = gfx.getDrawOffset()
    local img = self.image
    img:clear(gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(0.45, gfx.image.kDitherTypeBayer8x8)
        gfx.fillRect(0, 0, DISPLAY_WIDTH, DISPLAY_HEIGHT)
        gfx.setColor(gfx.kColorClear)
        for _, l in ipairs(self.lights) do
            local x, y, tx, ty = l.x + ox, l.y + oy, l.tx + ox, l.ty + oy
            gfx.fillPolygon(x - 2, y, x + 2, y, tx + LIGHT_SPREAD, ty, tx - LIGHT_SPREAD, ty)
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
    self.lamps = {}   -- helicopter -> SearchLamp, at night
end

function Sky:set(kind)
    if kind == self.kind then return end
    if self.overlay then self.overlay:remove() end
    self.overlay = nil
    self.kind = kind
    for heli, lamp in pairs(self.lamps) do lamp:remove() end
    self.lamps = {}
    if kind == "rain" then
        self.overlay = RainOverlay()
    elseif kind == "snow" then
        self.overlay = SnowOverlay()
    elseif kind == "night" then
        self.overlay = NightOverlay()
    end
end

-- At night every helicopter carries a lamp, aimed at the ground under the
-- player (groundY stays put while the player jumps, so the pool of light
-- doesn't bob).
function Sky:update(helicopters, playerX, groundY)
    if self.kind ~= "night" then return end
    local lights, alive = {}, {}
    for _, heli in ipairs(helicopters) do
        if not heli.exploded then
            alive[heli] = true
            local lamp = self.lamps[heli]
            if not lamp then
                lamp = SearchLamp()
                self.lamps[heli] = lamp
            end
            local x, y = lamp:follow(heli)
            lights[#lights + 1] = {x = x, y = y, tx = playerX, ty = groundY}
        end
    end
    for heli, lamp in pairs(self.lamps) do
        if not alive[heli] then
            lamp:remove()
            self.lamps[heli] = nil
        end
    end
    local night = self.overlay --[[@as NightOverlay]]
    night:setLights(lights)
end
