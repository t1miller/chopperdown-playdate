import 'library/AnimatedSprite'
import 'gun/minigun'
import 'helicopter/explosion'
import 'helicopter/pilot'
import 'difficulty'

local gfx <const> = playdate.graphics
local easing <const> = playdate.easingFunctions
local abs <const>, min <const>, rand <const> = math.abs, math.min, math.random
local FRAME_MS <const> = 1000 / 30

local HOVER_Y <const> = 0
local OFFSCREEN_Y <const> = -50
local OFFSCREEN_X_OFFSET <const> = 600     -- how far past the player it flies when leaving
local PASS_FRAMES <const> = 50             -- frames to fly in or out
local FOLLOW_MAX_DISTANCE_X <const> = 150  -- re-centers over the player beyond this
local CRASH_FRAMES <const> = 30
local CRASH_DRIFT_X <const> = 60

-- frames in images/helicopter (art faces left; right is the flipped image)
--   1-4 rotor spin, 5 hit flash, 7-11 tilting nose-up, 12 crashing
local LEVEL_IN_LEFT <const> = {7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,8,9,10,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11}
local LEVEL_IN_RIGHT <const> = {7,8,9,10,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11,11}

-- Phases:
--   "enter"  swooping in from off screen
--   "hover"  over the player, following them, shooting
--   "exit"   swooping out the far side (then enters again from that side)
--   "crash"  shot down or harpooned, falling until it explodes
class("Helicopter").extends(AnimatedSprite)

function Helicopter:init(playerX, playerY, level)
    Helicopter.super.init(self, Assets.imagetable("images/helicopter"))

    local difficulty = Difficulty.forLevel(level or 0)
    self.tag = "helicopter"
    self.health = difficulty.health
    self.hoverFrames = difficulty.hoverMS / FRAME_MS
    self.exploded = false
    self.frozenFrames = 0
    self.playerX, self.playerY = playerX, playerY

    self:addState("fly_left", 1, 4, {loop = true})
    self:addState("fly_right", 1, 4, {loop = true, flip = gfx.kImageFlippedX})
    self:addState("hit_left", nil, nil, {frames = {5,5,5}, nextAnimation = "fly_left"})
    self:addState("hit_right", nil, nil, {frames = {5,5,5}, nextAnimation = "fly_right", flip = gfx.kImageFlippedX})
    self:addState("exit_left", 7, 11, {loop = false})
    self:addState("exit_right", 7, 11, {loop = false, flip = gfx.kImageFlippedX})
    self:addState("enter_left", nil, nil, {frames = LEVEL_IN_LEFT, reverse = true, nextAnimation = "fly_left"})
    self:addState("enter_right", nil, nil, {frames = LEVEL_IN_RIGHT, reverse = true, nextAnimation = "fly_right", flip = gfx.kImageFlippedX})
    self:addState("crash_left", 12, 12, {loop = true})
    self:addState("crash_right", 12, 12, {loop = true, flip = gfx.kImageFlippedX})

    self:changeState("fly_right", true)   -- sets the sprite size for the collide rect
    self:setZIndex(Z.HELICOPTER)
    self:setCenter(0, 0)
    self:setCollideRect(0, 5, self.width, self.height - 10)
    self:moveTo(-200, OFFSCREEN_Y)

    local bullet = {damage = AMMO_TYPE.MINIGUN_BULLET.damage, speed = difficulty.bulletSpeed, isPlayerShooting = false}
    -- it only shoots while hovering: swooping in and out would spray bullets
    -- sideways across the level
    self.gun = MiniGun(difficulty.fireIntervalMS, bullet)
    self.pilot = Pilot()

    -- come in from a random side
    self:enter(rand(2) == 1)
end

-- Plays a state facing the current direction: pose "fly" -> "fly_left"
function Helicopter:showPose(pose)
    self:changeState(pose .. (self.facingLeft and "_left" or "_right"), true)
end

-- Moves from (x1,y1) to (x2,y2) along an easing curve over `frames`, then
-- calls onDone. Advanced by hand in update() (not with timers) so slow-mo
-- can slow it down.
function Helicopter:flyTo(x1, y1, x2, y2, curve, frames, onDone)
    self.flight = {t = 0, frames = frames, x1 = x1, y1 = y1, dx = x2 - x1, dy = y2 - y1, curve = curve, onDone = onDone}
end

function Helicopter:stopFlying()
    self.flight = nil
end

function Helicopter:isFlying()
    return self.flight ~= nil
end

-- next point along the current flight; finishes it at the end
function Helicopter:advanceFlight()
    local f = self.flight
    f.t = min(f.t + enemyTimeScale(), f.frames)
    local x = f.curve(f.t, f.x1, f.dx, f.frames)
    local y = f.curve(f.t, f.y1, f.dy, f.frames)
    if f.t >= f.frames then
        self.flight = nil
        if f.onDone then f.onDone() end
    end
    return x, y
end

function Helicopter:enter(fromRight)
    self.phase = "enter"
    self.facingLeft = fromRight
    local startX = fromRight and self.playerX + OFFSCREEN_X_OFFSET or self.playerX - OFFSCREEN_X_OFFSET
    self:showPose("enter")
    self:flyTo(startX, OFFSCREEN_Y, self.playerX, HOVER_Y, easing.inOutBack, PASS_FRAMES, function()
        self.phase = "hover"
        self.hoverLeft = self.hoverFrames
        self.gun:startShooting()
    end)
end

-- keeps flying the way it faces, then comes back from that side
function Helicopter:exit()
    self.phase = "exit"
    self.gun:stopShooting()
    local leftward = self.facingLeft
    local endX = leftward and self.playerX - OFFSCREEN_X_OFFSET or self.playerX + OFFSCREEN_X_OFFSET
    self:showPose("exit")
    self:flyTo(self.x, self.y, endX, OFFSCREEN_Y, easing.inOutBack, PASS_FRAMES, function()
        self:enter(not leftward)
    end)
end

-- Starts the fall. Returns false if it was already going down.
function Helicopter:takeDown()
    if self.phase == "crash" or self.exploded then
        return false
    end
    self.phase = "crash"
    self.gun:stopShooting()
    self.gun:setVisible(false)
    self:showPose("crash")
    Sfx.crash()
    local drift = self.facingLeft and -CRASH_DRIFT_X or CRASH_DRIFT_X
    self:flyTo(self.x, self.y, self.x + drift, DISPLAY_HEIGHT, easing.inQuad, CRASH_FRAMES, function()
        self:explode()
    end)
    return true
end

-- Called by the player's shots. Returns false if the shot should pass
-- through (it's already crashing).
function Helicopter:hit(shot)
    if self.phase == "crash" or self.exploded then
        return false
    end

    local damage = shot.ammo.damage
    if PERKS.X3_DAMAGE:isActive() then
        damage *= PERKS.X3_DAMAGE.value
    end
    self.health -= damage
    Sfx.heliHit()
    if shot.ammo.freezeFrames then
        self.frozenFrames = shot.ammo.freezeFrames   -- stunned (rail gun)
    end

    if self.health <= 0 then
        self:takeDown()
    elseif self.phase == "hover" then
        -- no flash while swooping; it's too quick to notice
        self:showPose("hit")
        self.gun:flashHit()
    end
    return true
end

function Helicopter:explode()
    if self.exploded then return end
    self.exploded = true
    Explosion(self.x, self.y, self.facingLeft)
    Sfx.explosion()
    self:stopFlying()
    self.gun:remove()
    self.pilot:remove()
    self:remove()
end

function Helicopter:setTarget(playerX, playerY)
    self.playerX, self.playerY = playerX, playerY
end

function Helicopter:isFrozen()
    return self.frozenFrames > 0
end

function Helicopter:update()
    -- stunned: hang in the air, rotor and gun stopped
    self.gun.paused = self.frozenFrames > 0
    if self.frozenFrames > 0 then
        self.frozenFrames -= 1
        return
    end

    if self.phase == "hover" then
        self.hoverLeft -= enemyTimeScale()
    end

    if self:isFlying() then
        local x, y = self:advanceFlight()
        if self.exploded then return end   -- the crash finished this frame
        if self.phase == "crash" then
            local _, _, collisions, count = self:moveWithCollisions(x, y)
            for i = 1, count do
                if collisions[i].other.tag == "wall" then
                    self:explode()
                    return
                end
            end
        else
            self:moveTo(x, y)
        end
    elseif self.phase == "hover" then
        if self.hoverLeft <= 0 then
            self:exit()
        elseif abs(self.x - self.playerX) > FOLLOW_MAX_DISTANCE_X then
            self:flyTo(self.x, self.y, self.playerX, HOVER_Y, easing.linear, PASS_FRAMES)
        end
    end

    self.gun:track(self.x, self.y, self.facingLeft, self.phase == "exit", self.playerX, self.playerY)
    updateEnemyAnimation(self)
    -- the pilot only fits the level art (frames 1-5), not the tilted swoops
    local frame = self:getCurrentFrameIndex()
    -- (frame 0 means a one-shot animation ended and left its last, tilted frame up)
    self.pilot:follow(self, self.phase ~= "crash" and frame ~= nil and frame >= 1 and frame <= 5)
end

function Helicopter:collisionResponse()
    return gfx.sprite.kCollisionTypeOverlap
end

-- removes the helicopter without exploding (used when restarting)
function Helicopter:destroy()
    self:stopFlying()
    self.gun:remove()
    self.pilot:remove()
    self:remove()
end
