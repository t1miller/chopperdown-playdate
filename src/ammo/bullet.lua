import 'effects'
import 'perk_types'
import 'settings'

local gfx <const> = playdate.graphics
local cos <const>, sin <const>, rad <const> = math.cos, math.sin, math.rad

-- the player's shots are gone once they're this far off screen (the uzi
-- fires 40 a second: left to cross the whole map, hundreds piled up)
local OFFSCREEN_MARGIN <const> = 60

-- one image per look, shared by every bullet (cheaper than drawing each)
local images = {}
local function bulletImage(w, h, rim, round, color)
    local key = w .. "x" .. h .. "r" .. rim .. (round and "o" or "s") .. tostring(color)
    local img = images[key]
    if img then return img end
    img = gfx.image.new(w, h, gfx.kColorClear)
    gfx.pushContext(img)
        if round then
            if rim > 0 then
                gfx.setColor(gfx.kColorWhite)
                gfx.fillEllipseInRect(0, 0, w, h)
            end
            gfx.setColor(color)
            gfx.fillEllipseInRect(rim, rim, w - rim * 2, h - rim * 2)
        else
            if rim > 0 then
                gfx.setColor(gfx.kColorWhite)
                gfx.fillRect(0, 0, w, h)
            end
            gfx.setColor(color)
            gfx.fillRect(rim, rim, w - rim * 2, h - rim * 2)
        end
    gfx.popContext()
    images[key] = img
    return img
end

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

    -- Settings "bullets": classic is a bare 3x3 square; outlined adds a
    -- white rim so it reads on dark scenery; big also grows the core.
    -- Settings "enemyShots": enemy bullets round, so they're told apart.
    local w, h = ammo.width or 3, ammo.height or 3
    local look = Settings.get("bullets")
    self.rim = look == "classic" and 0 or 1
    self.round = not ammo.isPlayerShooting and Settings.get("enemyShots") == "round"
    local grow = look == "big" and 1 or 0
    self:setImage(bulletImage(w + grow + self.rim * 2, h + grow + self.rim * 2, self.rim, self.round,
        ammo.color or gfx.kColorBlack))
    self:setCollideRect(self.rim, self.rim, w + grow, h + grow)   -- the core is what hits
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
    elseif playerShot then
        local camX = -gfx.getDrawOffset()
        if self.x < camX - OFFSCREEN_MARGIN or self.x > camX + DISPLAY_WIDTH + OFFSCREEN_MARGIN then
            self:destroy(false)
        end
    end
end

function Bullet:collisionResponse()
    return gfx.sprite.kCollisionTypeOverlap
end
