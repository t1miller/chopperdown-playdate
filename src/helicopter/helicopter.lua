import "CoreLibs/timer"
import "CoreLibs/easing"

import 'library/AnimatedSprite'
import 'gun/minigun'
import 'explosion'

-- local references
local DEBUG<const> = true
local gfx<const> = playdate.graphics
local timer<const> = playdate.timer
local frameTimer<const> = playdate.frameTimer
local Point<const> = playdate.geometry.point
local abs<const>, rand<const> = math.abs, math.random

local HELICOPTER_HOVER_Y<const> = 0
local HELICOPTER_FLY_OUT_Y<const> = -50

local FLY_IN_X_OFFSET<const> = 600
local FLY_AWAY_INTERVAL_SECONDS<const> = 4
local FOLLOW_MAX_DISTANCE_X<const> = 150
local ANIMATION_TYPE<const> = {
    -- left
    FLY_LEFT = "FLY_LEFT",
    HIT_LEFT = "HIT_LEFT",
    FLY_OUT_LEFT = "FLY_OUT_LEFT",
    FLY_IN_LEFT = "FLY_IN_LEFT",

    -- right
    FLY_RIGHT = "FLY_RIGHT",
    HIT_RIGHT = "HIT_RIGHT",
    FLY_OUT_RIGHT = "FLY_OUT_RIGHT",
    FLY_IN_RIGHT = "FLY_IN_RIGHT",

    CONVERGE_ON_PLAYER = "CONVERGE_ON_PLAYER",
    FOLLOW = "FOLLOW",
    TAKE_DOWN = "TAKE_DOWN"
}
local offMapPos<const> = Point.new(-130, -100)

class("Helicopter").extends(AnimatedSprite)
function Helicopter:init(playerX, playerY)
    Helicopter.super.init(self, gfx.imagetable.new("images/helicopter"))

    -- self.helicopterAngle = 0
    self.health = 100
    self.tag = "helicopter"
    self.helicopterExploded = false
    self.playerX = playerX or PLAYER_START_POS.x
    self.playerY = playerY or PLAYER_START_POS.y
    self.flyAwayTimer = timer.keyRepeatTimerWithDelay(FLY_AWAY_INTERVAL_SECONDS * 1000,
        FLY_AWAY_INTERVAL_SECONDS * 1000, function()
            if self.flyAwayTimer then

                -- -- dont fly away if were currently already converging 
                -- if self.xTimer and self.xTimer.active then return end
                if self:isFlyingLeft() then
                    self:animate(ANIMATION_TYPE.FLY_OUT_LEFT)
                else
                    self:animate(ANIMATION_TYPE.FLY_OUT_RIGHT)
                end
            end
        end)
    self.flyAwayTimer.delay = FLY_AWAY_INTERVAL_SECONDS * 1000
    -- 1-5, fly left
    -- 6, hit left
    -- 7-10, fly fly fly right
    -- 
    self:addState("fly_left", 1, 4, {frames = {1, 2, 3, 4},loop = true})
    self:addState("hit_left", 5, 5, {frames = {5, 5, 5},loop = false})
    self:addState("fly_out_left", 7, 11, {frames = {7, 8, 9, 10, 11},loop = false})
    self:addState("fly_in_left", nil, nil, {frames = {7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 8, 9, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11},loop = false,reverse = true})
    self:addState("fly_right", 1, 4, {frames = {1, 2, 3, 4},loop = true,flip = 1})
    self:addState("hit_right", 5, 5, {frames = {5, 5, 5},loop = false,flip = 1})
    self:addState("fly_out_right", 7, 11, {frames = {7, 8, 9, 10, 11},loop = false,flip = 1})
    self:addState("fly_in_right", nil, nil, {frames = {7, 8, 9, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11},loop = false,reverse = true,flip = 1})

    self:changeStateHelper("fly_right", true) -- used to setup collision rect width and height
    self:moveTo(offMapPos)
    self:setZIndex(500)
    self:setCenter(0, 0)
    self:setCollideRect(0, 5, self.width, self.height - 10)
    self:playAnimation()
    self:animate(ANIMATION_TYPE.FLY_IN_RIGHT)

    self.gun = MiniGun(self.playerX - FLY_IN_X_OFFSET, HELICOPTER_HOVER_Y)
    self.gun:startShooting()
end

function Helicopter:hit(other)
    local damageMultiplier = 1
    if PERKS[PERK_NAMES.X3_DAMAGE]:isPerkActive() then
        damageMultiplier = PERKS[PERK_NAMES.X3_DAMAGE].perkValue
    end

    self.health = self.health - other.ammo.damage * damageMultiplier
    if self.health <= 0 then
        self:explode()
        return
    end

    -- if the helicopter is hit while flying-away or flying-in
    -- there is no hit animation. those animation are so fast user 
    -- probably wouldnt notice
    if self:isHovering() then
        if self:isFlyingLeft() then
            self:changeStateHelper("hit_left", true)
            self:changeStateHelper("fly_left", false)
        else
            self:changeStateHelper("hit_right", true)
            self:changeStateHelper("fly_right", false)
        end
    end

    self.gun:hit()
end

function Helicopter:explode()
    Explosion(self.x, self.y, self:isFlyingLeft())
    self.helicopterExploded = true
    self:removeMe()
end

function Helicopter:collisionResponse(other)
    if other.tag == "wall" then
        return "slide"
    else
        return "overlap"
    end
end

function Helicopter:takeDown()
    -- todo
    -- freeze helicopter
    -- twist it so its facing the fround
    -- bring it down, show rope this whole time
    -- explode helicopter
    self.flyAwayTimer:remove()

    self:animate(ANIMATION_TYPE.TAKE_DOWN)
end

function Helicopter:update()

    if self.xTimer.active then
        -- move heli in a predefined way
        -- self:moveTo(self.xTimer.value, self.yTimer.value)
        local x, y, c, n = self:moveWithCollisions(self.xTimer.value, self.yTimer.value)
        for i = 1, n do
            local other = c[i].other
            -- if the heli hits a wall or and not already set to explode
            -- then explode
            -- if other.tag == "wall" and not self.shouldExplode then
            if other.tag == "wall" then
                self:explode()
            end
        end
    else
        -- move heli at random times converging on player
        -- pos eventually
        ----heli ------ player ------- heli
        if abs(self.x - self.playerX) > FOLLOW_MAX_DISTANCE_X then
            -- if self.playerX - self.x > 0 then
            --     self:moveTo(self.x + 7, HELICOPTER_HOVER_Y)
            -- else
            --     self:moveTo(self.x - 7, HELICOPTER_HOVER_Y)
            -- end
            self:animate(ANIMATION_TYPE.CONVERGE_ON_PLAYER)
        end
    end

    self.gun:updateXY(self.x, self.y, self.playerX, self.playerY, self:isFlyingLeft(), self:isFlyingAway())

    self:updateAnimation()
end

function Helicopter:animate(animationType)
    printDebug("Helicopter: start animation: " .. animationType, DEBUG)
    if animationType == ANIMATION_TYPE.FLY_IN_RIGHT then
        self:changeStateHelper("fly_in_right", true)
        self:startAnimation(self.playerX - FLY_IN_X_OFFSET, HELICOPTER_FLY_OUT_Y, self.playerX, HELICOPTER_HOVER_Y,
            playdate.easingFunctions.inOutBack, 50, function()
                self:changeStateHelper("fly_right", true)
            end)

    elseif animationType == ANIMATION_TYPE.FLY_IN_LEFT then
        self:changeStateHelper("fly_in_left", true)
        self:startAnimation(self.playerX + FLY_IN_X_OFFSET, HELICOPTER_FLY_OUT_Y, self.playerX, HELICOPTER_HOVER_Y,
            playdate.easingFunctions.inOutBack, 50, function()
                self:changeStateHelper("fly_left", true)
            end)

    elseif animationType == ANIMATION_TYPE.FLY_OUT_RIGHT then
        self:changeStateHelper("fly_out_right", true)
        self:startAnimation(self.x, self.y, self.playerX + FLY_IN_X_OFFSET, HELICOPTER_FLY_OUT_Y,
            playdate.easingFunctions.inOutBack, 50, function()
                self:animate(ANIMATION_TYPE.FLY_IN_LEFT)
            end)

    elseif animationType == ANIMATION_TYPE.FLY_OUT_LEFT then
        self:changeStateHelper("fly_out_left", true)
        self:startAnimation(self.x, self.y, self.playerX - FLY_IN_X_OFFSET, HELICOPTER_FLY_OUT_Y,
            playdate.easingFunctions.inOutBack, 50, function()
                self:animate(ANIMATION_TYPE.FLY_IN_RIGHT)
            end)

    elseif animationType == ANIMATION_TYPE.CONVERGE_ON_PLAYER then

        self:startAnimation(self.x, self.y, self.playerX, HELICOPTER_HOVER_Y, playdate.easingFunctions.linear, 50)

    elseif animationType == ANIMATION_TYPE.TAKE_DOWN then

        -- todo this is more complicated
        self:startAnimation(self.x, self.y, self.playerX, self.playerY, playdate.easingFunctions.linear, 10, function()
            -- self:explode()
        end)

    end
end

function Helicopter:startAnimation(startX, startY, endX, endY, easingFunction, frames, timerDoneCallback)

    self:stopAllTimers()

    self.xTimer = frameTimer.new(frames, startX, endX, easingFunction)
    self.yTimer = frameTimer.new(frames, startY, endY, easingFunction)

    if timerDoneCallback then
        self.animationDoneTimer = frameTimer.performAfterDelay(frames, timerDoneCallback)
    end
end

function Helicopter:stopAllTimers()

    if self.xTimer then
        self.xTimer:remove()
    end
    if self.yTimer then
        self.yTimer:remove()
    end
    if self.animationDoneTimer then
        self.animationDoneTimer:remove()
    end
    -- if self.flyAwayTimer then
    --     self.flyAwayTimer:remove()
    -- end
end

function Helicopter:changeStateHelper(newState, isAutoStarted)
    self.prevState = newState
    self:changeState(newState, isAutoStarted)
end

function Helicopter:updatePlayerXY(x, y)
    self.playerX = x
    self.playerY = y
end

function Helicopter:isHovering()
    local currentState = self.currentState or self.prevState
    -- if "fly_left" == currentState or "hit_left" == currentState or "fly_right" == currentState or "hit_right" ==
    --     currentState then
    --     return true
    -- else
    --     return false
    -- end
    return "fly_left" == currentState or "hit_left" == currentState or "fly_right" == currentState or "hit_right" == currentState
end

function Helicopter:isFlyingAway()
    local currentState = self.currentState or self.prevState
    return "fly_out_left" == currentState or "fly_out_right" == currentState
end

function Helicopter:isFlyingLeft()
    local currentState = self.currentState or self.prevState
    -- if "fly_left" == currentState or "hit_left" == currentState or "fly_out_left" == currentState or "fly_in_left" ==
    --     currentState then

    --     print("flying left: state=" .. tostring(currentState))
    --     return true
    -- else
    --     print("flying right: state=" .. tostring(currentState))
    --     return false
    -- end
    return "fly_left" == currentState or "hit_left" == currentState or "fly_out_left" == currentState or "fly_in_left" == currentState
end

function Helicopter:removeMe()
    self:stopAllTimers()
    self.flyAwayTimer:remove()
    self.gun:stopShooting()
    self.gun:remove()
    self.gun:removeAllBulletSprites()
    self:remove()
end
