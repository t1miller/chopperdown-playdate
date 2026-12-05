---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Levels: the jungle overhaul (background, canopy, river and sharks,
-- bigfoot) and level rotation.

local gfx <const> = playdate.graphics

local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    return game
end

SimTest.add("jungle: see-through sky with a parallax background and hanging vines", function()
    local game = setup()
    SimTest.expectEq(Level.current.name, "jungle", "jungle level")
    SimTest.expectEq(Map.current:tileAt(100, 50), 0, "the sky tile is empty (see-through)")
    SimTest.expectEq(H.countClass(Background), 1, "background")
    SimTest.expectEq(H.countClass(Canopy), 1, "canopy vines")
    H.pinHelicopter(game)
    SimTest.screenshot("120_jungle")
    -- parallax: walking right moves the background less than the camera
    local bg
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, Background) then bg = s end
    end
    local bg0, cam0 = bg.shownX or 0, game.cameraX
    SimTest.holdFor(H.RIGHT, 60)
    SimTest.waitFrames(2)
    local camMoved, bgMoved = game.cameraX - cam0, (bg.shownX or 0) - bg0
    SimTest.expect(camMoved > 50, "camera scrolled: " .. camMoved)
    SimTest.expect(bgMoved > 0 and bgMoved < camMoved * 0.6, ("background scrolled slower: %d vs %d"):format(bgMoved, camMoved))
end)

SimTest.add("jungle: sharks circle in the river under the bridge and leap", function()
    local game = setup()
    local map = Map.current
    SimTest.expect(map.water ~= nil, "a river")
    SimTest.expectEq(#map.sharks, 2, "two sharks")
    local shark = map.sharks[1]
    local x = shark.x
    SimTest.waitFrames(10)
    SimTest.expect(shark.x ~= x, "the fin moves")
    SimTest.expect(map.water:contains(shark.x, shark.y), "stays in the water")
    shark:leap()
    SimTest.waitFrames(12)
    SimTest.expect(shark:isLeaping() and shark.y < map.water.surfaceY, "out of the water mid-leap")
    -- look under the bridge
    game.player.position.x = 330
    SimTest.waitFrames(2)
    SimTest.screenshot("121_shark_leap")
    SimTest.waitUntil(function() return not shark:isLeaping() end, 40, "back in the water")
    SimTest.expect(H.countClass(Splash) > 0, "splash")
end)

SimTest.add("jungle: bigfoot strolls across the background now and then", function()
    local game = setup()
    local bigfoot = Map.current.bigfoot
    SimTest.expect(not bigfoot:isVisible(), "not there at first")
    bigfoot.waitLeft = 1
    SimTest.waitFrames(60)
    SimTest.expect(bigfoot.walking and bigfoot:isVisible(), "walking")
    SimTest.expect(bigfoot:getZIndex() < Z.MAP, "behind the plants")
    SimTest.screenshot("122_bigfoot")
    -- ...and leaves the screen again
    bigfoot:moveTo(bigfoot.endX - bigfoot.dir, bigfoot.y)
    SimTest.waitFrames(5)
    SimTest.expect(not bigfoot:isVisible(), "gone again")
end)

SimTest.add("levels: blasts leave see-through holes in the scenery", function()
    local game = setup()
    local map = Map.current
    map:blast(290, 150, 20)
    SimTest.expectEq(map:tileAt(290, 150), 0, "rail gone, background behind it")
end)

SimTest.add("rng: the Playdate (32-bit numbers) gives the same sequence as desktop Lua", function()
    local r = Rng.new(20261204)
    local first = {}
    for i = 1, 8 do first[i] = r:random(1000) end
    -- the same values tests/unit/progression_test.lua checks
    SimTest.expectEq(table.concat(first, ","), "156,536,200,91,412,719,767,590", "known sequence")
    local counts = {0, 0, 0, 0, 0, 0}
    for _ = 1, 6000 do
        local v = r:random(6)
        counts[v] += 1
    end
    for i = 1, 6 do
        SimTest.expect(counts[i] > 850 and counts[i] < 1150, "even spread on device: " .. table.concat(counts, ","))
    end
end)

SimTest.add("rng: ditherBlack(coverage) draws that fraction of black on the Playdate", function()
    for _, coverage in ipairs({0.1, 0.5, 0.9}) do
        local img = gfx.image.new(32, 32, gfx.kColorWhite)
        gfx.pushContext(img)
            gfx.setColor(gfx.kColorBlack)
            ditherBlack(coverage)
            gfx.fillRect(0, 0, 32, 32)
        gfx.popContext()
        local black = 0
        for y = 0, 31 do
            for x = 0, 31 do
                if img:sample(x, y) == gfx.kColorBlack then black += 1 end
            end
        end
        SimTest.expect(math.abs(black / 1024 - coverage) < 0.08, ("coverage %.1f drew %.2f black"):format(coverage, black / 1024))
    end
end)

SimTest.add("levels: swapping the level mid-game cleans up the old one", function()
    local game = setup()
    local before = #gfx.sprite.getAllSprites()
    local timers = #playdate.timer.allTimers()
    for _ = 1, 3 do game:loadLevel("jungle") end
    SimTest.waitFrames(2)
    SimTest.expectEq(H.countClass(Background), 1, "one background")
    SimTest.expectEq(H.countClass(Canopy), 1, "one canopy")
    SimTest.expectEq(H.countClass(Shark), 2, "two sharks")
    SimTest.expectEq(H.countClass(Bigfoot), 1, "one bigfoot")
    SimTest.expect(#gfx.sprite.getAllSprites() <= before + 2, ("no sprite leak: %d -> %d"):format(before, #gfx.sprite.getAllSprites()))
    SimTest.expect(#playdate.timer.allTimers() <= timers, ("no timer leak: %d -> %d"):format(timers, #playdate.timer.allTimers()))
    SimTest.expect(game.player.onGround or game.player.position.x == PLAYER_START_X, "player back at the start")
end)
