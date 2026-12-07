import 'ammo/bullet'
import 'ammo/projectile'
import 'ammo/spear'
import 'ammo/railshot'
import 'library/AnimatedSprite'
import 'crank'
import 'effects'
import 'settings'

local gfx <const> = playdate.graphics
local cos <const>, sin <const>, rad <const>, floor <const> = math.cos, math.sin, math.rad, math.floor
local now <const> = playdate.getCurrentTimeMilliseconds

-- rotating a sprite is costly, so the angle is snapped to this many degrees
-- and the sprite is only re-rotated when the snapped angle changes
local ROTATION_STEP <const> = 2
local AIM_LINE_LENGTH <const> = 130
local LOB_AIM_DROP <const> = 30        -- lobs aim this far below the target's top
local CHARGE_DEGREES <const> = 720     -- two full crank turns = full charge
local MAX_EXTRA_DAMAGE <const> = 1     -- full charge doubles the damage
-- gatling (machine gun with the crank out): the crank spins the barrels
local GATLING_HEAT <const> = 1 / 60    -- heat per frame spun too fast (2 s to jam)
local GATLING_COOL <const> = 1 / 45    -- cooling per frame otherwise
local GATLING_JAM_FRAMES <const> = 45  -- jammed this long after overheating
local GATLING_MAX_PER_FRAME <const> = 2
local GATLING_SPREAD <const> = 3       -- degrees of jitter

-- The gun the player holds. It auto-aims at the nearest enemy and fires
-- while B is held, as fast as the gun's reloadTime allows.
--
-- With the crank out, heavy weapons (gun.manualAim) aim where the crank
-- points instead, with a dotted aim line. Chargeable ones (gun.chargeable)
-- work differently: hold B to lock the aim, crank to charge, release B to
-- fire a stronger shot. With the crank docked everything auto-aims.
--
-- Gatling (Settings "gatling", guns with gatling = true): with the crank
-- out the crank spins the barrels; each Settings.gatlingDegreesPerShot of
-- turning fires a round. Spinning faster than gatlingOverheat heats it up
-- until it jams. The reload bar shows the heat. With the crank still, B
-- fires it as usual.
class("AnimatedGun").extends(AnimatedSprite)

function AnimatedGun:init(gun)
    local sheet, muzzleInset, look = gunLook(gun)
    AnimatedGun.super.init(self, Assets.imagetable(sheet))

    self.gun = gun   -- inventory entry: a GUN_TYPE copy with its own ammo count
    self.hold = look or gun   -- where it's held (xOffset etc.): the look's own, or the gun's
    self.kick = look and look.kick   -- a jolt of the screen when it fires
    -- the barrel points along the aim angle, ending at the image's edge
    -- (or muzzleInset in from it)
    self.muzzleDistance = self.imagetable[1]:getSize() / 2 - muzzleInset
    self.reloadMS = gun.reloadTime * 1000
    self.lastShotMS = nil
    self.triggerHeld = false
    self.angle = 270
    self.shownAngle = nil
    self.flipped = false
    self.targetX, self.targetY = 0, 0
    self.charging = false
    self.charge = 0
    self.heat, self.jamLeft, self.spinShots, self.spin = 0, 0, 0, 0
    self.aimLine = AimLine(Z.EFFECT)
    self.aimLine:hide()
    -- the harpoon's aimer locks on to what it would hit (Settings "harpoonAim")
    if gun.fire == "spear" and Settings.get("harpoonAim") == "lock-on" then
        self.harpoonAim = HarpoonAim()
    end

    self:addState("fire", nil, nil, {frames = gun.framesNormal, loop = false, nextAnimation = "reloading"})
    self:addState("fire_flipped", nil, nil, {frames = gun.framesFlipped, loop = false, nextAnimation = "reloading_flipped"})
    self:addState("ready", gun.framesIdleReloaded, gun.framesIdleReloaded)
    self:addState("ready_flipped", gun.framesIdleReloadedFlipped, gun.framesIdleReloadedFlipped)
    self:addState("reloading", gun.framesIdleNotReloaded, gun.framesIdleNotReloaded)
    self:addState("reloading_flipped", gun.framesIdleNotReloadedFlipped, gun.framesIdleNotReloadedFlipped)
    -- the new guns are drawn in front of the player (the old art hid behind)
    self:setZIndex(look and look.setting == "weaponLook" and Z.GUN + 1 or Z.GUN)
    self:showPose("ready")
end

-- pose is "fire", "ready" or "reloading"; picks the variant facing the right way
function AnimatedGun:showPose(pose)
    self.pose = pose
    self:changeState(self.flipped and pose .. "_flipped" or pose, true)
end

-- Called every frame by Game with the player's feet and the point to aim
-- at (the nearest helicopter).
function AnimatedGun:track(playerX, playerY, targetX, targetY)
    self.targetX, self.targetY = targetX, targetY
    local hold = self.hold
    self:moveTo(
        playerX + hold.xOffsetFixed + hold.xOffset * cos(rad(self.angle)),
        playerY + hold.yOffsetFixed + hold.yOffset * sin(rad(self.angle))
    )
end

function AnimatedGun:manualAim()
    return self.gun.manualAim and not Crank.docked
end

function AnimatedGun:chargeable()
    return self.gun.chargeable and not Crank.docked
end

function AnimatedGun:gatling()
    return self.gun.gatling and not Crank.docked and Settings.on("gatling")
end

-- the crank spins the barrels: rounds come out as fast as it turns
function AnimatedGun:updateGatling()
    local turned = math.abs(Crank.change)
    self.spin = self.spin * 0.7 + turned * 0.3   -- smoothed, so one jerk doesn't jam it
    if self.jamLeft > 0 then
        self.jamLeft -= 1
        self.heat = self.jamLeft / GATLING_JAM_FRAMES
        if self.jamLeft % 5 == 0 then Effects.smoke(self:muzzle()) end
        return
    end
    local limit = Settings.get("gatlingOverheat")
    if limit ~= "never" and self.spin > limit then
        self.heat += GATLING_HEAT
    else
        self.heat = math.max(0, self.heat - GATLING_COOL)
    end
    if self.heat >= 1 then
        self.heat, self.jamLeft, self.spinShots = 1, GATLING_JAM_FRAMES, 0
        local mx, my = self:muzzle()
        Popup(mx, my - 20, {"JAMMED!"})
        Effects.smoke(mx, my, 4, 8)
        return
    end
    if self.heat > 0.6 and self.spin > 0 and Crank.change ~= 0 and (now() // 100) % 2 == 0 then
        Effects.smoke(self:muzzle())   -- running hot
    end

    -- the crank still: B fires it as usual (so leaving the crank out never
    -- leaves you with a dead gun)
    if turned == 0 and self.spinShots < 1 then
        if self.triggerHeld and self:canFire() then self:fire() end
        return
    end
    if Settings.get("gatling") == "crank+B" and not self.triggerHeld then
        self.spinShots = 0
        return
    end
    self.spinShots = math.min(self.spinShots + turned / Settings.get("gatlingDegreesPerShot"), GATLING_MAX_PER_FRAME)
    while self.spinShots >= 1 do
        self.spinShots -= 1
        self:fire(0, (math.random() * 2 - 1) * GATLING_SPREAD)
        -- fire() schedules the next shot a reload later; the crank sets the
        -- pace here, so don't let that pile up (it'd block B when docked)
        self.lastShotMS = now()
    end
end

function AnimatedGun:update()
    if self.charging then
        self.angle = self.lockedAngle
    elseif self:manualAim() then
        self.angle = Crank.aimAngle()
    else
        local ammo = AMMO_TYPE[self.gun.ammoType]
        if ammo.gravity then
            -- lobbed shots: tilt up so the arc lands on the target's body
            -- (a little below the aim point, which is its top edge)
            self.angle = ballisticAngle(self.x, self.y, self.targetX, self.targetY + LOB_AIM_DROP, ammo.speed, ammo.gravity)
        else
            self.angle = angleTo(self.x, self.y, self.targetX, self.targetY)
        end
    end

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

    if self:manualAim() then
        local mx, my = self:muzzle()
        local a = rad(self.angle)
        if self.harpoonAim then
            -- (put away while reloading: the line's out, right where it would be)
            if self:canFire() then self.harpoonAim:aim(mx, my, self.angle) else self.harpoonAim:hide() end
        else
            self.aimLine:aim(mx, my, mx + AIM_LINE_LENGTH * cos(a), my + AIM_LINE_LENGTH * sin(a), self.charging)
        end
    else
        self.aimLine:hide()
        if self.harpoonAim then self.harpoonAim:hide() end
    end

    if self:gatling() then
        self:updateGatling()
    elseif self:chargeable() or self.charging then
        self:updateCharge()
    elseif self.triggerHeld and (self.gun.shotsPerFrame or self:canFire()) then
        -- (the car gatling: several rounds every frame, spraying, no reload)
        local spray = self.gun.spray or 0
        for _ = 1, self.gun.shotsPerFrame or 1 do
            self:fire(nil, spray > 0 and (math.random() * 2 - 1) * spray or nil)
        end
    end
    if self.pose ~= "ready" and not self.triggerHeld and not self.charging and self:canFire() then
        self:showPose("ready")
    end

    -- idle poses are a single still frame; only the firing pose animates
    if self.pose == "fire" then
        self:updateAnimation()
    end
end

-- hold B: lock the aim and start charging; crank: charge; release: fire
function AnimatedGun:updateCharge()
    if self.triggerHeld then
        if not self.charging and self:canFire() then
            self.charging = true
            self.charge = 0
            self.lockedAngle = self.angle
        elseif self.charging then
            self.charge = math.min(1, self.charge + math.abs(Crank.change) / CHARGE_DEGREES)
        end
    elseif self.charging then
        self.charging = false
        self:fire(self.charge)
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

-- charge: 0..1 from cranking (chargeable guns); scales the damage.
-- jitter: degrees added to this shot's angle (the gatling's spray)
function AnimatedGun:fire(charge, jitter)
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
    self:spawnShot(mx, my, self.angle + (jitter or 0), charge or 0)
    Sfx.gun(self.gun.sound)
    if self.kick then Effects.shake(self.kick + 2, self.kick) end

    local gun = self.gun
    if not gun.infinite and not PERKS.INFINITE_AMMO:isActive() and not Debug.infiniteAmmo then
        gun.ammo -= 1
        if gun.ammo <= 0 and self.onOutOfAmmo then
            self.onOutOfAmmo()
        end
    end
end

function AnimatedGun:spawnShot(x, y, angle, charge)
    local kind = self.gun.fire
    local ammo = AMMO_TYPE[self.gun.ammoType]
    local damageScale = 1 + (charge or 0) * MAX_EXTRA_DAMAGE

    if kind == "single" then
        Bullet(x, y, angle, ammo)
    elseif kind == "dual" then
        -- two barrels side by side, taking turns (one bullet a shot hitting
        -- twice as hard: half the sprites of firing both at once)
        self.barrel = -(self.barrel or 1)
        local side = self.barrel * 2
        Bullet(x - sin(rad(angle)) * side, y + cos(rad(angle)) * side, angle, ammo)
    elseif kind == "spread" then
        for i = 1, ammo.pelletsPerShot do
            Bullet(x, y, angle - 25 + i * 4, ammo)
        end
    elseif kind == "rail" then
        RailShot(x, y, angle, ammo, damageScale)
    elseif kind == "spear" then
        Spear(self, x, y, angle, ammo)
    else
        local shot = Projectile(x, y, angle, ammo)
        shot.damageScale, shot.charge = damageScale, charge
    end
end

-- 0 when ready to fire, otherwise percent of the reload completed (while
-- charging: how charged it is)
function AnimatedGun:getReloadProgress()
    if self:gatling() then
        return self.heat * 100   -- the gatling shows its heat instead
    end
    if self.charging then
        return math.max(self.charge * 100, 1)
    end
    if self:canFire() then
        return 0
    end
    return (now() - self.lastShotMS) / self.reloadMS * 100
end

function AnimatedGun:remove()
    self.aimLine:remove()
    if self.harpoonAim then self.harpoonAim:remove() end
    AnimatedGun.super.remove(self)
end
