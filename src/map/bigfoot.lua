-- Bigfoot, strolling through the jungle in the background now and then:
-- a faint, dithered shape behind the plants. Purely for the curious.

local gfx <const> = playdate.graphics
local floor <const>, rand <const> = math.floor, math.random

local W <const>, H <const> = 22, 36
local SPEED <const> = 0.6
local FIRST_MIN <const>, FIRST_MAX <const> = 20 * 30, 40 * 30   -- frames before the first sighting
local GAP_MIN <const>, GAP_MAX <const> = 60 * 30, 90 * 30       -- frames between sightings

-- a hairy, hunched walker, facing right; `step` 1 or 2 swings the limbs
local function bigfootImage(step)
    local img = gfx.image.new(W, H, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(0.4, gfx.image.kDitherTypeBayer4x4)   -- faint: it's far away
        gfx.fillCircleAtPoint(14, 6, 5)                  -- head, pushed forward
        gfx.fillEllipseInRect(4, 8, 14, 16)              -- big shaggy body
        local swing = step == 1 and 3 or -3
        gfx.fillRect(5 + swing, 12, 4, 12)               -- back arm
        gfx.fillRect(14 - swing, 12, 4, 13)              -- front arm, long
        gfx.fillRect(6 - swing, 22, 5, 14)               -- legs
        gfx.fillRect(12 + swing, 22, 5, 14)
        gfx.setColor(gfx.kColorWhite)
        gfx.drawPixel(16, 5)                             -- glinting eye
    gfx.popContext()
    return img
end

local FRAMES <const> = {bigfootImage(1), bigfootImage(2)}

class("Bigfoot").extends(gfx.sprite)

-- groundY: the line he walks along
function Bigfoot:init(groundY)
    Bigfoot.super.init(self, FRAMES[1])
    self.groundY = groundY
    self.walking = false
    self.waitLeft = rand(FIRST_MIN, FIRST_MAX)
    self.frame = 0
    self:setCenter(0.5, 1)
    self:setZIndex(Z.BIGFOOT)
    self:setVisible(false)
    self:moveTo(-100, groundY)
    self:add()
end

-- starts a walk across the part of the level on screen
function Bigfoot:appear()
    local camX = -gfx.getDrawOffset()
    self.dir = rand(2) == 1 and 1 or -1
    local startX = self.dir > 0 and camX - W or camX + DISPLAY_WIDTH + W
    self.endX = self.dir > 0 and camX + DISPLAY_WIDTH + W or camX - W
    self:moveTo(startX, self.groundY)
    self.walking = true
    self:setVisible(true)
end

function Bigfoot:update()
    if not self.walking then
        self.waitLeft -= 1
        if self.waitLeft <= 0 then self:appear() end
        return
    end
    self.frame += 1
    self:moveBy(self.dir * SPEED, 0)
    local flip = self.dir < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped
    self:setImage(FRAMES[floor(self.frame / 14) % 2 + 1], flip)
    if (self.dir > 0 and self.x > self.endX) or (self.dir < 0 and self.x < self.endX) then
        self.walking = false
        self:setVisible(false)
        self.waitLeft = rand(GAP_MIN, GAP_MAX)
    end
end
