import 'effects'

local gfx <const> = playdate.graphics
local floor <const>, sin <const>, rand <const> = math.floor, math.sin, math.random

-- ------------------------------------------------------------- shark

-- a big shark, side on, facing right (in the distance, so lightly shaded)
local function bigSharkImage()
    local img = gfx.image.new(64, 26, gfx.kColorClear)
    gfx.pushContext(img)
        ditherBlack(0.45)
        gfx.fillEllipseInRect(8, 7, 50, 14)               -- body
        gfx.fillTriangle(0, 1, 0, 25, 12, 14)             -- tail
        gfx.fillTriangle(26, 8, 38, 8, 34, 0)             -- dorsal fin
        gfx.fillTriangle(30, 18, 38, 18, 28, 25)          -- pectoral fin
        gfx.setColor(gfx.kColorBlack)
        gfx.drawEllipseInRect(8, 7, 50, 14)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillEllipseInRect(24, 14, 30, 5)              -- pale belly
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(49, 11, 2, 2)                        -- eye
        gfx.drawLine(46, 17, 56, 16)                      -- mouth
        for x = 47, 55, 2 do gfx.drawPixel(x, 16) end     -- teeth
        for x = 40, 44, 2 do gfx.drawLine(x, 11, x - 1, 16) end   -- gills
    gfx.popContext()
    return img
end

local BIG_SHARK <const> = bigSharkImage()

-- A shark cruising slowly across the reef behind the action, now and then.
class("ReefShark").extends(gfx.sprite)

function ReefShark:init()
    ReefShark.super.init(self, BIG_SHARK)
    self.swimming = false
    self.waitLeft = rand(4 * 30, 12 * 30)
    self.frame = 0
    self:setZIndex(Z.BIGFOOT)
    self:setVisible(false)
    self:add()
end

function ReefShark:appear()
    local camX = -gfx.getDrawOffset()
    self.dir = rand(2) == 1 and 1 or -1
    self.baseY = rand(Levels.REEF_SURFACE_Y + 25, 170)
    self.endX = self.dir > 0 and camX + DISPLAY_WIDTH + 40 or camX - 40
    self:moveTo(self.dir > 0 and camX - 40 or camX + DISPLAY_WIDTH + 40, self.baseY)
    self:setImage(BIG_SHARK, self.dir < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped)
    self.swimming = true
    self:setVisible(true)
end

function ReefShark:update()
    if not self.swimming then
        self.waitLeft -= 1
        if self.waitLeft <= 0 then self:appear() end
        return
    end
    self.frame += 1
    self:moveTo(self.x + self.dir * 1.1 * enemyTimeScale(), self.baseY + floor(sin(self.frame / 20) * 4))
    if (self.dir > 0 and self.x > self.endX) or (self.dir < 0 and self.x < self.endX) then
        self.swimming = false
        self:setVisible(false)
        self.waitLeft = rand(10 * 30, 25 * 30)
    end
end

-- -------------------------------------------------------------- vent

-- A crack in the reef that streams bubbles up to the surface.
class("BubbleVent").extends(gfx.sprite)

function BubbleVent:init(x, y)
    BubbleVent.super.init(self)
    self.waitLeft = rand(0, 30)
    self:moveTo(x, y)
    self:setSize(1, 1)
    self:setVisible(false)
    self:add()
end

function BubbleVent:update()
    self.waitLeft -= 1
    if self.waitLeft <= 0 then
        self.waitLeft = rand(12, 45)
        Effects.bubble(self.x + rand(-3, 3), self.y)
    end
end
