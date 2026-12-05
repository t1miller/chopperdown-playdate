import 'effects'

local gfx <const> = playdate.graphics
local floor <const>, sin <const>, rand <const> = math.floor, math.sin, math.random

local FIN_SPEED <const> = 0.8
local LEAP_MIN <const>, LEAP_MAX <const> = 6 * 30, 11 * 30   -- frames between leaps
local LEAP_FRAMES <const> = 28
local LEAP_HEIGHT <const> = 15   -- snaps up just under the bridge deck

-- ------------------------------------------------------------- water

-- A body of water between x1 and x2 below `surfaceY`: dithered, with a
-- rippling surface line. Anything that falls in is fair game for sharks.
class("Water").extends(gfx.sprite)

function Water:init(x1, x2, surfaceY)
    Water.super.init(self)
    self.x1, self.x2, self.surfaceY = x1, x2, surfaceY
    self.frame = 0
    self:setCenter(0, 0)
    self:setBounds(x1, surfaceY - 2, x2 - x1, DISPLAY_HEIGHT - surfaceY + 2)
    self:setZIndex(Z.WATER)
    self:add()
end

function Water:update()
    self.frame += 1
    if self.frame % 6 == 0 then self:markDirty() end   -- the ripple moves
end

function Water:draw()
    local w, h = self.width, self.height
    gfx.setColor(gfx.kColorBlack)
    ditherBlack(0.3, gfx.image.kDitherTypeBayer4x4)
    gfx.fillRect(0, 3, w, h - 3)
    gfx.setColor(gfx.kColorBlack)
    local phase = self.frame / 6
    local py = 2
    for x = 0, w, 3 do
        local y = 2 + floor(sin(x / 7 + phase) * 1.5)
        gfx.drawLine(x - 3, py, x, y)
        py = y
    end
end

-- is (x, y) under this water?
function Water:contains(x, y)
    return x >= self.x1 and x <= self.x2 and y >= self.surfaceY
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
