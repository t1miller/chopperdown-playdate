import 'ammo/bullet'
import 'library/AnimatedSprite'

local cos <const>, sin <const>, rad <const>, floor <const> = math.cos, math.sin, math.rad, math.floor

local ROTATION_STEP <const> = 2
local FRAME_MS <const> = 1000 / 30
-- barrel tip relative to the image center, before rotation (from the art:
-- the 60x40 cell's barrel ends at x=52, y=15)
local MUZZLE_FORWARD <const>, MUZZLE_SIDE <const> = 22, -5
local BARREL_X <const>, BARREL_Y <const> = 10, 5

-- where the gun hangs under the helicopter, relative to its top-left corner
local MOUNT <const> = {
    left = {x = 40, y = 60},
    right = {x = 95, y = 60},
    leftTilted = {x = 50, y = 67},    -- nose-up while flying away
    rightTilted = {x = 85, y = 67},
}

-- The helicopter's gun. It always aims at the player and fires on a fixed
-- interval set by the difficulty.
class("MiniGun").extends(AnimatedSprite)

function MiniGun:init(fireIntervalMS, ammo)
    MiniGun.super.init(self, Assets.imagetable("images/guns/minigun"))

    self.fireIntervalFrames = fireIntervalMS / FRAME_MS
    self.ammo = ammo
    self.shooting = false
    self.sinceShot = 0
    self.angle = 90
    self.shownAngle = nil

    self:addState("shoot", nil, nil, {frames = {1,1,1,2,2,2,3,3,3,4,4,4,5,5,5,6,6,6}, loop = true})
    self:addState("hit", nil, nil, {frames = {7,7,7}, loop = false, nextAnimation = "shoot"})
    self:setZIndex(Z.GUN)
    self:changeState("shoot", true)
end

function MiniGun:startShooting()
    self.shooting = true
    self.sinceShot = 0
end

function MiniGun:stopShooting()
    self.shooting = false
end

function MiniGun:flashHit()
    self:changeState("hit", true)
end

-- heliX/heliY: helicopter's top-left corner
function MiniGun:track(heliX, heliY, facingLeft, tilted, playerX, playerY)
    local mount
    if facingLeft then
        mount = tilted and MOUNT.leftTilted or MOUNT.left
    else
        mount = tilted and MOUNT.rightTilted or MOUNT.right
    end
    self:moveTo(
        heliX + mount.x + BARREL_X * cos(rad(self.angle)),
        heliY + mount.y + BARREL_Y * sin(rad(self.angle))
    )

    self.angle = angleTo(self.x, self.y, playerX, playerY)
    local snapped = floor(self.angle / ROTATION_STEP + 0.5) * ROTATION_STEP
    if snapped ~= self.shownAngle then
        self.shownAngle = snapped
        self:setRotation(snapped)
    end
end

-- where bullets come out: the barrel tip, rotated with the gun
function MiniGun:muzzle()
    local a = rad(self.angle)
    local c, s = cos(a), sin(a)
    return self.x + MUZZLE_FORWARD * c - MUZZLE_SIDE * s,
           self.y + MUZZLE_FORWARD * s + MUZZLE_SIDE * c
end

function MiniGun:update()
    -- counted in frames so slow-mo slows the fire rate too
    if self.paused then return end   -- helicopter stunned
    if self.shooting then
        self.sinceShot += enemyTimeScale()
        if self.sinceShot >= self.fireIntervalFrames then
            self.sinceShot -= self.fireIntervalFrames
            local mx, my = self:muzzle()
            Bullet(mx, my, self.angle, self.ammo)
            Sfx.enemyGun()
        end
    end
    updateEnemyAnimation(self)
end
