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

-- ------------------------------------------------------------------ snow

local function onLevel(name)
    local game = setup()
    game:loadLevel(name)
    game.sky:set("clear")
    SimTest.waitFrames(30)   -- (reset counts as on the ground: let the player drop first)
    SimTest.waitUntil(function() return game.player.onGround end, 200, "player lands in " .. name)
    return game
end

-- puts the player at (x, y) without sweeping them through the terrain
local function teleport(p, x, y)
    p.position.x, p.position.y = x, y or 100
    p.vx, p.vy = 0, 0
    p.onGround = false
    p:moveTo(p.position.x, p.position.y)
end

-- runs right for `frames`, lets go, and returns how far the player slid after letting go
local function slideAfterRun(game, x, frames)
    local p = game.player
    teleport(p, x)
    SimTest.waitUntil(function() return p.onGround end, 90, "landed")
    SimTest.holdFor(H.RIGHT, frames)
    local x0 = p.position.x
    SimTest.waitFrames(45)
    return p.position.x - x0
end

SimTest.add("snow: the level loads with its own ground, pines, snowmen and mountains", function()
    local game = onLevel("snow")
    SimTest.expectEq(Level.current.name, "snow", "snow level")
    SimTest.expectEq(game.player.position.y, 220, "standing on the snow at the start")
    SimTest.expectEq(#Map.current.drifts, 4, "snowdrifts")
    game.sky:set("snow")
    H.pinHelicopter(game)
    SimTest.waitFrames(20)
    SimTest.screenshot("123_snow")
    teleport(game.player, 520, 120)   -- the log bridge over the crevasse
    SimTest.waitFrames(40)
    SimTest.screenshot("124_snow_bridge")
    SimTest.expect(game.player.onGround and game.player.position.y == 180, "standing on the logs: " .. game.player.position.y)
end)

SimTest.add("snow: ice is slippery (slow to stop), snowdrifts slow you down", function()
    local game = onLevel("snow")
    local p = game.player
    local snowSlide = slideAfterRun(game, 40, 12)
    local iceSlide = slideAfterRun(game, 665, 12)
    SimTest.print(("slide: snow %.1f, ice %.1f, ended at x %.1f"):format(snowSlide, iceSlide, p.position.x))
    SimTest.expect(iceSlide > snowSlide * 3 and iceSlide > 25, ("slides on ice: %.1f px vs %.1f on snow"):format(iceSlide, snowSlide))
    -- wading through the drift at x = 190
    teleport(p, 130)
    SimTest.waitUntil(function() return p.onGround end, 90, "landed")
    local fastest, inside = 0, 0
    SimTest.hold(H.RIGHT)
    for _ = 1, 120 do
        SimTest.waitFrames(1)
        if Map.current:driftAt(p.position.x) then
            inside += 1
            if inside > 1 then fastest = math.max(fastest, math.abs(p.vx)) end   -- it bites from the next step
        end
        if p.position.x > 230 then break end
    end
    SimTest.release(H.RIGHT)
    SimTest.expect(p.position.x > 230, "made it through the drift")
    SimTest.expect(fastest > 0 and fastest <= Player.FOOTING.drift.maxRun, "slowed in the drift: " .. fastest)
    -- a blast scatters it
    Map.current:blast(190, 210, 26)
    SimTest.expect(Map.current:driftAt(190) == nil, "drift blown away")
end)

-- ------------------------------------------------------------------ reef

SimTest.add("reef: underwater with a sunken ship, sharks and bubbles", function()
    local game = onLevel("reef")
    SimTest.expectEq(Level.current.name, "reef", "reef level")
    SimTest.expectEq(Level.current.jeeps, false, "no jeeps underwater")
    local shark = Map.current.reefSharks[1]
    shark.waitLeft = 1
    SimTest.waitFrames(70)
    SimTest.expect(shark.swimming, "a shark cruising by")
    SimTest.expect(H.countClass(Bubble) > 0, "bubbles from the vents and the diver")
    H.pinHelicopter(game)
    SimTest.waitFrames(5)
    SimTest.screenshot("125_reef")
    -- the ship's deck is solid
    teleport(game.player, 500, 120)
    SimTest.waitUntil(function() return game.player.onGround end, 200, "lands on the deck")
    SimTest.expectEq(game.player.position.y, 160, "standing on the deck")
    SimTest.screenshot("126_reef_ship")
end)

SimTest.add("reef: swimming is floaty: slow sinking, A strokes upward, capped at the surface", function()
    local game = onLevel("reef")
    local p = game.player
    -- sinking: much slower than falling
    teleport(p, 100, 120)
    p.onGround = false
    SimTest.waitFrames(15)
    SimTest.expect(p.vy <= Player.FOOTING.swim.maxFall, "slow sinking: " .. p.vy)
    SimTest.waitUntil(function() return p.onGround end, 200, "settles on the sand")
    -- one stroke from the sand
    local y0 = p.position.y
    SimTest.tap(H.A)
    local top = y0
    for _ = 1, 30 do
        SimTest.waitFrames(1)
        top = math.min(top, p.position.y)
    end
    SimTest.expect(y0 - top > 25, "a stroke lifts you: " .. (y0 - top))
    -- keep stroking: up to the surface but not out of the water
    for _ = 1, 25 do
        SimTest.tap(H.A)
        SimTest.waitFrames(6)
    end
    local headY = p.position.y - 30
    SimTest.expect(headY >= Levels.REEF_SURFACE_Y and headY < Levels.REEF_SURFACE_Y + 20, "at the surface, head under: " .. headY)
    SimTest.screenshot("127_reef_surface")
end)

SimTest.add("levels: wave 3 moves to the snowfield, wave 5 to the reef, wave 7 back to the jungle", function()
    local game = setup()
    for _, step in ipairs({{3, "snow"}, {5, "reef"}, {7, "jungle"}}) do
        game.director.wave = step[1]
        game:startWave()
        SimTest.waitFrames(5)
        SimTest.expectEq(Level.current.name, step[2], "wave " .. step[1])
        SimTest.expect(game.sky.kind ~= "rain" or step[2] == "jungle", "weather suits the level")
    end
end)
