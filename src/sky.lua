-- The weather for the current wave: clear, rain or night. Each is an
-- overlay sprite in screen coordinates (it ignores the camera).
--
-- Dithers use ditherBlack(coverage) from utils: 0 clear, 1 solid.

import 'crank'
import 'settings'

local gfx <const> = playdate.graphics
local rand <const>, floor <const> = math.random, math.floor
local cos <const>, sin <const>, rad <const> = math.cos, math.sin, math.rad

-- ------------------------------------------------------------ flashlight

local FLASHLIGHT_RANGE <const> = 320
local DARK_COVERAGE <const> = 0.8      -- "dark" mode: how black the night is outside the beams

-- The player's flashlight at night (Settings "flashlight"): with the crank
-- out it shines where the crank points. Helicopters outside the beam take
-- only Settings.unlitDamage of a hit; in "dark" mode the night is much
-- darker and covers the helicopters too, so you see them only in a beam.
-- Off (everything lit) by day, with the crank docked, or with the setting off.
Flashlight = {active = false, x = 0, y = 0, angle = 0}

-- is (x, y) in the beam? (always true when the flashlight isn't in play)
function Flashlight.lights(x, y)
    if not Flashlight.active then return true end
    local dx, dy = x - Flashlight.x, y - Flashlight.y
    if dx * dx + dy * dy > FLASHLIGHT_RANGE * FLASHLIGHT_RANGE then return false end
    local diff = (angleTo(Flashlight.x, Flashlight.y, x, y) - Flashlight.angle + 540) % 360 - 180
    return math.abs(diff) <= Settings.get("flashlightCone")
end

-- what a player's hit at (x, y) is multiplied by
function Flashlight.damageScale(x, y)
    if Flashlight.lights(x, y) then return 1 end
    return Settings.get("unlitDamage")
end

function Flashlight.dark()
    return Flashlight.active and Settings.get("flashlight") == "dark"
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
    self:setZIndex(Z.HELICOPTER + 4)   -- above the dark-mode night, so lamps give them away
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
    local dark = Flashlight.dark()
    -- in dark mode the night covers the helicopters too
    local z = dark and Z.HELICOPTER + 3 or Z.SKY
    if z ~= self:getZIndex() then self:setZIndex(z) end
    img:clear(gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(dark and DARK_COVERAGE or 0.45, gfx.image.kDitherTypeBayer8x8)
        gfx.fillRect(0, 0, DISPLAY_WIDTH, DISPLAY_HEIGHT - Hud.HEIGHT)
        gfx.setColor(gfx.kColorClear)
        for _, l in ipairs(self.lights) do
            local x, y, tx, ty = l.x + ox, l.y + oy, l.tx + ox, l.ty + oy
            gfx.fillPolygon(x - 2, y, x + 2, y, tx + LIGHT_SPREAD, ty, tx - LIGHT_SPREAD, ty)
            gfx.fillEllipseInRect(tx - LIGHT_SPREAD, ty - 12, LIGHT_SPREAD * 2, 24)
        end
        if Flashlight.active then
            -- the player's beam: a cone from the flashlight
            local x, y = Flashlight.x + ox, Flashlight.y + oy
            local cone = Settings.get("flashlightCone")
            local a1, a2 = rad(Flashlight.angle - cone), rad(Flashlight.angle + cone)
            local r = FLASHLIGHT_RANGE
            gfx.fillPolygon(x, y, x + r * cos(a1), y + r * sin(a1), x + r * cos(a2), y + r * sin(a2))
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
    elseif kind == "ash" then
        self.overlay = SnowOverlay(true)
    elseif kind == "fog" then
        self.overlay = FogOverlay()
    elseif kind == "night" then
        self.overlay = NightOverlay()
    end
end

-- At night every helicopter carries a lamp, aimed at the ground under the
-- player (groundY stays put while the player jumps, so the pool of light
-- doesn't bob). (lightX, lightY): where the player's flashlight shines from.
function Sky:update(helicopters, playerX, groundY, lightX, lightY)
    Flashlight.active = self.kind == "night" and Settings.on("flashlight") and not Crank.docked
    if Flashlight.active then
        Flashlight.x, Flashlight.y = lightX or playerX, lightY or groundY - 20
        Flashlight.angle = Crank.aimAngle()
    end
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
