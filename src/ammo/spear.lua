import 'crank'
import 'ammo/tug'
local gfx <const> = playdate.graphics
local cos <const>, sin <const>, rad <const> = math.cos, math.sin, math.rad
local min <const>, max <const>, abs <const> = math.min, math.max, math.abs
local REEL_DEGREES <const> = 30   -- each 30 degrees of crank pulls the fall 1 frame further

-- Rope drawn from the harpoon gun to the spear. Its bounds are kept to the
-- line's bounding box so only that area is redrawn each frame.
class("SpearRope").extends(gfx.sprite)

function SpearRope:init()
    SpearRope.super.init(self)
    self:setCenter(0, 0)
    self:setZIndex(Z.PROJECTILE)
    self:add()
end

function SpearRope:connect(x1, y1, x2, y2)
    local left, top = min(x1, x2), min(y1, y2)
    self.x1, self.y1 = x1 - left, y1 - top
    self.x2, self.y2 = x2 - left, y2 - top
    self:setBounds(left, top, abs(x2 - x1) + 1, abs(y2 - y1) + 1)
    self:markDirty()
end

function SpearRope:draw()
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(1)
    gfx.drawLine(self.x1, self.y1, self.x2, self.y2)
end

-- A harpoon on a rope. If it hits the helicopter it hooks on and drags it
-- out of the sky; the rope stays attached until the helicopter explodes.
class("Spear").extends(gfx.sprite)

function Spear:init(gun, x, y, angle, ammo)
    Spear.super.init(self)

    self.gun = gun
    self.ammo = ammo
    self.dx = ammo.speed * cos(rad(angle))
    self.dy = ammo.speed * sin(rad(angle))

    self:setImage(ammo.image)
    self:setZIndex(Z.PROJECTILE)
    self:setRotation(angle)
    self:setCollideRect(0, 0, self.width, self.height)
    -- (x, y) is the muzzle: the spear starts with its tail there
    local half = ammo.image:getSize() / 2   -- self.width is the rotated box
    self:moveTo(x + half * cos(rad(angle)), y + half * sin(rad(angle)))
    self:add()

    self.rope = SpearRope()
end

function Spear:update()
    local heli = self.hookedHelicopter
    if heli then
        if heli.exploded then
            self:destroy()
            return
        end
        self:moveTo(heli.x + self.hookX, heli.y + self.hookY)
        if self.tug then
            -- still fighting on the line (tug-of-war)
            local result = self.tug:update()
            if result == "snapped" then
                self.tug = nil
                self:destroy()
                return
            elseif result ~= "tugging" then
                self.tug = nil
            end
        elseif heli.reel and Crank.change ~= 0 then
            -- crank to reel it in faster
            heli:reel(math.abs(Crank.change) / REEL_DEGREES)
        end
    else
        local _, _, collisions, count = self:moveWithCollisions(self.x + self.dx, self.y + self.dy)
        for i = 1, count do
            local other = collisions[i].other
            if other.tag == "soldier" or other.tag == "bosspart" or other.tag == "jeep" or other.tag == "gunner" then
                other:hit({ammo = {damage = 100}})   -- skewered, no hooking
            elseif other.tag == "boss" then
                self:destroy()   -- glances off the armour
                return
            elseif other.tag == "helicopter" and Tug.enabled() and other.hook and not other.hooked
                    and other.phase ~= "crash" and not other.exploded then
                -- hooked but still flying: a tug-of-war on the line
                self.hookedHelicopter = other
                self.hookX, self.hookY = self.x - other.x, self.y - other.y
                self:clearCollideRect()
                self.tug = Tug(self, other)
                break
            elseif other.tag == "helicopter" and other:takeDown("harpoon") then
                self.hookedHelicopter = other
                self.hookX, self.hookY = self.x - other.x, self.y - other.y
                self:clearCollideRect()
                break
            elseif other.tag == "wall" then
                self:destroy()
                return
            end
        end
        if isOutOfWorld(self.x, self.y) then
            self:destroy()
            return
        end
    end

    local mx, my = self.gun:muzzle()
    self.rope:connect(mx, my, self.x, self.y)
end

function Spear:destroy()
    if self.tug then
        self.tug:finish()
        self.tug.heli:unhook(true)
        self.tug = nil
    end
    self.rope:remove()
    self:remove()
end

function Spear:collisionResponse()
    return gfx.sprite.kCollisionTypeOverlap
end
