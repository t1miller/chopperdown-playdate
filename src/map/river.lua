import 'effects'

local gfx <const> = playdate.graphics
local floor <const>, sin <const>, rand <const> = math.floor, math.sin, math.random

local FIN_SPEED <const> = 0.8
local LEAP_MIN <const>, LEAP_MAX <const> = 6 * 30, 11 * 30   -- frames between leaps
local LEAP_FRAMES <const> = 28
local LEAP_HEIGHT <const> = 7    -- (the water's right up under the bridge deck)

-- ------------------------------------------------------------- water

local RIPPLE_FRAMES <const> = 8
local RIPPLE_TICKS <const> = 6      -- updates per step of the ripple

-- the water's look, a frame of its rippling surface at a time (drawn once:
-- redrawing it whenever something moved in front of it was slow)
local rippleCache = {}
local function rippleImages(w, h, front)
    local key = w .. "x" .. h .. (front and "f" or "")
    if rippleCache[key] then return rippleCache[key] end
    local frames = {}
    for f = 1, RIPPLE_FRAMES do
        local img = gfx.image.new(w, h, gfx.kColorClear)
        gfx.pushContext(img)
            gfx.setColor(gfx.kColorBlack)
            ditherBlack(front and 0.15 or 0.3, gfx.image.kDitherTypeBayer4x4)
            gfx.fillRect(0, 3, w, h - 3)
            gfx.setColor(gfx.kColorBlack)
            local phase = (f - 1) * 2 * math.pi / RIPPLE_FRAMES
            local py = 2
            for x = 0, w + 3, 3 do
                local y = 2 + floor(sin(x / 7 + phase) * 1.5)
                gfx.drawLine(x - 3, py, x, y)
                py = y
            end
        gfx.popContext()
        frames[f] = img
    end
    rippleCache[key] = frames
    return frames
end

-- A body of water between x1 and x2 below `surfaceY`: dithered, with a
-- rippling surface line. Anything that falls in is fair game for sharks.
-- `front`: a shallow pool you wade through, drawn over you (lighter, so
-- you show through it).
class("Water").extends(gfx.sprite)

function Water:init(x1, x2, surfaceY, front)
    Water.super.init(self)
    self.x1, self.x2, self.surfaceY = x1, x2, surfaceY
    self.front = front
    self.frame = 0
    self:setCenter(0, 0)
    self.images = rippleImages(x2 - x1, DISPLAY_HEIGHT - surfaceY + 2, front)
    self:setImage(self.images[1])
    self:moveTo(x1, surfaceY - 2)
    self:setZIndex(front and Z.PLAYER + 5 or Z.WATER)
    self:add()
end

function Water:update()
    self.frame += 1
    if self.frame % RIPPLE_TICKS == 0 then   -- the ripple moves
        self.images = self.images or rippleImages(self.width, self.height, self.front)
        self:setImage(self.images[(self.frame // RIPPLE_TICKS) % RIPPLE_FRAMES + 1])
    end
end

-- is (x, y) under this water?
function Water:contains(x, y)
    return x >= self.x1 and x <= self.x2 and y >= self.surfaceY
end

-- ------------------------------------------------------------- waterfall

local CASCADE_W <const> = 14
local CASCADE_FRAMES <const> = 4
local CASCADE_TICKS <const> = 3      -- updates per frame of falling water

-- frames of falling water `h` px tall: streaks stepping down, half
-- see-through (you can just make out who's behind it), spray at the foot
local function cascadeImages(h)
    local frames = {}
    for f = 1, CASCADE_FRAMES do
        local img = gfx.image.new(CASCADE_W + 12, h + 10, gfx.kColorClear)
        gfx.pushContext(img)
            -- the lip it spills over
            gfx.setColor(gfx.kColorWhite)
            gfx.fillEllipseInRect(4, 0, CASCADE_W + 4, 6)
            gfx.setColor(gfx.kColorWhite)
            gfx.setDitherPattern(0.5, gfx.image.kDitherTypeBayer2x2)
            gfx.fillRect(6, 3, CASCADE_W, h - 3)
            gfx.setColor(gfx.kColorBlack)
            for i, lane in ipairs({1, 4, 7, 10, 13}) do
                local phase = (f * 4 + i * 5) % 12
                for y = phase - 12 + 3, h, 12 do
                    gfx.drawLine(6 + lane, math.max(y, 3), 6 + lane, math.min(y + 6, h - 1))
                end
            end
            gfx.drawLine(5, 3, 5, h)                         -- its edges
            gfx.drawLine(6 + CASCADE_W, 3, 6 + CASCADE_W, h)
            -- spray, puffing in and out
            local puff = f % 2
            gfx.setColor(gfx.kColorWhite)
            gfx.fillEllipseInRect(0, h - 5 - puff, CASCADE_W + 12, 10 + puff)
            gfx.setColor(gfx.kColorBlack)
            ditherBlack(0.5)
            gfx.drawEllipseInRect(0, h - 5 - puff, CASCADE_W + 12, 10 + puff)
        gfx.popContext()
        frames[f] = img
    end
    return frames
end

-- A waterfall in the level, from (x, top) down to `bottom`, in front of
-- everything (step behind it and the spray hides you).
class("Cascade").extends(gfx.sprite)

function Cascade:init(x, top, bottom)
    Cascade.super.init(self)
    self.images = cascadeImages(bottom - top)
    self.tick = 0
    self.x1, self.x2 = x, x + CASCADE_W
    self:setCenter(0, 0)
    self:setImage(self.images[1])
    self:moveTo(x - 6, top)
    self:setZIndex(Z.PLAYER + 6)
    self:add()
end

function Cascade:update()
    self.tick += 1
    local frame = floor(self.tick / CASCADE_TICKS) % CASCADE_FRAMES + 1
    if self:getImage() ~= self.images[frame] then self:setImage(self.images[frame]) end
end

-- is x behind the falling water?
function Cascade:covers(x)
    return x >= self.x1 and x <= self.x2
end

-- ------------------------------------------------------------- shark

local function finImage()
    local img = gfx.image.new(9, 8, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillTriangle(0, 7, 8, 7, 6, 0)
        gfx.setColor(gfx.kColorWhite)
        gfx.drawLine(2, 6, 6, 2)               -- a highlight on the fin
    gfx.popContext()
    return img
end

-- a whole shark, leaping (facing right)
local function sharkImage()
    local img = gfx.image.new(28, 13, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillEllipseInRect(3, 3, 22, 8)     -- body
        gfx.fillTriangle(0, 1, 0, 12, 6, 7)    -- tail
        gfx.fillTriangle(12, 4, 17, 4, 15, 0)  -- dorsal fin
        gfx.setColor(gfx.kColorWhite)
        gfx.fillEllipseInRect(9, 7, 14, 3)     -- pale belly
        gfx.drawPixel(21, 5)                   -- eye
        gfx.setColor(gfx.kColorBlack)
        gfx.drawLine(19, 9, 24, 8)             -- mouth
        gfx.drawPixel(20, 8)                   -- teeth
        gfx.drawPixel(22, 8)
    gfx.popContext()
    return img
end

local FIN <const> = finImage()
local SHARK <const> = sharkImage()

-- A shark circling in the water: a fin cutting along the surface, and now
-- and then a leap out of the water with a splash.
class("Shark").extends(gfx.sprite)

function Shark:init(water)
    Shark.super.init(self, FIN)
    self.water = water
    self.dir = rand(2) == 1 and 1 or -1
    self.leapLeft = rand(LEAP_MIN, LEAP_MAX)
    self.leapFrame = nil
    self:setCenter(0.5, 1)
    self:setZIndex(Z.WATER + 1)   -- behind the bridge and banks
    self:moveTo(rand(water.x1 + 15, water.x2 - 15), water.surfaceY + 3)
    self:add()
end

function Shark:isLeaping()
    return self.leapFrame ~= nil
end

function Shark:update()
    local w = self.water
    local scale = enemyTimeScale()
    if self.leapFrame then
        -- an arc out of the water and back in
        self.leapFrame += scale
        local t = self.leapFrame / LEAP_FRAMES
        local y = w.surfaceY + 4 - floor(sin(t * math.pi) * LEAP_HEIGHT)
        self:moveTo(self.x + self.dir * 1.6 * scale, y)
        self:setRotation((t - 0.5) * 70 * self.dir)
        if t >= 1 then
            self.leapFrame = nil
            self:setImage(FIN, self.dir < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped)
            self:setRotation(0)
            Effects.splash(self.x, w.surfaceY)
        end
        return
    end
    self:moveBy(self.dir * FIN_SPEED * scale, 0)
    if self.x < w.x1 + 12 or self.x > w.x2 - 12 then self.dir = -self.dir end
    self:setImage(FIN, self.dir < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped)
    self.leapLeft -= scale
    if self.leapLeft <= 0 then self:leap() end
end

function Shark:leap()
    self.leapLeft = rand(LEAP_MIN, LEAP_MAX)
    self.leapFrame = 0
    self:setImage(SHARK, self.dir < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped)
    Effects.splash(self.x, self.water.surfaceY)
end
