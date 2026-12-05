import 'effects'

local gfx <const> = playdate.graphics
local rand <const> = math.random

local LIFETIME_FRAMES <const> = 15 * 30
local FADE_FRAMES <const> = 2 * 30
local SMOKE_EVERY <const> = 9

-- What's left of a gunship that hit the ground: a smoking heap that stops
-- bullets (it counts as a wall), so you can crouch behind it for cover.
-- Burns out after 15 seconds.
class("Wreck").extends(gfx.sprite)

local IMAGE = nil

local function wreckImage()
    -- the crash frame, shrunk and flattened into a heap
    local src = Assets.imagetable("images/helicopter")[12]:scaledImage(0.42, 0.3)
    local w, h = src:getSize()
    local img = gfx.image.new(w, h + 4, gfx.kColorClear)
    gfx.pushContext(img)
        src:draw(0, 0)
        gfx.setColor(gfx.kColorBlack)
        gfx.setDitherPattern(0.5, gfx.image.kDitherTypeBayer4x4)
        gfx.fillRect(2, h - 2, w - 4, 6)   -- scorched base
    gfx.popContext()
    return img
end

-- centerX: where it hit; groundY: the ground's surface there
function Wreck:init(centerX, groundY)
    Wreck.super.init(self)
    IMAGE = IMAGE or wreckImage()
    self.tag = "wall"           -- blocks bullets and the player like scenery
    self.isWreck = true
    self.lifeLeft = LIFETIME_FRAMES
    self:setImage(IMAGE)
    self:setCenter(0.5, 1)
    self:moveTo(centerX, groundY)
    self:setCollideRect(4, 6, self.width - 8, self.height - 6)
    self:setZIndex(Z.CRATE - 1)
    self:add()

    -- (after add: only sprites in the world can overlap)
    -- landing right on the player would trap them in a wall: then it's
    -- just scenery
    for _, s in ipairs(self:overlappingSprites()) do
        if s.tag == "player" then
            self:clearCollideRect()
            self.tag = "wreck"
        end
    end
end

function Wreck:update()
    self.lifeLeft -= 1
    if self.lifeLeft % SMOKE_EVERY == 0 and self.lifeLeft > FADE_FRAMES then
        Effects.smoke(self.x + rand(-12, 12), self.y - self.height + 4, rand(3, 6))
    end
    if self.lifeLeft <= 0 then
        self:remove()
    elseif self.lifeLeft < FADE_FRAMES then
        self:setVisible(self.lifeLeft % 6 >= 3)
    end
end
