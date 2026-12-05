---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- The general's jeep, and the boss arriving every 5 waves.

local gfx <const> = playdate.graphics

local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    -- park the helicopter out of the way
    local heli = H.spawnOnly(game, "gunship", "hover")
    heli:stopFlying()
    heli.phase = "hover"
    heli.hoverLeft = math.huge
    heli:moveTo(-400, -100)
    heli.gun:stopShooting()
    return game
end

-- no gunner, no grenades, no charging: just driving and ramming
local function plainJeep(jeep)
    jeep.gunner.alive = false
    jeep.gunner:setVisible(false)
    jeep.gunner:clearCollideRect()
    jeep.grenadeLeft = math.huge
    jeep.chargeCooldown = math.huge
    return jeep
end

local function landed(jeep)
    SimTest.waitUntil(function() return jeep.vy == 0 and jeep.y > 150 end, 90, "the jeep to land")
end

SimTest.add("jeep: drops in on the ground and drives toward the player", function()
    local game = setup()
    PERKS.INVINCIBLE:activate()
    local jeep = game:spawnJeep(1)
    landed(jeep)
    SimTest.expect(jeep.facingLeft, "heads toward the player (on its left)")
    local x = jeep.x
    SimTest.waitFrames(10)
    SimTest.expect(jeep.x < x - 10, "driving left: " .. x .. " -> " .. jeep.x)
    SimTest.waitFrames(20)
    -- a close-up of the general for a visual check
    SimTest.screenshot("90_jeep")
    if SimTest.outDir and playdate.simulator then
        playdate.simulator.writeToFile(jeep:getImage(), SimTest.outDir .. "/91_jeep_sprite.png")
    end
end)

SimTest.add("jeep: the general's cigar smokes", function()
    local game = setup()
    PERKS.INVINCIBLE:activate()
    local jeep = game:spawnJeep(1)
    landed(jeep)
    SimTest.waitFrames(20)
    local cx, cy = jeep:cigarTip()
    local near = 0
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, Smoke) and math.abs(s.x - cx) < 30 and s.y < cy + 2 and s.y > cy - 40 then near += 1 end
    end
    SimTest.expect(near >= 1, "smoke rising from the cigar: " .. near)
end)

SimTest.add("jeep: drives the terrain without falling out of the level, then retreats", function()
    local game = setup()
    PERKS.INVINCIBLE:activate()
    local jeep = plainJeep(game:spawnJeep(1))
    landed(jeep)
    local lowest = jeep.y
    SimTest.waitUntil(function()
        lowest = math.max(lowest, jeep.y)
        return jeep.removed
    end, 1200, "retreating after a while")
    SimTest.expect(lowest <= 222, "never below the ground: " .. lowest)
    SimTest.waitFrames(1)
    SimTest.expectEq(#game.jeeps, 0, "gone from the game")
end)

SimTest.add("jeep: lands on the player's side of the pit, never in it", function()
    local game = setup()
    PERKS.INVINCIBLE:activate()
    local p = game.player.position
    for _, case in ipairs({{x = 102, side = 1}, {x = 102, side = -1}, {x = 350, side = -1}, {x = 350, side = 1}, {x = 700, side = -1}}) do
        p.x = case.x
        local jeep = game:spawnJeep(case.side)
        SimTest.expect(jeep.x < 270 or jeep.x > 430, ("clear of the pit (player %d): %d"):format(case.x, jeep.x))
        if case.x < 270 then SimTest.expect(jeep.x < 270, "same side as a player on the left") end
        if case.x > 430 then SimTest.expect(jeep.x > 430, "same side as a player on the right") end
        jeep:destroy()
    end
    p.x = PLAYER_START_X
end)

SimTest.add("jeep: rams a standing player, but you can jump over it", function()
    local game = setup()
    local p = game.player
    local jeep = plainJeep(game:spawnJeep(1))
    landed(jeep)
    SimTest.waitUntil(function() return p:getHealth() < 100 end, 240, "the ram")
    SimTest.expectEq(p:getHealth(), 85, "15 damage")

    -- wait for it to drive on and turn around, then jump over it on its way back
    local passes = jeep.passes
    SimTest.waitUntil(function() return jeep.passes > passes end, 300, "the jeep to turn around")
    -- stand clear of where it comes down off the block at the far left
    p.position.x = 190
    SimTest.waitFrames(2)
    p.health = 100
    -- (driving along the ground toward the player, not flying off a ledge)
    SimTest.waitUntil(function()
        return math.abs(jeep.x - p.position.x) < 38 and jeep.onGround and jeep.y > 215
    end, 400, "the jeep coming back along the ground")
    SimTest.holdFor(H.A, 13)
    SimTest.waitUntil(function() return p.onGround end, 90, "landing")
    SimTest.waitFrames(3)
    SimTest.expectEq(p:getHealth(), 100, "jumped clear")
end)

SimTest.add("jeep: shots destroy it for 300 points; auto-aim targets it", function()
    local game = setup()
    PERKS.INVINCIBLE:activate()
    local jeep = plainJeep(game:spawnJeep(1))
    landed(jeep)
    SimTest.expect(game:nearestTarget(game.gun.x, game.gun.y) == jeep, "auto-aim picks the jeep")
    H.equip(game, "UZI")
    SimTest.hold(H.B)
    SimTest.waitUntil(function() return jeep.removed end, 300, "the jeep to blow up")
    SimTest.release(H.B)
    SimTest.expectEq(game.score.total, 300, "300 points")
    SimTest.expect(H.countClass(Blast) > 0, "explosion")
end)

SimTest.add("jeep: shows up on its own from wave 3, one at a time", function()
    local game = setup()
    PERKS.INVINCIBLE:activate()
    game.jeepDelay = 5
    SimTest.waitFrames(10)
    SimTest.expectEq(#game.jeeps, 0, "none in wave 1")
    game.director.wave = 3
    game.jeepDelay = 5
    SimTest.waitUntil(function() return #game.jeeps == 1 end, 20, "a jeep in wave 3")
    game.jeepDelay = 1
    SimTest.waitFrames(5)
    SimTest.expectEq(#game.jeeps, 1, "only one at a time")
end)

SimTest.add("boss: arrives in wave 5", function()
    local game = H.freshGame()
    PERKS.INVINCIBLE:activate()
    game.director.wave = 4
    game.director.waveKills = 4
    local heli = game.helicopter
    heli:takeDown()
    SimTest.expectEq(game.director.wave, 5, "wave 5")
    SimTest.waitUntil(function() return game.helicopter and game.helicopter.kind == "boss" end, 200, "the boss")
end)

-- ------------------------------------------------------------- terrain

-- a jeep with no target: it just drives
local function driver(x, y, facingLeft)
    local jeep = Jeep(x, y, facingLeft and -10000 or 10000)
    jeep.gunner.alive = false
    return jeep
end

SimTest.add("jeep: drives straight up a one-tile step", function()
    local game = setup()
    local jeep = driver(495, 150, false)       -- ground at y 220; a step up to 200 ahead
    landed(jeep)
    SimTest.waitUntil(function() return jeep.y <= 201 and jeep.onGround end, 90, "up the step")
end)

SimTest.add("jeep: hops a two-tile wall up onto the bridge", function()
    local game = setup()
    local jeep = driver(200, 150, false)       -- left stretch; a 40 px wall at x 260
    landed(jeep)
    SimTest.waitUntil(function() return jeep.y <= 181 and jeep.onGround and jeep.x > 270 end, 120, "up onto the bridge deck")
    SimTest.screenshot("110_jeep_on_bridge")
end)

SimTest.add("jeep: drives down off a ledge", function()
    local game = setup()
    local jeep = driver(380, 160, false)       -- on the bridge deck (180), heading right
    SimTest.waitUntil(function() return jeep.onGround and jeep.y <= 181 end, 60, "on the deck")
    -- past the end of the deck the ground drops to 200, then 220
    SimTest.waitUntil(function() return jeep.y >= 199 end, 90, "down off the bridge")
    SimTest.expect(not jeep.removed, "still in the level")
end)

SimTest.add("jeep: stays inside the world and doesn't spin at the edge", function()
    local game = setup()
    local jeep = driver(80, 150, true)         -- heading left, toward the block at the far edge
    SimTest.waitFrames(150)
    SimTest.expect(jeep.x >= 24, "inside the world: x=" .. jeep.x)
    SimTest.expect(jeep.passes <= 2, "turned back once, not every frame: " .. jeep.passes)
    SimTest.expect(not jeep.removed, "still driving")
end)

-- --------------------------------------------------------------- combat

SimTest.add("jeep: revs and charges when you're ahead of it", function()
    local game = setup()
    PERKS.INVINCIBLE:activate()
    local jeep = game:spawnJeep(1)
    jeep.gunner.alive = false
    jeep.grenadeLeft = math.huge
    jeep.chargeCooldown = 0
    landed(jeep)
    SimTest.waitUntil(function() return jeep.mode == "rev" end, 90, "revving")
    SimTest.waitUntil(function() return jeep.mode == "charge" end, 30, "charging")
    local x = jeep.x
    SimTest.waitFrames(3)
    SimTest.expect(math.abs(jeep.x - x) > 15, "much faster: " .. math.abs(jeep.x - x) .. " px in 3 frames")
    SimTest.screenshot("111_jeep_charge")
end)

SimTest.add("jeep: the general lobs grenades that land near you", function()
    local game = setup()
    PERKS.INVINCIBLE:activate()
    local jeep = game:spawnJeep(1)
    jeep.gunner.alive = false
    jeep.chargeCooldown = math.huge
    jeep.grenadeLeft = 5
    landed(jeep)
    local p = game.player
    local landedAt
    local orig = Bomb.explode
    Bomb.explode = function(b) landedAt = landedAt or b.x orig(b) end
    SimTest.waitUntil(function() return landedAt ~= nil end, 150, "a grenade to land")
    Bomb.explode = orig
    SimTest.expect(math.abs(landedAt - p.position.x) < 45, ("landed near the player: %.0f vs %.0f"):format(landedAt, p.position.x))
end)

SimTest.add("jeep: the gunner fires bursts and can be shot off for bonus points", function()
    local game = setup()
    PERKS.INVINCIBLE:activate()
    local jeep = game:spawnJeep(1)
    jeep.grenadeLeft = math.huge
    jeep.chargeCooldown = math.huge
    landed(jeep)
    local gunner = jeep.gunner
    gunner.burstLeft = 1
    local shots = 0
    local seen = {}
    for _ = 1, 30 do
        for _, b in ipairs(H.spritesTagged("bullet")) do
            if not b:isPlayerShooting() and not seen[b] then seen[b] = true shots += 1 end
        end
        coroutine.yield()
    end
    SimTest.expect(shots >= 3, "a burst of shots: " .. shots)
    SimTest.screenshot("112_jeep_gunner")
    gunner:hit({ammo = {damage = 999}})
    SimTest.expect(not gunner:isAlive(), "gunner down")
    SimTest.expectEq(game.score.total, 150, "150 for the gunner")
    SimTest.expect(not jeep.removed, "the jeep keeps going")
end)
