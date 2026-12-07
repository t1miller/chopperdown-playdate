-- The moon's critters and nursery-rhyme easter eggs: the moon rabbit
-- hopping about (big floaty hops), a little rover robot trundling up and
-- down and beeping, now and then the cow jumping over the moon in the sky
-- (the Earth, here), and the dish running away with the spoon.

import 'effects'

local gfx <const> = playdate.graphics
local rand <const>, floor <const>, abs <const> = math.random, math.floor, math.abs

-- ---------------------------------------------------------------- rabbit

local function rabbitImage(up)
    local img = gfx.image.new(16, 14, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillEllipseInRect(2, 6, 10, 7)                 -- body
        gfx.fillEllipseInRect(9, 3, 6, 5)                  -- head
        gfx.setColor(gfx.kColorBlack)
        gfx.drawEllipseInRect(2, 6, 10, 7)
        gfx.drawEllipseInRect(9, 3, 6, 5)
        gfx.drawLine(10, 3, 9, 0)                          -- ears
        gfx.drawLine(12, 3, 13, 0)
        gfx.drawPixel(13, 5)
        if up then gfx.drawLine(3, 12, 0, 13) else gfx.drawLine(4, 13, 7, 13) end   -- back legs
    gfx.popContext()
    return img
end
local RABBIT <const> = {rabbitImage(false), rabbitImage(true)}

-- The moon rabbit, hopping between x1 and x2 in big slow hops.
class("MoonRabbit").extends(gfx.sprite)

function MoonRabbit:init(x1, x2, map)
    MoonRabbit.super.init(self, RABBIT[1])
    self.x1, self.x2, self.map = x1, x2, map
    self.dir = 1
    self.t, self.wait = 0, rand(20, 60)
    self.groundX = rand(x1, x2)
    self:setCenter(0.5, 1)
    self:moveTo(self.groundX, map:groundY(self.groundX))
    self:setZIndex(Z.MAP + 1)
    self:add()
end

local HOP <const> = 36   -- frames a hop takes

function MoonRabbit:update()
    if self.wait > 0 then
        self.wait -= 1
        if self.wait == 0 then
            self.t = 0
            if rand(3) == 1 then self.dir = -self.dir end
            local to = self.groundX + self.dir * 40
            if to < self.x1 or to > self.x2 then self.dir = -self.dir end
            self.fromX = self.groundX
            self.toX = self.groundX + self.dir * 40
            self:setImage(RABBIT[2], self.dir < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped)
        end
        return
    end
    self.t += 1
    local f = self.t / HOP
    local x = self.fromX + (self.toX - self.fromX) * f
    local y = self.map:groundY(x) - 30 * 4 * f * (1 - f)
    self:moveTo(x, y)
    if self.t >= HOP then
        self.groundX = self.toX
        self.wait = rand(15, 60)
        self:setImage(RABBIT[1], self.dir < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped)
        Effects.smoke(x, self.map:groundY(x) - 2, 2, 2)    -- a puff of dust
    end
end

-- ---------------------------------------------------------------- rover

local function roverImage(frame)
    local img = gfx.image.new(26, 18, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(4, 6, 18, 6)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawRect(4, 6, 18, 6)
        gfx.drawLine(16, 6, 18, 1)                         -- mast
        gfx.fillRect(16, 0, 5, 3)                          -- camera head
        gfx.setColor(gfx.kColorWhite)
        gfx.drawPixel(19, 1)
        gfx.setColor(gfx.kColorBlack)
        for i, wx in ipairs({6, 13, 20}) do                -- six wheels (three a side)
            gfx.fillCircleAtPoint(wx, 14, 3)
            gfx.setColor(gfx.kColorWhite)
            gfx.drawPixel(wx + ((frame + i) % 2), 14)
            gfx.setColor(gfx.kColorBlack)
        end
        gfx.drawLine(4, 8, 0, 5)                           -- solar panel arm
        gfx.drawRect(0, 2, 5, 3)
    gfx.popContext()
    return img
end
local ROVER <const> = {roverImage(0), roverImage(1)}

-- A little rover robot trundling back and forth, stopping to look about
-- and beep.
class("Rover").extends(gfx.sprite)

function Rover:init(x1, x2, map)
    Rover.super.init(self, ROVER[1])
    self.x1, self.x2, self.map = x1, x2, map
    self.dir = 1
    self.frame, self.pause = 0, 0
    self:setCenter(0.5, 1)
    local x = rand(x1, x2)
    self:moveTo(x, map:groundY(x))
    self:setZIndex(Z.MAP + 1)
    self:add()
end

function Rover:update()
    self.frame += 1
    if self.pause > 0 then
        self.pause -= 1
        return
    end
    local x = self.x + self.dir * 0.4
    if x < self.x1 or x > self.x2 then
        self.dir = -self.dir
        return
    end
    self:moveTo(x, self.map:groundY(x))
    self:setImage(ROVER[floor(self.frame / 6) % 2 + 1], self.dir < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped)
    if rand(300) == 1 then
        self.pause = 45
        local p = Player.current
        if p and abs(p.position.x - self.x) < 220 then Popup(self.x, self.y - 26, {"BEEP BOOP"}) end
    end
end

-- ---------------------------------------------------------------- the cow

local function cowImage()
    local img = gfx.image.new(24, 14, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillEllipseInRect(2, 3, 16, 8)
        gfx.fillEllipseInRect(16, 1, 7, 6)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawEllipseInRect(2, 3, 16, 8)
        gfx.drawEllipseInRect(16, 1, 7, 6)
        gfx.fillEllipseInRect(6, 4, 4, 3)                  -- patches
        gfx.fillEllipseInRect(11, 7, 3, 2)
        gfx.drawLine(4, 9, 1, 13)                          -- legs, stretched out mid-leap
        gfx.drawLine(7, 10, 5, 13)
        gfx.drawLine(15, 9, 19, 13)
        gfx.drawLine(13, 10, 16, 13)
        gfx.drawLine(17, 1, 16, -1)                        -- horn
        gfx.drawPixel(20, 3)
    gfx.popContext()
    return img
end
local COW <const> = cowImage()

-- Every so often the cow jumps over the moon (the Earth, from here), in a
-- big arc across the sky. Screen-fixed, behind the level.
class("CowJump").extends(gfx.sprite)

function CowJump:init()
    CowJump.super.init(self, COW)
    self:setIgnoresDrawOffset(true)
    self:setZIndex(Z.BACKGROUND + 1)
    self:setVisible(false)
    self.waitLeft = rand(30 * 8, 30 * 16)
    self.t = 0
    self:add()
end

local LEAP <const> = 30 * 4

function CowJump:update()
    if not self:isVisible() then
        self.waitLeft -= 1
        if self.waitLeft <= 0 then self:jump() end
        return
    end
    self.t += 1
    local f = self.t / LEAP
    self:moveTo(-20 + f * (DISPLAY_WIDTH + 40), 110 - 90 * 4 * f * (1 - f))
    if self.t >= LEAP then
        self:setVisible(false)
        self.waitLeft = rand(30 * 20, 30 * 40)
    end
end

function CowJump:jump()
    self.t = 0
    self:setVisible(true)
    self:moveTo(-20, 110)
end

-- ---------------------------------------------------------------- dish and spoon

local function dishImage(frame)
    local img = gfx.image.new(34, 16, gfx.kColorClear)
    gfx.pushContext(img)
        -- the dish, legs going
        gfx.setColor(gfx.kColorWhite)
        gfx.fillEllipseInRect(0, 2, 16, 8)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawEllipseInRect(0, 2, 16, 8)
        gfx.drawEllipseInRect(4, 4, 8, 4)
        gfx.drawLine(5, 9, 4 + frame * 3, 15)
        gfx.drawLine(11, 9, 12 - frame * 3, 15)
        -- the spoon, hand in hand with it, running too
        gfx.drawLine(14, 6, 20, 7)                         -- holding hands
        gfx.setColor(gfx.kColorWhite)
        gfx.fillEllipseInRect(20, 0, 7, 9)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawEllipseInRect(20, 0, 7, 9)
        gfx.drawLine(23, 9, 23, 12)
        gfx.drawLine(23, 12, 21 + frame * 3, 15)
        gfx.drawLine(23, 12, 25 - frame * 3, 15)
        gfx.drawPixel(22, 3)
        gfx.drawPixel(25, 3)
    gfx.popContext()
    return img
end
local DISH <const> = {dishImage(0), dishImage(1)}

-- Now and then the dish runs away with the spoon, across the ground in
-- front of you.
class("DishAndSpoon").extends(gfx.sprite)

function DishAndSpoon:init(map)
    DishAndSpoon.super.init(self, DISH[1])
    self.map = map
    self:setCenter(0.5, 1)
    self:setZIndex(Z.MAP + 1)
    self:setVisible(false)
    self.waitLeft = rand(30 * 12, 30 * 25)
    self.frame = 0
    self:add()
end

function DishAndSpoon:update()
    if not self:isVisible() then
        self.waitLeft -= 1
        if self.waitLeft <= 0 then
            local camX = -gfx.getDrawOffset()
            self.dir = rand(2) == 1 and 1 or -1
            local x = self.dir > 0 and camX - 20 or camX + DISPLAY_WIDTH + 20
            self:moveTo(x, self.map:groundY(x))
            self:setVisible(true)
        end
        return
    end
    self.frame += 1
    local x = self.x + self.dir * 2.2
    self:moveTo(x, self.map:groundY(x))
    self:setImage(DISH[floor(self.frame / 4) % 2 + 1], self.dir < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped)
    local camX = -gfx.getDrawOffset()
    if x < camX - 60 or x > camX + DISPLAY_WIDTH + 60 or x < 0 or x > WORLD_MAX_X then
        self:setVisible(false)
        self.waitLeft = rand(30 * 30, 30 * 60)
    end
end
