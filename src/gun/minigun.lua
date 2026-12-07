import 'ammo/bullet'
import 'library/AnimatedSprite'

local cos <const>, sin <const>, rad <const>, floor <const> = math.cos, math.sin, math.rad, math.floor

local ROTATION_STEP <const> = 4   -- (re-rotated only when the snapped angle changes: AnimatedSprite:setTurn)
local FRAME_MS <const> = 1000 / 30
-- barrel tip relative to the image center, before rotation (from the art:
-- the 60x40 cell's barrel ends at x=52, y=15)
local MUZZLE_FORWARD <const>, MUZZLE_SIDE <const> = 22, -5
local BARREL_X <const>, BARREL_Y <const> = 10, 5

-- where the gun hangs under a full-size helicopter, from its top-left
local MOUNT <const> = {
    left = {x = 40, y = 60},
    right = {x = 95, y = 60},
    leftTilted = {x = 50, y = 67},    -- nose-up while flying away
    rightTilted = {x = 85, y = 67},
}

-- The helicopter's gun. By default it aims at its target (the player) and
-- fires on the interval set by the difficulty. Attack patterns can fix its
-- angle (strafing), change the fire rate, or fire single shots (sniper).
-- `scale` shrinks it for smaller helicopters; `mount` (like MOUNT) puts it
-- somewhere else on whatever carries it (a boat's bow).
class("MiniGun").extends(AnimatedSprite)

function MiniGun:init(fireIntervalMS, ammo, scale, mount)
    self.scale = scale or 1
    self.mount = mount or MOUNT
    MiniGun.super.init(self, Assets.scaledImagetable("images/guns/minigun", self.scale))

    self.baseIntervalFrames = fireIntervalMS / FRAME_MS
    self.fireIntervalFrames = self.baseIntervalFrames
    self.ammo = ammo
    self.shooting = false
    self.sinceShot = 0
    self.angle = 90
    self.fixedAngle = nil
    self.shownAngle = nil
    self.paused = false   -- set by the helicopter while it's stunned

    self:addState("shoot", nil, nil, {frames = {1,1,1,2,2,2,3,3,3,4,4,4,5,5,5,6,6,6}, loop = true})
    self:addState("hit", nil, nil, {frames = {7,7,7}, loop = false, nextAnimation = "shoot"})
    self:setZIndex(Z.GUN)
    self:changeState("shoot", true)
end

function MiniGun:startShooting(intervalFrames)
    self.shooting = true
    self.sinceShot = 0
    self.fireIntervalFrames = intervalFrames or self.baseIntervalFrames
end

function MiniGun:stopShooting()
    self.shooting = false
end

-- nil = aim at the target; otherwise always point this way
function MiniGun:setFixedAngle(angle)
    self.fixedAngle = angle
end

function MiniGun:flashHit()
    self:changeState("hit", true)
end

-- heliX/heliY: helicopter's top-left corner; (targetX, targetY): what to aim at
function MiniGun:track(heliX, heliY, facingLeft, tilted, targetX, targetY)
    local mount
    local mounts = self.mount
    if facingLeft then
        mount = tilted and mounts.leftTilted or mounts.left
    else
        mount = tilted and mounts.rightTilted or mounts.right
    end
    local s = self.scale
    self:moveTo(
        heliX + mount.x * s + BARREL_X * s * cos(rad(self.angle)),
        heliY + mount.y * s + BARREL_Y * s * sin(rad(self.angle))
    )

    self.angle = self.fixedAngle or angleTo(self.x, self.y, targetX, targetY)
    local snapped = floor(self.angle / ROTATION_STEP + 0.5) * ROTATION_STEP
    if snapped ~= self.shownAngle then
        self.shownAngle = snapped
        self:setTurn(snapped)
    end
end

-- where bullets come out: the barrel tip, rotated with the gun
function MiniGun:muzzle()
    local a = rad(self.angle)
    local c, s = cos(a), sin(a)
    local f, side = MUZZLE_FORWARD * self.scale, MUZZLE_SIDE * self.scale
    return self.x + f * c - side * s, self.y + f * s + side * c
end

-- one shot now with the given ammo (the sniper's heavy round)
function MiniGun:fireOnce(ammo)
    local mx, my = self:muzzle()
    Bullet(mx, my, self.angle, ammo or self.ammo)
    Sfx.enemyGun()
end

function MiniGun:update()
    -- counted in frames so slow-mo slows the fire rate too
    if self.paused then return end   -- helicopter stunned
    if self.shooting then
        self.sinceShot += enemyTimeScale()
        if self.sinceShot >= self.fireIntervalFrames then
            self.sinceShot -= self.fireIntervalFrames
            self:fireOnce()
        end
    end
    updateEnemyAnimation(self)
end
