import 'effects'
import 'perk_types'

local gfx <const> = playdate.graphics
local cos <const>, sin <const>, rad <const> = math.cos, math.sin, math.rad

-- A small square that flies in a straight line. Used by both the player's
-- guns and the helicopter's minigun (ammo.isPlayerShooting tells them apart).
-- Spawned at the gun's muzzle.
class("Bullet").extends(gfx.sprite)

function Bullet:init(x, y, angle, ammo, onRemoved)
    Bullet.super.init(self)

    self.tag = "bullet"
    self.ammo = ammo
    self.onRemoved = onRemoved
    self.damageScale = 1   -- set by the gun: charged rail shots hit harder
    self.dx = ammo.speed * cos(rad(angle))
    self.dy = ammo.speed * sin(rad(angle))

    local w, h = ammo.width or 3, ammo.height or 3
    self:setSize(w, h)
    self:setCollideRect(0, 0, w, h)
    self:setZIndex(Z.PROJECTILE)
    self:moveTo(x, y)
    self:add()
end

function Bullet:isPlayerShooting()
    return self.ammo.isPlayerShooting
end

-- removes the bullet; with `hit`, leaves an impact puff where it stopped
function Bullet:destroy(hit)
    if hit then
        Effects.impact(self.x, self.y)
    end
    if self.onRemoved then
        self.onRemoved()
        self.onRemoved = nil
    end
    self:remove()
end

function Bullet:update()
    local playerShot = self.ammo.isPlayerShooting
    -- enemy bullets slow down during slow-mo, including ones already flying
    local scale = playerShot and 1 or enemyTimeScale()
    local _, _, collisions, count = self:moveWithCollisions(self.x + self.dx * scale, self.y + self.dy * scale)

    for i = 1, count do
        local other = collisions[i].other
        local tag = other.tag
        if tag == "wall" then
            self:destroy(true)
            return
        elseif playerShot and (tag == "helicopter" or tag == "soldier" or tag == "bosspart" or tag == "jeep" or tag == "gunner") then
            if other:hit(self) then
                self:destroy(true)
                return
            end
        elseif playerShot and tag == "boss" then
            self:destroy(true)   -- bounces off the armoured hull
            return
        elseif not playerShot and tag == "player" then
            other:hit(self)
            self:destroy(true)
            return
        elseif not playerShot and tag == "crate" and other.landed then
            other:shatter()   -- helicopters shoot the loot
            self:destroy(true)
            return
        end
    end

    if isOutOfWorld(self.x, self.y) then
        self:destroy(false)
    end
end

function Bullet:draw()
    gfx.setColor(self.ammo.color or gfx.kColorBlack)
    gfx.fillRect(0, 0, self.width, self.height)
end

function Bullet:collisionResponse()
    return gfx.sprite.kCollisionTypeOverlap
end
