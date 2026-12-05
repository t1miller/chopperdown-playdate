import 'library/AnimatedSprite'
import 'effects'

local gfx <const> = playdate.graphics
local cos <const>, sin <const>, rad <const> = math.cos, math.sin, math.rad

-- An animated shot (rocket, grenade, bomb, rail beam) whose speed follows an
-- easing curve defined in AMMO_TYPE. (x, y) is the gun's muzzle: the shot
-- starts with its back end there.
class("Projectile").extends(AnimatedSprite)

function Projectile:init(x, y, angle, ammo)
    Projectile.super.init(self, ammo.imgTable)   -- AnimatedSprite adds itself

    self.ammo = ammo
    self.cosA, self.sinA = cos(rad(angle)), sin(rad(angle))

    -- value = speed in pixels/frame; it holds the end value once finished
    self.speedTimer = playdate.frameTimer.new(
        ammo.easingFunctionFrameDuration,
        ammo.easingFunctionStartValue,
        ammo.easingFunctionEndValue,
        ammo.easingFunctionType
    )

    if ammo.timeToKill then
        self.killTimer = playdate.timer.performAfterDelay(ammo.timeToKill * 1000, function()
            self:destroy()
        end)
    end

    local width, height = ammo.imgTable[1]:getSize()
    self:addState("run", 1, 6, {frames = ammo.frames, loop = true})
    self:setZIndex(Z.PROJECTILE)
    self:setRotation(angle)
    self:moveTo(x + width / 2 * self.cosA, y + width / 2 * self.sinA)
    self:changeState("run", true)

    if ammo.useCollideRect then
        self:setCollideRect(0, 0, width, height)
    end
end

function Projectile:update()
    local speed = self.speedTimer.value
    local nx, ny = self.x + speed * self.cosA, self.y + speed * self.sinA

    if not self.ammo.useCollideRect then
        self:moveTo(nx, ny)
    else
        local _, _, collisions, count = self:moveWithCollisions(nx, ny)
        for i = 1, count do
            local other = collisions[i].other
            local tag = other.tag
            if tag == "helicopter" or tag == "soldier" or tag == "bosspart" then
                if other:hit(self) then
                    self:explode()
                    return
                end
            elseif tag == "wall" or tag == "boss" then
                self:explode()
                return
            end
        end
        if isOutOfWorld(self.x, self.y) then
            self:destroy()
            return
        end
    end

    self:updateAnimation()
end

-- blows up where it is (rockets, grenades, bombs)
function Projectile:explode()
    local size = self.ammo.blastSize
    if size then
        size *= 1 + (self.charge or 0) * 0.5   -- a charged a-bomb blasts wider
        Effects.blast(self.x, self.y, size)
        if size >= 30 then Sfx.explosion() else Sfx.smallBlast() end
    end
    if self.ammo.terrainRadius and Map.current then
        Map.current:blast(self.x, self.y, self.ammo.terrainRadius)
    end
    self:destroy()
end

function Projectile:destroy()
    if self.destroyed then return end
    self.destroyed = true
    self.speedTimer:remove()
    if self.killTimer then
        self.killTimer:remove()
    end
    self:remove()
end

function Projectile:collisionResponse()
    return gfx.sprite.kCollisionTypeOverlap
end
