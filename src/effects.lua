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

-- its frames, drawn once (the uzi makes a lot of these)
local impactFrames = nil
local function impactImages()
    if impactFrames then return impactFrames end
    impactFrames = {}
    for f = 0, IMPACT_FRAMES do
        local img = gfx.image.new(13, 13, gfx.kColorClear)
        gfx.pushContext(img)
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
                ditherBlack(0.5, gfx.image.kDitherTypeBayer4x4)
                gfx.drawCircleAtPoint(6, 6, 2 + f)
            end
        gfx.popContext()
        impactFrames[f] = img
    end
    return impactFrames
end

function Impact:init(x, y)
    Impact.super.init(self)
    self.frame = 0
    self.images = impactImages()
    self:setImage(self.images[0])
    self:setZIndex(Z.EFFECT)
    self:moveTo(x, y)
    self:add()
end

function Impact:update()
    self.frame += 1
    if self.frame > IMPACT_FRAMES then
        self:remove()
    else
        self:setImage(self.images[self.frame])
    end
end

-- ----------------------------------------------------------------- blast

-- A fireball that flashes, swells and breaks into rising smoke, with
-- sparks thrown out under gravity. `size` is the fireball radius in pixels.
class("Blast").extends(gfx.sprite)

local SPARK_GRAVITY <const> = 0.35

-- finished blasts' images, by size, for the next ones (a new image for
-- every blast is memory the Playdate only gets back when it collects)
local blastImages = {}
local function blastImage(side)
    local free = blastImages[side]
    local img = free and table.remove(free)
    if img then
        img:clear(gfx.kColorClear)
        return img
    end
    return gfx.image.new(side, side, gfx.kColorClear)
end
local function freeBlastImage(img, side)
    local free = blastImages[side]
    if not free then
        free = {}
        blastImages[side] = free
    end
    if #free < 4 then free[#free + 1] = img end
end

function Blast:init(x, y, size)
    Blast.super.init(self)

    self.size = size
    self.frame = 0
    self.half = size * 3            -- the sprite is a box around the center
    self.sparks, self.smoke = {}, {}

    for i = 1, min(6 + size // 3, 14) do   -- (capped: each is drawn every frame)
        local a, speed = rand() * 2 * pi, 1.5 + rand() * size / 6
        self.sparks[i] = {x = 0, y = 0, vx = cos(a) * speed, vy = sin(a) * speed - 1.5, life = rand(10, 22)}
    end
    for i = 1, min(2 + size // 8, 5) do
        self.smoke[i] = {
            x = (rand() - 0.5) * size, y = (rand() - 0.5) * size * 0.6,
            vx = (rand() - 0.5) * 0.6, vy = -0.4 - rand() * 0.6,
            r = size * (0.3 + rand() * 0.3), start = rand(4, 9), life = rand(28, 44),
        }
    end

    -- drawn into its own image once a frame (the shake and the debris make
    -- the screen behind it redraw in pieces: each would draw it again)
    self.image = blastImage(self.half * 2)
    self:setImage(self.image)
    self:setZIndex(Z.EFFECT)
    self:moveTo(x, y)
    self:redraw()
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
    if not alive then
        self:remove()
        freeBlastImage(self.image, self.half * 2)
    elseif self.frame < 4 or self.frame % 2 == 0 then
        -- (after the first flash, redrawn every other frame: a whole blast
        -- each frame cost the Playdate 1-2 ms apiece)
        self:redraw()
    end
end

function Blast:redraw()
    self.image:clear(gfx.kColorClear)
    gfx.pushContext(self.image)
        self:render()
    gfx.popContext()
    self:markDirty()
end

function Blast:render()
    local f, cx, cy, size = self.frame, self.half, self.half, self.size

    -- smoke behind everything: grey puffs that thin out as they rise
    -- (for black, dither alpha 1 is solid and 0 is clear)
    for _, p in ipairs(self.smoke) do
        local age = f - p.start
        if age >= 0 and age <= p.life then
            gfx.setColor(gfx.kColorBlack)
            ditherBlack(0.6 * (1 - age / p.life) + 0.05, gfx.image.kDitherTypeBayer4x4)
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
        ditherBlack(0.95 - f * 0.06, gfx.image.kDitherTypeBayer8x8)   -- dense, then thinning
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

-- How far the camera is jolted this frame; Game adds it to the camera.
-- (Shaking the camera rather than the display means no black bars at the
-- screen edges on the device, and the HUD stays still.)
Effects.shakeX, Effects.shakeY = 0, 0

-- Jolts the game world for `frames`, easing off. Skipped when the player
-- has Reduce Flashing turned on.
function Effects.shake(frames, strength)
    if calm() then return end
    if shakeTimer then shakeTimer:remove() end
    shakeTimer = playdate.frameTimer.new(frames)
    shakeTimer.updateCallback = function(t)
        local s = strength * (1 - t.frame / frames)
        Effects.shakeX, Effects.shakeY = math.floor(rand(-1, 1) * s), math.floor(rand(-1, 1) * s)
    end
    shakeTimer.timerEndedCallback = function()
        Effects.shakeX, Effects.shakeY = 0, 0
        shakeTimer = nil
    end
end

function Effects.stopShake()
    if shakeTimer then shakeTimer:remove() end
    shakeTimer = nil
    Effects.shakeX, Effects.shakeY = 0, 0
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

-- ---------------------------------------------------------------- pop-up

local POPUP_FONT <const> = gfx.font.new("fonts/Roobert-11-Bold")
local POPUP_FRAMES <const> = 45

local POPUP_GAP <const> = 3   -- between popups side by side

-- Score text that floats up from a kill ("+250 AIRBORNE"), or something
-- shouted (the general). Several lines stack; each is black on a white box
-- so it reads against anything. A popup never covers one already showing:
-- it moves beside it (see Popup:findSpot).
class("Popup").extends(gfx.sprite)

-- the popups showing (kept here: looking through every sprite for them
-- was 1.3 KB of garbage a popup)
local livePopups = {}

function Popup:init(x, y, lines)
    Popup.super.init(self)
    self.isPopup = true
    self.lines = lines
    self.frame = 0
    local w = 0
    for _, line in ipairs(lines) do
        w = max(w, POPUP_FONT:getTextWidth(line))
    end
    self.lineH = POPUP_FONT:getHeight()
    -- drawn once (it's redrawn every frame as it floats up)
    local img = gfx.image.new(w + 6, #lines * self.lineH + 2, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRoundRect(0, 0, w + 6, #lines * self.lineH + 2, 3)
        gfx.setFont(POPUP_FONT)
        for i, line in ipairs(lines) do
            drawTextAt(line, (w + 6) / 2, 1 + (i - 1) * self.lineH, kTextAlignment.center, POPUP_FONT)
        end
    gfx.popContext()
    self:setImage(img)
    self:setZIndex(Z.POPUP)
    self:moveTo(self:findSpot(x, y))
    self:add()
    livePopups[#livePopups + 1] = self
end

-- the popup already showing that a box this size at (x, y) would cover
local function popupAt(x, y, w, h, others)
    for _, p in ipairs(others) do
        if math.abs(p.x - x) < (p.width + w) / 2 + POPUP_GAP and math.abs(p.y - y) < (p.height + h) / 2 + 1 then
            return p
        end
    end
end

-- (x, y), or the nearest place beside the popups there: stepping right past
-- them, or left if that runs off the screen. They all float up at the same
-- speed, so once apart they stay apart. Failing both, it goes above them.
function Popup:findSpot(x, y)
    for i = #livePopups, 1, -1 do
        if livePopups[i].frame > POPUP_FRAMES then table.remove(livePopups, i) end
    end
    local others = livePopups
    local w, h = self.width, self.height
    if not popupAt(x, y, w, h, others) then return x, y end
    local left = -gfx.getDrawOffset()
    local right = left + DISPLAY_WIDTH
    for _, dir in ipairs({1, -1}) do
        local cx = x
        for _ = 1, #others + 1 do   -- (each step passes one more)
            local p = popupAt(cx, y, w, h, others)
            if not p then
                if cx - w / 2 >= left and cx + w / 2 <= right then return cx, y end
                break
            end
            cx = p.x + dir * ((p.width + w) / 2 + POPUP_GAP)
        end
    end
    local top = y
    for _, p in ipairs(others) do
        if math.abs(p.x - x) < (p.width + w) / 2 then top = min(top, p.y - (p.height + h) / 2 - 1) end
    end
    return x, top
end

function Popup:update()
    self.frame += 1
    if self.frame > POPUP_FRAMES then
        self:remove()
    elseif self.frame % 2 == 0 then
        self:moveBy(0, -1)
    end
end


-- ---------------------------------------------------------------- banner

local BANNER_FONT <const> = gfx.font.new("fonts/Roobert-24-Medium")
local BANNER_FRAMES <const> = 60
local BANNER_SLIDE <const> = 8   -- frames to slide in and out

-- Text drawn black with a white outline, so it reads over anything.
local function outlinedText(text, x, y, font)
    gfx.setFont(font)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    for dx = -2, 2 do
        for dy = -2, 2 do
            if dx ~= 0 or dy ~= 0 then drawTextAt(text, x + dx, y + dy, kTextAlignment.center, font) end
        end
    end
    gfx.setImageDrawMode(gfx.kDrawModeFillBlack)
    drawTextAt(text, x, y, kTextAlignment.center, font)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

-- "WAVE 2" in big outlined text that slides in from the right, holds for
-- two seconds and slides out to the left. No backing box.
class("Banner").extends(gfx.sprite)

function Banner:init(text, subtitle)
    Banner.super.init(self)
    self.text, self.subtitle = text, subtitle
    self.frame = 0
    -- drawn once: outlined text is slow to draw, and it's on screen a while
    local img = gfx.image.new(DISPLAY_WIDTH, 56, gfx.kColorClear)
    gfx.pushContext(img)
        outlinedText(text, DISPLAY_WIDTH / 2, subtitle and 6 or 12, BANNER_FONT)
        if subtitle then outlinedText(subtitle, DISPLAY_WIDTH / 2, 34, POPUP_FONT) end
    gfx.popContext()
    self:setImage(img)
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    self:moveTo(0, 60)
    self:setZIndex(Z.POPUP)
    self:add()
end

function Banner:update()
    self.frame += 1
    local f, out = self.frame, BANNER_FRAMES - self.frame
    -- ease in from the right, out to the left
    local x = 0
    if f < BANNER_SLIDE then
        x = DISPLAY_WIDTH * (1 - f / BANNER_SLIDE) ^ 2
    elseif out < BANNER_SLIDE then
        x = -DISPLAY_WIDTH * (1 - out / BANNER_SLIDE) ^ 2
    end
    self:moveTo(x, 60)
    if self.frame > BANNER_FRAMES then self:remove() end
end


-- -------------------------------------------------------------- aim line

-- A dotted line (sniper warning, crank aiming). Its bounds hug the line so
-- only that area redraws. Call aim(...) every frame; hide() when not needed.
class("AimLine").extends(gfx.sprite)

function AimLine:init(zIndex)
    AimLine.super.init(self)
    self:setCenter(0, 0)
    self:setZIndex(zIndex or Z.EFFECT)
    self.blink = false
    self:add()
end

function AimLine:aim(x1, y1, x2, y2, blink)
    local left, top = min(x1, x2), min(y1, y2)
    self.x1, self.y1, self.x2, self.y2 = x1 - left, y1 - top, x2 - left, y2 - top
    self.blink = blink
    self:setVisible(true)
    self:setBounds(left - 1, top - 1, math.abs(x2 - x1) + 3, math.abs(y2 - y1) + 3)
    self:markDirty()
end

function AimLine:hide()
    self:setVisible(false)
end

local DASH <const>, GAP <const> = 4, 3

-- explicit dashes: a dithered 1px line can vanish entirely at some angles
function AimLine:draw()
    if self.blink and (playdate.getCurrentTimeMilliseconds() // 100) % 2 == 0 then return end
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(1)
    local x1, y1 = self.x1 + 1, self.y1 + 1
    local dx, dy = self.x2 - self.x1, self.y2 - self.y1
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 1 then return end
    local ux, uy = dx / len, dy / len
    for d = 0, len, DASH + GAP do
        local e = math.min(d + DASH, len)
        gfx.drawLine(x1 + ux * d, y1 + uy * d, x1 + ux * e, y1 + uy * e)
    end
end

-- ----------------------------------------------------------------- smoke

local SMOKE_FRAMES <const> = 34

-- A single grey puff that rises, grows and thins (burning wrecks).
class("Smoke").extends(gfx.sprite)

function Smoke:init(x, y, r, growth)
    Smoke.super.init(self)
    self.r0 = r or 4
    self.growth = growth or 10   -- how much the puff swells as it rises
    self.frame = 0
    self.drift = (rand() - 0.5) * 0.6
    self:setSize(self.r0 * 2 + 24, self.r0 * 2 + 24)
    self:setZIndex(Z.EFFECT)
    self:moveTo(x, y)
    self:add()
end

function Smoke:update()
    self.frame += 1
    if self.frame > SMOKE_FRAMES then
        self:remove()
        return
    end
    self:moveBy(self.drift, -0.7)
    self:markDirty()
end

function Smoke:draw()
    local t = self.frame / SMOKE_FRAMES
    gfx.setColor(gfx.kColorBlack)
    ditherBlack(0.55 * (1 - t), gfx.image.kDitherTypeBayer4x4)
    gfx.fillCircleAtPoint(self.width / 2, self.height / 2, self.r0 + t * self.growth)
end

function Effects.smoke(x, y, r, growth)
    Smoke(x, y, r, growth)
end

-- ---------------------------------------------------------------- splash

local SPLASH_FRAMES <const> = 16

-- Droplets thrown up where something hits the water.
class("Splash").extends(gfx.sprite)

function Splash:init(x, y)
    Splash.super.init(self)
    self.frame = 0
    self.drops = {}
    for i = 1, 7 do
        self.drops[i] = {x = 0, y = 0, vx = (rand() - 0.5) * 3, vy = -1.5 - rand() * 2.5}
    end
    self:setSize(36, 30)
    self:setZIndex(Z.EFFECT)
    self:moveTo(x, y - 10)
    self:add()
end

function Splash:update()
    self.frame += 1
    if self.frame > SPLASH_FRAMES then self:remove() return end
    for _, d in ipairs(self.drops) do
        d.x += d.vx
        d.y += d.vy
        d.vy += 0.3
    end
    self:markDirty()
end

function Splash:draw()
    gfx.setColor(gfx.kColorBlack)
    for _, d in ipairs(self.drops) do
        gfx.fillRect(18 + d.x, 22 + d.y, 2, 2)
    end
end

function Effects.splash(x, y)
    Splash(x, y)
end

-- ---------------------------------------------------------------- bubble

local BUBBLE_IMAGES <const> = {}
for r = 1, 3 do
    local img = gfx.image.new(r * 2 + 3, r * 2 + 3, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(r + 1, r + 1, r)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(r + 1, r + 1, r)
        if r > 1 then gfx.drawPixel(r, r) end   -- a glint
    gfx.popContext()
    BUBBLE_IMAGES[r] = img
end

-- A bubble wobbling up until it reaches the surface (Level surfaceY).
-- At most MAX_BUBBLES at once: on the Playdate two dozen of them rising
-- together cost 10 ms or more of drawing (the reef's slow frames).
local MAX_BUBBLES <const> = 12
local bubbles = 0
class("Bubble").extends(gfx.sprite)

function Bubble:init(x, y, size)
    bubbles += 1
    Bubble.super.init(self, BUBBLE_IMAGES[size or rand(1, 3)])
    self.baseX = x
    self.frame = rand(0, 30)
    self.speed = 0.6 + rand() * 0.6
    self:moveTo(x, y)
    self:setZIndex(Z.EFFECT)
    self:add()
end

function Bubble:update()
    self.frame += 1
    local surface = Level.current and Level.current.physics and Level.current.physics.surfaceY or 0
    local y = self.y - self.speed
    if y <= surface or self.frame > 300 then
        self:remove()
        return
    end
    self:moveTo(self.baseX + math.floor(math.sin(self.frame / 6) * 2 + 0.5), y)
end

function Bubble:remove()
    if self.counted ~= false then bubbles -= 1 end
    self.counted = false
    Bubble.super.remove(self)
end

function Effects.bubble(x, y, size)
    if bubbles >= MAX_BUBBLES then return end
    Bubble(x, y, size)
end

function Effects.bubbleCount()
    return bubbles
end

-- every sprite's gone at once (a new game): no bubbles left to count
function Effects.resetBubbles()
    bubbles = 0
    for i = #livePopups, 1, -1 do livePopups[i] = nil end   -- (removeAll took them)
end

-- ----------------------------------------------------------------- meter

local METER_FONT <const> = gfx.font.new("fonts/Roobert-9-Mono-Condensed")
local METER_W <const>, METER_H <const> = 44, 6

-- A small labelled bar in the world (harpoon line tension, hotwiring, the
-- siren's wind-up). Call show(...) every frame it should be up; hide()
-- when done. `blink` flashes it (danger).
class("Meter").extends(gfx.sprite)

function Meter:init(label)
    Meter.super.init(self)
    self.label = label
    self.value = 0
    self.blink = false
    self.labelW = METER_FONT:getTextWidth(label) + 3
    self:setSize(self.labelW + METER_W + 2, 12)
    self:setZIndex(Z.POPUP)
    self:add()
end

-- (x, y): the meter's center; value 0..1
function Meter:show(x, y, value, blink)
    value = clamp(value, 0, 1)
    local shownBlink = blink and (playdate.getCurrentTimeMilliseconds() // 120) % 2 == 0
    if math.floor(value * 40) ~= math.floor(self.value * 40) or shownBlink ~= self.shownBlink then
        self:markDirty()
    end
    self.value, self.shownBlink = value, shownBlink
    self:setVisible(true)
    self:moveTo(math.floor(x), math.floor(y))
end

function Meter:hide()
    self:setVisible(false)
end

function Meter:draw()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 0, self.width, self.height)
    gfx.setFont(METER_FONT)
    gfx.setImageDrawMode(gfx.kDrawModeFillBlack)
    gfx.drawText(self.label, 1, -1)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
    gfx.setColor(gfx.kColorBlack)
    local x, y = self.labelW, (self.height - METER_H) // 2
    gfx.drawRect(x, y, METER_W, METER_H)
    if self.shownBlink then
        gfx.fillRect(x, y, METER_W, METER_H)
    else
        gfx.fillRect(x + 1, y + 1, math.floor((METER_W - 2) * self.value), METER_H - 2)
    end
end
