import 'ammo/bullet'
import 'ammo/projectile'
import 'ammo/spear'
import 'library/AnimatedSprite'

local gfx <const> = playdate.graphics
local cos <const>, sin <const>, rad <const>, floor <const> = math.cos, math.sin, math.rad, math.floor
local now <const> = playdate.getCurrentTimeMilliseconds

-- rotating a sprite is costly, so the angle is snapped to this many degrees
-- and the sprite is only re-rotated when the snapped angle changes
local ROTATION_STEP <const> = 2

-- The gun the player holds. It auto-aims at the helicopter and fires while
-- B is held, as fast as the gun's reloadTime allows.
class("AnimatedGun").extends(AnimatedSprite)

function AnimatedGun:init(gun)
    AnimatedGun.super.init(self, Assets.imagetable(gun.imgTable))

    self.gun = gun   -- inventory entry: a GUN_TYPE copy with its own ammo count
    -- the barrel points along the aim angle, ending at the image's edge
    self.muzzleDistance = self.imagetable[1]:getSize() / 2
    self.reloadMS = gun.reloadTime * 1000
    self.lastShotMS = nil
    self.triggerHeld = false
    self.angle = 270
    self.shownAngle = nil
    self.flipped = false
    self.targetX, self.targetY = 0, 0

    self:addState("fire", nil, nil, {frames = gun.framesNormal, loop = false, nextAnimation = "reloading"})
    self:addState("fire_flipped", nil, nil, {frames = gun.framesFlipped, loop = false, nextAnimation = "reloading_flipped"})
    self:addState("ready", gun.framesIdleReloaded, gun.framesIdleReloaded)
    self:addState("ready_flipped", gun.framesIdleReloadedFlipped, gun.framesIdleReloadedFlipped)
    self:addState("reloading", gun.framesIdleNotReloaded, gun.framesIdleNotReloaded)
    self:addState("reloading_flipped", gun.framesIdleNotReloadedFlipped, gun.framesIdleNotReloadedFlipped)
    self:setZIndex(Z.GUN)
    self:showPose("ready")
end

-- pose is "fire", "ready" or "reloading"; picks the variant facing the right way
function AnimatedGun:showPose(pose)
    self.pose = pose
    self:changeState(self.flipped and pose .. "_flipped" or pose, true)
end

-- Called every frame by Game with the player's feet and the helicopter's
-- top-left corner.
function AnimatedGun:track(playerX, playerY, heliX, heliY)
    self.targetX, self.targetY = heliX + HELICOPTER_WIDTH / 2, heliY
    local gun = self.gun
    self:moveTo(
        playerX + gun.xOffsetFixed + gun.xOffset * cos(rad(self.angle)),
        playerY + gun.yOffsetFixed + gun.yOffset * sin(rad(self.angle))
    )
end

function AnimatedGun:update()
    self.angle = angleTo(self.x, self.y, self.targetX, self.targetY)

    -- face left when aiming into the left half of the circle
    local flipped = self.angle > 90 and self.angle < 270
    if flipped ~= self.flipped then
        self.flipped = flipped
        self:showPose(self:canFire() and "ready" or "reloading")
    end

    local snapped = floor(self.angle / ROTATION_STEP + 0.5) * ROTATION_STEP
    if snapped ~= self.shownAngle then
        self.shownAngle = snapped
        self:setRotation(snapped)
    end

    if self.triggerHeld and self:canFire() then
        self:fire()
    elseif self.pose ~= "ready" and not self.triggerHeld and self:canFire() then
        self:showPose("ready")
    end

    -- idle poses are a single still frame; only the firing pose animates
    if self.pose == "fire" then
        self:updateAnimation()
    end
end

-- where shots come out: the barrel tip, rotated with the gun
function AnimatedGun:muzzle()
    local a = rad(self.angle)
    return self.x + self.muzzleDistance * cos(a), self.y + self.muzzleDistance * sin(a)
end

function AnimatedGun:setTriggerHeld(held)
    self.triggerHeld = held
end

function AnimatedGun:canFire()
    return not self.lastShotMS or now() - self.lastShotMS >= self.reloadMS
end

-- Called when the last round is fired; Game swaps to the next gun.
function AnimatedGun:setOutOfAmmoCallback(callback)
    self.onOutOfAmmo = callback
end

function AnimatedGun:fire()
    -- while the trigger is held, schedule from the previous shot so the
    -- fire rate doesn't drift down to the frame rate
    local t = now()
    if self.lastShotMS and t - self.lastShotMS < self.reloadMS * 2 then
        self.lastShotMS += self.reloadMS
    else
        self.lastShotMS = t
    end

    self:showPose("fire")
    local mx, my = self:muzzle()
    self:spawnShot(mx, my, self.angle)
    Sfx.gun(self.gun.sound)

    local gun = self.gun
    if not gun.infinite and not PERKS.INFINITE_AMMO:isActive() then
        gun.ammo -= 1
        if gun.ammo <= 0 and self.onOutOfAmmo then
            self.onOutOfAmmo()
        end
    end
end

function AnimatedGun:spawnShot(x, y, angle)
    local kind = self.gun.fire
    local ammo = AMMO_TYPE[self.gun.ammoType]

    if kind == "single" then
        Bullet(x, y, angle, ammo)
    elseif kind == "dual" then
        -- two barrels side by side
        local sx, sy = -sin(rad(angle)) * 2, cos(rad(angle)) * 2
        Bullet(x + sx, y + sy, angle, ammo)
        Bullet(x - sx, y - sy, angle, ammo)
    elseif kind == "spread" then
        for i = 1, ammo.pelletsPerShot do
            Bullet(x, y, angle - 25 + i * 4, ammo)
        end
    elseif kind == "rail" then
        local beam = Projectile(x, y, angle, ammo.PROJECTILE)
        Bullet(x, y, angle, ammo.BULLET, function() beam:destroy() end)
    elseif kind == "spear" then
        Spear(self, x, y, angle, ammo)
    else
        Projectile(x, y, angle, ammo)
    end
end

-- 0 when ready to fire, otherwise percent of the reload completed
function AnimatedGun:getReloadProgress()
    if self:canFire() then
        return 0
    end
    return (now() - self.lastShotMS) / self.reloadMS * 100
end
