import 'helicopter/bomb'
import 'settings'

-- Attack patterns. Each is {start(heli), update(heli)}: start runs once
-- when the helicopter spawns, update every frame (except while crashing or
-- stunned). They drive the helicopter through flyTo/enter/exit and its gun.
-- Tactical randomness (sides, timing) uses math.random; only *which*
-- helicopter comes next is seeded (see director.lua).

local gfx <const> = playdate.graphics
local easing <const> = playdate.easingFunctions
local abs <const>, rand <const> = math.abs, math.random

local FOLLOW_MAX_DISTANCE_X <const> = 150  -- hover re-centers over the player beyond this
local CRATE_SNIPE_RANGE <const> = 260      -- hover shoots at landed crates this close
local CRATE_SNIPE_FRAMES <const> = 45
local SWING_X <const> = 110                -- "swing over": hovers again this far the other side of the player
local SWING_FRAMES <const> = 40

Patterns = {}

local function rightSide()
    return rand(2) == 1
end

-- ------------------------------------------------------------------ hover
-- Swoop in, hover over the player shooting, then (Settings "heliLeave")
-- swoop out the far side and come back from there, or swing over to the
-- other side of the player and keep at it. Settings "heliHover" makes the
-- hover last longer. Now and then it shoots at a crate lying on the ground
-- instead.

-- swinging: true when it only crossed over (no new paratrooper)
local function hoverArrive(heli, swinging)
    heli.phase = "hover"
    heli.hoverLeft = heli.hoverFrames * Settings.get("heliHover")
    heli.gun:startShooting()
    -- sometimes drops a paratrooper (Game decides if it's allowed)
    if not swinging and heli.onDropTrooper and rand() < 0.5 then
        heli.onDropTrooper(heli)
    end
end

-- across to the other side of the player, still on screen and shooting
local function swingOver(heli)
    heli.gunTarget = nil
    local half = heli.width / 2
    local side = heli:centerX() >= heli.playerX and -1 or 1
    local x = clamp(heli.playerX + side * SWING_X - half, 0, WORLD_MAX_X - heli.width)
    heli.phase = "swing"
    heli.facingLeft = side < 0
    heli:showPose("fly")
    heli:flyTo(heli.x, heli.y, x, heli.y, easing.inOutQuad, heli:passFrames(SWING_FRAMES), function()
        hoverArrive(heli, true)
    end)
end

local function hoverEnter(heli, fromRight)
    heli:enter(fromRight, function() hoverArrive(heli) end)
end

local function nearbyCrate(heli)
    local cx = heli:centerX()
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        local crate = s --[[@as Crate]]
        if s.tag == "crate" and crate.landed and abs(s.x - cx) < CRATE_SNIPE_RANGE then
            return crate
        end
    end
end

Patterns.hover = {
    start = function(heli)
        hoverEnter(heli, rightSide())
    end,
    update = function(heli)
        if heli.phase ~= "hover" then return end
        heli.hoverLeft -= enemyTimeScale()

        -- shoot at a crate for a moment, then back to the player
        if heli.gunTarget then
            heli.snipeLeft -= 1
            if heli.snipeLeft <= 0 or not heli.gunTarget.landed then heli.gunTarget = nil end
        elseif rand() < 0.006 then
            local crate = nearbyCrate(heli)
            if crate then heli.gunTarget, heli.snipeLeft = crate, CRATE_SNIPE_FRAMES end
        end

        if heli:isFlying() then return end
        if heli.hoverLeft <= 0 and Settings.get("heliLeave") == "swing over" then
            swingOver(heli)
        elseif heli.hoverLeft <= 0 then
            heli.gunTarget = nil
            local leftward = heli.facingLeft
            heli:exit(function() hoverEnter(heli, not leftward) end)
        elseif abs(heli.x - heli.playerX) > FOLLOW_MAX_DISTANCE_X then
            heli:flyTo(heli.x, heli.y, heli.playerX, 0, easing.linear, heli:passFrames())
        end
    end,
}

-- ----------------------------------------------------------------- strafe
-- Fast, low passes across the whole level, spraying a line of bullets
-- ahead of itself, then back the other way.

local STRAFE_Y <const> = 45
local STRAFE_FRAMES <const> = 75
local STRAFE_FIRE_EVERY <const> = 5        -- frames between shots
local STRAFE_DIVE_ANGLE <const> = 50       -- degrees below horizontal
local STRAFE_GAP_FRAMES <const> = 45       -- off screen between passes

local function strafePass(heli, fromRight)
    heli.phase = "strafe"
    heli.facingLeft = fromRight
    heli:showPose("fly")
    local reach = 480
    local startX = fromRight and heli.playerX + reach or heli.playerX - reach - heli.width
    local endX = fromRight and heli.playerX - reach - heli.width or heli.playerX + reach
    -- shoot forward and down: 130 = down-left, 50 = down-right
    heli.gun:setFixedAngle(fromRight and 180 - STRAFE_DIVE_ANGLE or STRAFE_DIVE_ANGLE)
    heli.gun:startShooting(STRAFE_FIRE_EVERY)
    heli:flyTo(startX, STRAFE_Y, endX, STRAFE_Y, easing.linear, heli:passFrames(STRAFE_FRAMES), function()
        heli.phase = "regroup"
        heli.gun:stopShooting()
        heli.waitLeft = STRAFE_GAP_FRAMES
    end)
end

Patterns.strafe = {
    start = function(heli)
        strafePass(heli, rightSide())
    end,
    update = function(heli)
        if heli.phase == "regroup" and not heli:isFlying() then
            heli.waitLeft -= enemyTimeScale()
            if heli.waitLeft <= 0 then
                strafePass(heli, not heli.facingLeft)   -- turn around
            end
        end
    end,
}

-- ----------------------------------------------------------------- bomber
-- Flies high and slow across the player, dropping bombs to dodge. Its gun
-- stays quiet.

local BOMBER_Y <const> = -20
local BOMBER_FRAMES <const> = 150
local BOMB_EVERY <const> = 9               -- frames between bombs in a stick
local BOMB_RANGE_X <const> = 60            -- drops while bombs would land this close

local function bomberPass(heli, fromRight)
    heli.phase = "bomb"
    heli.facingLeft = fromRight
    heli.bombLeft = 0
    heli.gun:stopShooting()
    heli:showPose("fly")
    local reach = 420
    local startX = fromRight and heli.playerX + reach or heli.playerX - reach - heli.width
    local endX = fromRight and heli.playerX - reach - heli.width or heli.playerX + reach
    heli:flyTo(startX, BOMBER_Y, endX, BOMBER_Y, easing.linear, heli:passFrames(BOMBER_FRAMES), function()
        heli.phase = "regroup"
        heli.waitLeft = 30
    end)
end

Patterns.bomber = {
    start = function(heli)
        bomberPass(heli, rightSide())
    end,
    update = function(heli)
        if heli.phase == "bomb" then
            heli.bombLeft -= enemyTimeScale()
            -- lead the target: drop a stick of bombs that lands across the player
            local scale = enemyTimeScale()
            if scale == 0 then return end   -- frozen (debug)
            local vx = heli:velocity() / scale
            local dropY = heli.y + heli.height * 0.85
            local landX = Bomb.landingX(heli:centerX(), dropY, vx)
            if heli.bombLeft <= 0 and abs(landX - heli.playerX) < BOMB_RANGE_X then
                Bomb(heli:centerX(), dropY, vx * enemyTimeScale())
                heli.bombLeft = BOMB_EVERY
            end
        elseif heli.phase == "regroup" and not heli:isFlying() then
            heli.waitLeft -= enemyTimeScale()
            if heli.waitLeft <= 0 then bomberPass(heli, not heli.facingLeft) end
        end
    end,
}

-- ----------------------------------------------------------------- sniper
-- Hangs back at a distance, shows a dotted aim line for a moment, then
-- fires one slow, heavy shot. Moves to a new spot every few shots.

local SNIPER_Y <const> = 6
local SNIPER_DISTANCE <const> = 240
local AIM_FRAMES <const> = 45
local AIM_BLINK_FRAMES <const> = 15        -- the line blinks just before the shot
local COOLDOWN_FRAMES <const> = 40
local SHOTS_PER_SPOT <const> = 3
local SNIPER_AMMO <const> = {damage = 20, speed = 4.5, width = 5, height = 5, isPlayerShooting = false}

-- a spot about SNIPER_DISTANCE to one side of the player, inside the level
local function vantageX(heli)
    local maxX = WORLD_MAX_X - heli.width
    local left = heli.playerX - SNIPER_DISTANCE - heli.width / 2
    local right = heli.playerX + SNIPER_DISTANCE - heli.width / 2
    local options = {}
    if left >= 0 then options[#options + 1] = left end
    if right <= maxX then options[#options + 1] = right end
    if #options == 0 then return clamp(right, 0, maxX) end
    return options[rand(#options)]
end

local function startAiming(heli)
    heli.phase = "aim"
    heli.aimLeft = AIM_FRAMES
    heli.facingLeft = heli:centerX() > heli.playerX
    heli:showPose("fly")
end

local function sniperRelocate(heli)
    heli.phase = "move"
    heli.shots = 0
    if heli.aimLine then heli.aimLine:hide() end
    local x = vantageX(heli)
    heli.facingLeft = x < heli.x
    heli:showPose("fly")
    heli:flyTo(heli.x, heli.y, x, SNIPER_Y, easing.inOutQuad, heli:passFrames(60), function() startAiming(heli) end)
end

Patterns.sniper = {
    start = function(heli)
        heli.shots = 0
        heli.aimLine = AimLine(Z.PROJECTILE)
        heli.aimLine:hide()
        local x = vantageX(heli)
        heli:enter(x > heli.playerX, function() startAiming(heli) end, x, SNIPER_Y)
    end,
    update = function(heli)
        if heli.phase == "aim" then
            heli.aimLeft -= enemyTimeScale()
            local mx, my = heli.gun:muzzle()
            heli.aimLine:aim(mx, my, heli.playerX, heli.playerY - 15, heli.aimLeft < AIM_BLINK_FRAMES)
            if heli.aimLeft <= 0 then
                heli.gun:fireOnce(SNIPER_AMMO)
                heli.aimLine:hide()
                heli.shots += 1
                heli.phase = "cooldown"
                heli.coolLeft = COOLDOWN_FRAMES
            end
        elseif heli.phase == "cooldown" then
            heli.coolLeft -= enemyTimeScale()
            if heli.coolLeft <= 0 then
                if heli.shots >= SHOTS_PER_SPOT then sniperRelocate(heli) else startAiming(heli) end
            end
        end
    end,
}
