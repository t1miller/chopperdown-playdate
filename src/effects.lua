-- Visual effects: bullet impacts, blasts (fireball, sparks, smoke) and
-- screen shake. Each effect is a single sprite that draws its own particles,
-- so a big explosion is one redraw rather than dozens of sprites.

local gfx <const> = playdate.graphics
local rand <const>, cos <const>, sin <const>, pi <const> = math.random, math.cos, math.sin, math.pi
local min <const>, max <const> = math.min, math.max

Effects = {}

local function calm()
    -- respect the system "Reduce Flashing" accessibility setting
    return playdate.getReduceFlashing()
end

-- ---------------------------------------------------------------- impact

local IMPACT_FRAMES <const> = 5

-- A quick puff where a bullet hits something.
class("Impact").extends(gfx.sprite)

function Impact:init(x, y)
    Impact.super.init(self)
    self.frame = 0
    self:setSize(13, 13)
    self:setZIndex(Z.EFFECT)
    self:moveTo(x, y)
    self:add()
end

function Impact:update()
    self.frame += 1
    if self.frame > IMPACT_FRAMES then
        self:remove()
    else
        self:markDirty()
    end
end

function Impact:draw()
    local f = self.frame
    gfx.setColor(gfx.kColorBlack)
    if f <= 1 then
        -- bright star: white core, black rays
        gfx.drawLine(6, 1, 6, 11)
        gfx.drawLine(1, 6, 11, 6)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(6, 6, 2)
    elseif f <= 3 then
        gfx.drawCircleAtPoint(6, 6, 1 + f)
    else
        gfx.setDitherPattern(0.5, gfx.image.kDitherTypeBayer4x4)
        gfx.drawCircleAtPoint(6, 6, 2 + f)
    end
end

-- ----------------------------------------------------------------- blast

-- A fireball that flashes, swells and breaks into rising smoke, with
-- sparks thrown out under gravity. `size` is the fireball radius in pixels.
class("Blast").extends(gfx.sprite)

local SPARK_GRAVITY <const> = 0.35

function Blast:init(x, y, size)
    Blast.super.init(self)

    self.size = size
    self.frame = 0
    self.half = size * 3            -- the sprite is a box around the center
    self.sparks, self.smoke = {}, {}

    for i = 1, min(6 + size // 2, 24) do
        local a, speed = rand() * 2 * pi, 1.5 + rand() * size / 6
        self.sparks[i] = {x = 0, y = 0, vx = cos(a) * speed, vy = sin(a) * speed - 1.5, life = rand(10, 22)}
    end
    for i = 1, min(3 + size // 6, 9) do
        self.smoke[i] = {
            x = (rand() - 0.5) * size, y = (rand() - 0.5) * size * 0.6,
            vx = (rand() - 0.5) * 0.6, vy = -0.4 - rand() * 0.6,
            r = size * (0.3 + rand() * 0.3), start = rand(4, 9), life = rand(28, 44),
        }
    end

    self:setSize(self.half * 2, self.half * 2)
    self:setZIndex(Z.EFFECT)
    self:moveTo(x, y)
    self:add()
end

-- polygon points for a spiky burst: 14 spikes of random length
function Blast.burst(cx, cy, r)
    local points = {}
    for i = 0, 27 do
        local a = i / 28 * 2 * pi
        local len = (i % 2 == 0) and r * (1.25 + rand() * 0.45) or r * 0.85
        points[#points + 1] = cx + cos(a) * len
        points[#points + 1] = cy + sin(a) * len
    end
    return points
end

function Blast:update()
    self.frame += 1
    local alive = self.frame < 10   -- the fireball itself
    for _, s in ipairs(self.sparks) do
        if self.frame <= s.life then
            s.x += s.vx
            s.y += s.vy
            s.vy += SPARK_GRAVITY
            alive = true
        end
    end
    for _, p in ipairs(self.smoke) do
        if self.frame >= p.start and self.frame <= p.start + p.life then
            p.x += p.vx
            p.y += p.vy
            p.r += 0.25
            alive = true
        elseif self.frame < p.start then
            alive = true
        end
    end
    if alive then
        self:markDirty()
    else
        self:remove()
    end
end

function Blast:draw()
    local f, cx, cy, size = self.frame, self.half, self.half, self.size

    -- smoke behind everything: grey puffs that thin out as they rise
    for _, p in ipairs(self.smoke) do
        local age = f - p.start
        if age >= 0 and age <= p.life then
            gfx.setColor(gfx.kColorBlack)
            gfx.setDitherPattern(0.45 + 0.5 * age / p.life, gfx.image.kDitherTypeBayer4x4)
            gfx.fillCircleAtPoint(cx + p.x, cy + p.y, p.r)
        end
    end

    -- fireball: a white flash with a dark rim, then a churning dark core
    if f <= 2 and not calm() then
        -- jagged starburst: a black spiky ring around a white-hot core
        local r = size * (0.5 + 0.25 * f)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillPolygon(table.unpack(Blast.burst(cx, cy, r)))
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(cx, cy, r * 0.7)
    elseif f < 10 then
        local r = size * (1 - (f - 3) * 0.08)
        gfx.setColor(gfx.kColorBlack)
        gfx.setDitherPattern(0.1 + f * 0.05, gfx.image.kDitherTypeBayer8x8)
        gfx.fillCircleAtPoint(cx, cy, r)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(cx + rand(-2, 2), cy + rand(-2, 2), r * 0.35)
    end

    -- sparks on top
    gfx.setColor(gfx.kColorBlack)
    for _, s in ipairs(self.sparks) do
        if f <= s.life then
            local w = f < s.life * 0.6 and 2 or 1
            gfx.fillRect(cx + s.x, cy + s.y, w, w)
        end
    end
end

-- ---------------------------------------------------------------- shake

local shakeTimer = nil

-- Jolts the whole screen for `frames`, easing off. Skipped when the player
-- has Reduce Flashing turned on.
function Effects.shake(frames, strength)
    if calm() then return end
    if shakeTimer then shakeTimer:remove() end
    shakeTimer = playdate.frameTimer.new(frames)
    shakeTimer.updateCallback = function(t)
        local s = strength * (1 - t.frame / frames)
        playdate.display.setOffset(rand(-1, 1) * s, rand(-1, 1) * s)
    end
    shakeTimer.timerEndedCallback = function()
        playdate.display.setOffset(0, 0)
        shakeTimer = nil
    end
end

function Effects.stopShake()
    if shakeTimer then shakeTimer:remove() end
    shakeTimer = nil
    playdate.display.setOffset(0, 0)
end

-- convenience wrappers
function Effects.impact(x, y)
    Impact(x, y)
end

function Effects.blast(x, y, size)
    Blast(x, y, size)
    if size >= 20 then
        Effects.shake(min(6 + size // 4, 16), min(2 + size / 10, 6))
    end
end
