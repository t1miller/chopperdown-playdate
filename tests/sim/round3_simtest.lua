---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Third round of requests: rail gun stun, no shooting while swooping, and
-- the pilot in the cockpit.

local gfx <const> = playdate.graphics

local function setup(keepShooting)
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    return game, H.pinHelicopter(game, keepShooting)
end

-- (the pilot sits in the original art: the classic helicopter look)
local function pilotSetup()
    local game = H.freshGame()
    Settings.set("heliLook", "classic")
    for _, h in ipairs(game.helicopters) do h:destroy() end
    game.helicopters = {}
    game:spawnSpec({kind = "gunship", pattern = "hover"})
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    return game, H.pinHelicopter(game)
end

local function enemyBullets()
    local n = 0
    for _, b in ipairs(H.spritesTagged("bullet")) do
        if not b:isPlayerShooting() then n += 1 end
    end
    return n
end

-- ------------------------------------------------------------ rail stun

SimTest.add("rail gun: a hit freezes the helicopter for a moment", function()
    local game, heli = setup(true)
    heli.phase = "enter"
    heli:flyTo(heli.x, 0, heli.x + 300, 0, playdate.easingFunctions.linear, 60)
    SimTest.waitFrames(2)

    heli:hit({ammo = AMMO_TYPE.RAIL})
    SimTest.expect(heli:isFrozen(), "frozen right after the hit")
    local x, frame = heli.x, heli:getCurrentFrameIndex()
    SimTest.waitFrames(5)
    SimTest.expectEq(heli.x, x, "doesn't move while frozen")
    SimTest.expectEq(heli:getCurrentFrameIndex(), frame, "rotor stopped while frozen")
    SimTest.expect(heli.gun.paused, "gun paused while frozen")

    SimTest.waitFrames(6)
    SimTest.expect(not heli:isFrozen(), "thaws after about 0.3 s")
    SimTest.waitFrames(3)
    SimTest.expect(heli.x > x, "flying again")
end)

SimTest.add("rail gun: other guns don't freeze it", function()
    local _, heli = setup()
    heli:hit({ammo = AMMO_TYPE.MACHINEGUN_BULLET})
    heli:hit({ammo = AMMO_TYPE.SHOTGUN_BULLET})
    SimTest.expect(not heli:isFrozen(), "not frozen")
end)

SimTest.add("rail gun: firing it at the helicopter stuns it", function()
    local game, heli = setup()
    H.equip(game, "RAIL")
    SimTest.tap(H.B)
    SimTest.waitUntil(function() return heli:isFrozen() end, 15, "the rail shot to land")
    SimTest.screenshot("30_rail_stun")
end)

-- ---------------------------------------------------- swoop: no shooting

SimTest.add("swooping: the helicopter only shoots while hovering", function()
    local game = H.freshGame()
    Settings.set("heliStyle", "classic")   -- (the old always-moving patterns)
    Settings.set("heliLeave", "fly off")
    Settings.set("heliHover", 1)
    resetPerks()
    PERKS.INVINCIBLE:activate()
    local heli = game.helicopter
    SimTest.expectEq(heli.phase, "enter", "starts swooping in")
    SimTest.expect(not heli.gun.shooting, "not shooting while swooping in")
    SimTest.waitUntil(function() return heli.phase == "hover" end, 90, "hover")
    SimTest.expect(heli.gun.shooting, "starts shooting once hovering")

    SimTest.waitUntil(function() return heli.phase == "exit" end, 120, "swoop out")
    SimTest.expect(not heli.gun.shooting, "stops shooting when it flies away")
    local before = enemyBullets()
    local fired = 0
    local seen = {}
    for _, b in ipairs(H.spritesTagged("bullet")) do seen[b] = true end
    while heli.phase == "exit" or heli.phase == "enter" do
        for _, b in ipairs(H.spritesTagged("bullet")) do
            if not seen[b] and not b:isPlayerShooting() then seen[b] = true fired += 1 end
        end
        coroutine.yield()
    end
    SimTest.expectEq(fired, 0, "no bullets fired during the swoop out and back in")
    SimTest.expect(heli.gun.shooting, "shooting again once back over the player")
    Settings.reset()
end)

-- ----------------------------------------------------------------- pilot

SimTest.add("pilot: sits in the cockpit window and faces the same way", function()
    local _, heli = pilotSetup()
    SimTest.waitFrames(2)
    local pilot = heli.pilot
    SimTest.expect(pilot:isVisible(), "visible while hovering")
    SimTest.expectEq(pilot.x - heli.x, HELICOPTER_WIDTH - 51 - 8, "in the window (facing right)")
    SimTest.expectEq(pilot.y - heli.y, 34, "window height")

    heli.facingLeft = true
    heli:showPose("fly")
    SimTest.waitFrames(2)
    SimTest.expectEq(pilot.x - heli.x, 51, "in the window (facing left)")
    SimTest.expectEq(pilot.shownFlip, gfx.kImageUnflipped, "faces left with the helicopter")
end)

SimTest.add("pilot: waves now and then", function()
    local _, heli = pilotSetup()
    local pilot = heli.pilot
    pilot.untilWave = 1
    SimTest.waitFrames(3)
    SimTest.expect(pilot:isWaving(), "waving")
    local poses = {}
    for _ = 1, 30 do
        poses[pilot.shown] = true
        coroutine.yield()
    end
    SimTest.expect(poses.up and poses.out, "arm goes up and out")
    -- move it out from under the HUD for a visual check
    heli:moveTo(heli.x + 160, 30)
    pilot:wave()
    SimTest.waitFrames(2)
    SimTest.screenshot("31_pilot_waving")
    SimTest.waitUntil(function() return not pilot:isWaving() end, 60, "the wave to end")
    SimTest.expectEq(pilot.shown, "rest", "arm back down")
end)

SimTest.add("pilot: hidden on the tilted swoop frames and while crashing", function()
    local _, heli = pilotSetup()
    heli:exit()
    SimTest.waitFrames(10)
    SimTest.expect(not heli.pilot:isVisible(), "hidden while tilted")
    heli:takeDown()
    SimTest.waitFrames(2)
    SimTest.expect(not heli.pilot:isVisible(), "hidden while crashing")
    SimTest.waitUntil(function() return heli.exploded end, 60, "explosion")
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        SimTest.expect(not H.isA(s, Pilot), "pilot removed with the helicopter")
    end
end)

-- ------------------------------------------------------------ scoreboard

SimTest.add("scoreboard: a strip along the bottom that never covers the player", function()
    local game = H.freshGame()
    resetPerks()
    PERKS.INVINCIBLE:activate()
    local hud = game.hud
    SimTest.expectEq(hud.y, DISPLAY_HEIGHT - Hud.HEIGHT, "strip at the bottom")
    SimTest.expectEq(hud.width, DISPLAY_WIDTH, "full width")
    -- walk the whole level: the player's feet always stay above the strip
    SimTest.hold(H.RIGHT)
    for _ = 1, 200 do
        SimTest.expect(game.player.position.y <= hud.y + 1, "feet above the strip at x=" .. game.player.position.x)
        coroutine.yield()
    end
    SimTest.release(H.RIGHT)
end)

SimTest.add("scoreboard: shows health, gun, ammo, reload, perk and score", function()
    local game = H.freshGame()
    resetPerks()
    H.pinHelicopter(game)
    game.player.health = 65
    game.score.total = 12450
    game.score.combo = 3
    H.equip(game, "RPG")
    PERKS.TIME_SLOW:activate()
    SimTest.tap(H.B)
    SimTest.waitFrames(12)
    local v = game.hud.values
    SimTest.expectEq(v.health, 65, "health")
    SimTest.expectEq(v.score, 12450, "score")
    SimTest.expectEq(v.combo, 3, "combo")
    SimTest.expectEq(v.wave, 1, "wave")
    SimTest.expectEq(v.ammo, GUN_TYPE.RPG.ammo - 1, "ammo")
    SimTest.expect(v.progress > 0, "reload bar filling")
    SimTest.expect(v.perkText ~= nil, "perk countdown shown")
    SimTest.screenshot("32_scoreboard")
end)
