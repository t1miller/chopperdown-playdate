---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Helicopter flight, damage, crash, explosion, crate drop and difficulty.

SimTest.add("helicopter: flies in and settles into a hover over the player", function()
    local game = H.freshGame()
    PERKS.INVINCIBLE:activate()
    local heli = game.helicopter
    SimTest.expectEq(heli.phase, "enter", "starts by flying in")
    SimTest.waitUntil(function() return heli.phase == "hover" end, 90, "hover")
    SimTest.expect(math.abs(heli.x - game.player.position.x) < 20, "hovering near the player, x=" .. heli.x)
    SimTest.expect(math.abs(heli.y) < 2, "at hover height, y=" .. heli.y)
    SimTest.screenshot("06_hovering")
end)

SimTest.add("helicopter: (fly off) swoops out and comes back from the other side", function()
    local game = H.freshGame()
    Settings.set("heliLeave", "fly off")
    Settings.set("heliHover", 1)
    PERKS.INVINCIBLE:activate()
    local heli = game.helicopter
    SimTest.waitUntil(function() return heli.phase == "hover" end, 90, "hover")
    local facing = heli.facingLeft
    SimTest.waitUntil(function() return heli.phase == "exit" end, 120, "swoop out")
    SimTest.waitUntil(function() return heli.phase == "enter" end, 90, "come back")
    SimTest.expect(heli.facingLeft ~= facing, "comes back facing the other way")
    SimTest.waitUntil(function() return heli.phase == "hover" end, 90, "hover again")
    Settings.reset()
end)

SimTest.add("helicopter: hovers 3x as long, then swings over the player and keeps shooting", function()
    Settings.reset()
    SimTest.expectEq(Settings.get("heliHover"), 3, "3x by default")
    SimTest.expectEq(Settings.get("heliLeave"), "swing over", "swings over by default")
    local game = H.freshGame()
    PERKS.INVINCIBLE:activate()
    local heli = game.helicopter
    SimTest.waitUntil(function() return heli.phase == "hover" end, 90, "hover")
    SimTest.expect(heli.hoverLeft >= heli.hoverFrames * 3 - 2, "three times the hover: " .. heli.hoverLeft)
    SimTest.expect(heli.hoverLeft >= 150, "5 s or more over the player at first, " .. heli.hoverLeft .. " frames")
    local px = game.player.position.x
    local side = heli:centerX() >= px and 1 or -1
    heli.hoverLeft = 1
    SimTest.waitUntil(function() return heli.phase == "swing" end, 30, "swing over")
    SimTest.waitUntil(function() return heli.phase == "hover" end, 90, "hovering again")
    local camX = game.cameraX or 0
    SimTest.expect((heli:centerX() - px) * side < 0, "now on the other side of the player")
    SimTest.expect(heli.x + heli.width > camX and heli.x < camX + DISPLAY_WIDTH, "never left the screen")
    SimTest.expect(heli.gun.shooting, "still shooting")
    SimTest.screenshot("158_heli_swung_over")
end)

SimTest.add("helicopter: its minigun shoots the player", function()
    local game = H.freshGame()
    resetPerks()
    H.pinHelicopter(game, true)
    SimTest.waitUntil(function() return game.player:getHealth() < 100 end, 300, "the player to get hit")
    SimTest.expect(H.countTagged("blood") > 0 or game.player:getHealth() < 100, "player took damage")
end)

SimTest.add("helicopter: shots flash it, and lethal damage makes it crash, explode and drop a crate", function()
    local game = H.freshGame()
    PERKS.INVINCIBLE:activate()
    local heli = H.pinHelicopter(game)

    SimTest.expect(heli:hit(H.fakeShot(10)), "hit counts")
    SimTest.expectEq(heli.health, 90, "health after a 10 damage hit")
    SimTest.expectEq(heli.currentState, "hit_right", "shows the hit flash")
    SimTest.waitFrames(6)
    SimTest.expectEq(heli.currentState, "fly_right", "flash ends and it keeps flying")

    heli:hit(H.fakeShot(999))
    SimTest.expectEq(heli.phase, "crash", "lethal damage starts the crash")
    SimTest.expect(not heli.gun:isVisible(), "gun hidden while crashing")
    SimTest.expect(not heli:hit(H.fakeShot(10)), "shots pass through a crashing helicopter")
    SimTest.waitFrames(8)
    SimTest.screenshot("07_crashing")

    SimTest.waitUntil(function() return heli.exploded end, 60, "it to hit the ground and explode")
    SimTest.waitFrames(1)
    SimTest.expectEq(game.helisDestroyed, 1, "kill counted")
    SimTest.waitUntil(function() return game.helicopter ~= heli end, 90, "a new helicopter after a short breather")
    SimTest.expectEq(H.countTagged("crate"), 2, "two crates dropped (crate rate 2x by default)")
    SimTest.screenshot("08_explosion")
end)

SimTest.add("helicopter: each kill makes the next one tougher", function()
    local game = H.freshGame()
    PERKS.INVINCIBLE:activate()
    local healths = {game.helicopter.health}
    for i = 1, 3 do
        local heli = game.helicopter
        heli:takeDown()
        SimTest.waitUntil(function() return game.helicopter ~= heli end, 150, "replacement " .. i)
        healths[#healths + 1] = game.helicopter.health
    end
    SimTest.expectEq(table.concat(healths, ","), "100,120,140,160", "health per helicopter")
    SimTest.expect(game.helicopter.gun.fireIntervalFrames < 15, "fires faster by the 4th")
end)

SimTest.add("helicopter: explosion debris is cleaned up", function()
    local game = H.freshGame()
    PERKS.INVINCIBLE:activate()
    local before = #playdate.graphics.sprite.getAllSprites()
    game.helicopter:takeDown()
    SimTest.waitUntil(function() return game.helisDestroyed == 1 end, 120, "kill")
    -- debris, follow-up blasts and smoke take about 2 seconds to finish
    SimTest.waitUntil(function()
        for _, sprite in ipairs(playdate.graphics.sprite.getAllSprites()) do
            if H.isA(sprite, Explosion) or H.isA(sprite, Blast) then return false end
        end
        return true
    end, 150, "the explosion effects to finish")
    local after = #playdate.graphics.sprite.getAllSprites()
    -- +1 crate; toucans and bullets come and go, so allow a little slack
    SimTest.expect(after <= before + 6, ("sprites back to normal: %d before, %d after"):format(before, after))
end)

SimTest.add("crates: land on the ground and can be picked up", function()
    local game = H.freshGame()
    PERKS.INVINCIBLE:activate()
    H.pinHelicopter(game)
    local crate = Crate(game.player.position.x + 120)
    crate.itemName = "SHOTGUN"
    SimTest.waitUntil(function() return crate.fallTimer == nil end, 240, "crate to land")
    SimTest.expect(crate.y > 150 and crate.y < 240, "landed near the ground, y=" .. crate.y)
    SimTest.screenshot("09_crate_landed")
    SimTest.hold(H.RIGHT)
    SimTest.waitUntil(function() return game.inventory:findGun("SHOTGUN") ~= nil end, 90, "walking into the crate")
    SimTest.release(H.RIGHT)
    SimTest.expectEq(H.countTagged("crate"), 0, "crate gone once picked up")
end)

SimTest.add("crates: a perk crate activates the perk", function()
    local game = H.freshGame()
    resetPerks()
    H.pinHelicopter(game)
    local crate = Crate(game.player.position.x)
    crate.itemName = "X3_DAMAGE"
    SimTest.waitUntil(function() return PERKS.X3_DAMAGE:isActive() end, 240, "crate falling onto the player")
end)

SimTest.add("hind: the rocket gunship keeps its distance, lights its pods, then fires a salvo", function()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    for _, h in ipairs(game.helicopters) do h:destroy() end
    game.helicopters = {}
    game.spawnDelay = math.huge
    local heli = game:spawnSpec({kind = "hind", pattern = "rockets"}) --[[@as Helicopter]]
    SimTest.expect(heli.states.lit_left ~= nil, "its pods can light up")
    SimTest.expectEq(heli.imagetable:getLength(), 24, "its own art: 12 frames, and 12 with the pods lit")
    SimTest.waitUntil(function() return heli.phase == "hover" and not heli:isFlying() end, 200, "it takes up its spot")
    SimTest.expect(math.abs(heli:centerX() - game.player.position.x) > 100, "off to one side")
    SimTest.waitUntil(function() return heli.currentState == "lit_left" or heli.currentState == "lit_right" end, 120, "the warning")
    SimTest.screenshot("hind_01_warning")
    local function rockets()
        local n = 0
        for _, s in ipairs(playdate.graphics.sprite.getAllSprites()) do if H.isA(s, BossRocket) then n += 1 end end
        return n
    end
    SimTest.waitUntil(function() return rockets() >= 3 end, 40, "a salvo of three")
    SimTest.waitFrames(8)
    SimTest.screenshot("hind_02_salvo")
    if SimTest.outDir and playdate.simulator then
        local t = heli.imagetable
        local sheet = playdate.graphics.image.new(4 * 140, 2 * 80, playdate.graphics.kColorWhite)
        playdate.graphics.pushContext(sheet)
            for i, f in ipairs({1, 2, 5, 9, 12, 13, 14, 15}) do
                t:getImage(f):draw(((i - 1) % 4) * 140, ((i - 1) // 4) * 80)
            end
        playdate.graphics.popContext()
        playdate.simulator.writeToFile(sheet:scaledImage(2), SimTest.outDir .. "/hind_03_art.png")
    end
end)

local function clearSky(game)
    for _, h in ipairs(game.helicopters) do h:destroy() end
    game.helicopters = {}
    game.spawnDelay = math.huge
end

SimTest.add("looks: each kind and pattern gets its own design; classic brings back the old art", function()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "on the ground")
    clearSky(game)
    local want = {
        {{kind = "gunship", pattern = "hover"}, "viper"},
        {{kind = "scout", pattern = "hover"}, "hornet"},
        {{kind = "gunship", pattern = "bomber"}, "lifter"},
        {{kind = "gunship", pattern = "sniper"}, "recon"},
        {{kind = "gunship", pattern = "strafe"}, "viper"},
    }
    for _, w in ipairs(want) do
        local heli = game:spawnSpec(w[1]) --[[@as Helicopter]]
        SimTest.expectEq(heli.design, w[2], w[1].kind .. " " .. w[1].pattern)
        SimTest.expect(heli.pilot == nil, "the design draws its own crew")
        heli:destroy()
    end
    game.helicopters = {}
    Settings.set("heliLook", "classic")
    local old = game:spawnSpec({kind = "gunship", pattern = "hover"}) --[[@as Helicopter]]
    SimTest.expect(old.design == nil and old.pilot ~= nil, "classic: the original art and its pilot")
    Settings.set("heliLook", "new")
    old:destroy()
    game.helicopters = {}
    if SimTest.outDir and playdate.simulator then
        local gfx = playdate.graphics
        local sheet = gfx.image.new(5 * 140, 2 * 80, gfx.kColorWhite)
        gfx.pushContext(sheet)
            for i, d in ipairs(HeliArts.DESIGNS) do
                local t = HeliArts.imagetable(d, 1)
                t:getImage(1):draw((i - 1) * 140, 0)
                t:getImage(9):draw((i - 1) * 140, 80)
            end
        gfx.popContext()
        playdate.simulator.writeToFile(sheet:scaledImage(2), SimTest.outDir .. "/looks_01_designs.png")
    end
    local heli = game:spawnSpec({kind = "gunship", pattern = "hover"})
    SimTest.waitUntil(function() return heli.phase == "hover" end, 150, "the viper hovers")
    SimTest.waitFrames(20)
    SimTest.screenshot("looks_02_viper")
end)

SimTest.add("drones: a swarm of three circles over you and they take turns diving", function()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    clearSky(game)
    game:spawnSpec({kind = "drone", pattern = "swarm"})
    SimTest.expectEq(#game.helicopters, 3, "three drones")
    for _, d in ipairs(game.helicopters) do SimTest.expectEq(d.design, "drone", "drawn as drones") end
    SimTest.waitUntil(function()
        for _, d in ipairs(game.helicopters) do if d.phase ~= "hover" then return false end end
        return true
    end, 150, "all circling")
    SimTest.screenshot("drones_01_ring")
    local seen = {}
    SimTest.waitUntil(function()
        local diving = 0
        for i, d in ipairs(game.helicopters) do
            if d.phase == "dive" then diving += 1; seen[i] = true end
        end
        SimTest.expect(diving <= 1, "one at a time")
        return seen[1] and seen[2] and seen[3]
    end, 260, "each takes a turn")
    -- one or two hits brings one down
    local d = game.helicopters[1]
    d:hit({ammo = AMMO_TYPE.MACHINEGUN_BULLET})
    if d.phase ~= "crash" then d:hit({ammo = AMMO_TYPE.MACHINEGUN_BULLET}) end
    SimTest.expect(d.phase == "crash" or d.exploded, "a drone is fragile")
end)

SimTest.add("recon: the scope glints while it lines up a shot", function()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    clearSky(game)
    local heli = game:spawnSpec({kind = "gunship", pattern = "sniper"}) --[[@as Helicopter]]
    SimTest.waitUntil(function() return heli.phase == "aim" end, 200, "aiming")
    SimTest.waitUntil(function() return heli.glint and heli.glint:isVisible() end, 30, "a glint")
    SimTest.screenshot("recon_01_glint")
end)

SimTest.add("lifter: the twin-rotor bomber can unload two paratroopers as it passes", function()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    clearSky(game)
    game.director.wave = 4
    local heli = game:spawnSpec({kind = "gunship", pattern = "bomber"}) --[[@as Helicopter]]
    SimTest.expectEq(heli.design, "lifter", "a lifter")
    heli.troopsLeft = 2
    local before = #game.soldiers
    SimTest.waitUntil(function() return #game.soldiers >= before + 2 end, 200, "two paratroopers")
    SimTest.screenshot("lifter_01_drop")
end)
