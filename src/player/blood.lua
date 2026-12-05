local gfx <const> = playdate.graphics

local LIFETIME_FRAMES <const> = 7

-- A small splatter that drifts for a few frames when the player is hit.
class("Blood").extends(gfx.sprite)

function Blood:init(x, y)
    Blood.super.init(self)
    self.tag = "blood"
    self.frameCount = 0
    self:setCenter(0, 0)
    self:setSize(15, 15)
    self:setZIndex(Z.BLOOD)
    self:moveTo(x, y - 15)
    self:add()
end

function Blood:update()
    self:moveBy(1, 1)
    self.frameCount += 1
    if self.frameCount >= LIFETIME_FRAMES then
        self:remove()
    end
end

function Blood:draw()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 1, 1)
    gfx.fillRect(2, 2, 1, 1)
    gfx.fillRect(4, 4, 2, 2)
    gfx.fillRect(6, 5, 2, 2)
    gfx.fillRect(9, 0, 1, 1)
    gfx.fillRect(8, 1, 2, 2)
end
