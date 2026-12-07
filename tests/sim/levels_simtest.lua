---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Levels: the jungle overhaul (background, waterfall and palms)
-- and level rotation.

local gfx <const> = playdate.graphics

local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    return game
end

SimTest.add("jungle: see-through sky with a parallax background, open to the top", function()
    local game = setup()
    SimTest.expectEq(Level.current.name, "jungle", "jungle level")
    SimTest.expectEq(Map.current:tileAt(100, 50), 0, "the sky tile is empty (see-through)")
    SimTest.expectEq(H.countClass(Background), 1, "background")
    SimTest.expect(rawget(_G, "Canopy") == nil, "no canopy: no leaves or vines across the top")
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

SimTest.add("jungle: mountains behind, and a waterfall pouring off a cliff by the cave", function()
    local game = setup()
    SimTest.expectEq(H.countClass(Waterfall), 1, "a waterfall")
    local fall
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, Waterfall) then fall = s end
    end
    local fx, top, bottom = Background.waterfall("jungle")
    local caveX = Background.cave("jungle")
    local outline = Background.caveOutline()
    SimTest.expect(fx < caveX + outline[1][1] and fx > caveX + outline[1][1] - 80, "just left of the cave mountain")
    SimTest.expect(bottom - top > 60, "a tall drop")
    SimTest.expectEq(fall.x, (fx - 4 - Background.scroll()) % 640 > DISPLAY_WIDTH
        and (fx - 4 - Background.scroll()) % 640 - 640 or (fx - 4 - Background.scroll()) % 640, "scrolls with the background")
    local first = fall:getImage()
    SimTest.waitFrames(4)
    SimTest.expect(fall:getImage() ~= first, "the water's falling")
    SimTest.expect(fall:getZIndex() > Z.BACKGROUND and fall:getZIndex() < Z.BIGFOOT, "in front of the scenery, behind the creatures")
    -- palm trees along the level, behind the ground
    local palms = 0
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if s:getZIndex() == Z.PALMS then palms += 1 end
    end
    SimTest.expect(palms >= 3, "palm trees: " .. palms)
    -- no water under the bridge
    SimTest.expect(Map.current.water == nil, "no river under the bridge")
    game.sky:set("clear")
    local heli = H.pinHelicopter(game)
    heli:moveTo(heli.x, -150)   -- (out of the way of the view)
    SimTest.waitFrames(4)
    SimTest.screenshot("121_jungle_mountains")
end)

SimTest.add("levels: blasts leave see-through holes in the scenery", function()
    local game = setup()
    local map = Map.current
    SimTest.expectEq(map:tileAt(290, 170), Levels.jungle.tileIds.RAIL, "a rope rail on the bridge")
    map:blast(290, 170, 20)
    SimTest.expectEq(map:tileAt(290, 170), 0, "rail gone, background behind it")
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
    SimTest.expectEq(H.countClass(Shark), 0, "no sharks")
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

SimTest.add("jungle: eight screens long, camp to outpost, and you can run the whole way", function()
    local game = setup()
    local map = Map.current
    SimTest.expectEq(map.columns, 168, "168 tiles across")
    SimTest.expectEq(WORLD_MAX_X, 3360, "3360 px of world")
    SimTest.expectEq(CAMERA_MAX_X, 3360 - DISPLAY_WIDTH, "the camera goes to the far end")
    SimTest.expect(map:tileAt(20, 190) == Levels.jungle.tileIds.MOSS
        or map:tileAt(20, 190) ~= 0, "mossy ground of its own")
    SimTest.expect(map.pool ~= nil and map.cascade ~= nil, "a pool with a waterfall")
    Debug.freezeEnemies = true
    -- each zone, for a look
    local p = game.player
    for _, shot in ipairs({{60, "125_jungle_camp"}, {330, "126_jungle_bridge"}, {1500, "127_jungle_ruins"},
            {2060, "128_jungle_waterfall"}, {2540, "129_jungle_log"}, {3150, "129_jungle_outpost"}}) do
        teleport(p, shot[1], 40)
        SimTest.waitUntil(function() return p.onGround end, 90, "landed at " .. shot[1])
        SimTest.waitFrames(6)
        SimTest.screenshot(shot[2])
    end
    -- the cave's still in view at the far end (the backdrop scrolls slower)
    local caveX = Background.cave("jungle")
    local onScreen = caveX - Background.scroll()
    SimTest.expect(onScreen > -60 and onScreen < DISPLAY_WIDTH + 60, "the cave's in view at the far end: " .. onScreen)
    -- run it: from the start, right, jumping now and then, to the outpost
    teleport(p, PLAYER_START_X, 200)
    SimTest.waitUntil(function() return p.onGround end, 90, "back at the start")
    SimTest.hold(H.RIGHT)
    local frames, stuckAt, stuck = 0, p.position.x, 0
    while p.position.x < 3200 and frames < 1800 do
        if frames % 24 == 0 then
            SimTest.holdFor(H.A, 10)   -- a full jump
            frames += 10
        else
            SimTest.waitFrames(1)
            frames += 1
        end
        if math.abs(p.position.x - stuckAt) < 1 then stuck += 1 else stuck, stuckAt = 0, p.position.x end
        SimTest.expect(stuck < 120, "never stuck: stopped at x=" .. math.floor(p.position.x))
    end
    SimTest.releaseAll()
    Debug.freezeEnemies = false
    SimTest.expect(p.position.x >= 3200, ("ran to the outpost: x=%d after %d frames"):format(math.floor(p.position.x), frames))
    SimTest.expectEq(game.cameraX, CAMERA_MAX_X, "the camera at the far end")
end)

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
    SimTest.expectEq(Level.current.general, "nr1", "the general comes in a sub")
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

SimTest.add("levels: wave 3 the snowfield, 5 the reef, 7 Ember Crags, 9 the Bayou, 11 Cloud Isles, 13 the moon, 15 the jungle", function()
    local game = setup()
    for _, step in ipairs({{3, "snow"}, {5, "reef"}, {7, "embers"}, {9, "swamp"}, {11, "sky"}, {13, "moon"}, {15, "jungle"}}) do
        game.director.wave = step[1]
        game:startWave()
        SimTest.waitFrames(5)
        SimTest.expectEq(Level.current.name, step[2], "wave " .. step[1])
        SimTest.expect(game.sky.kind ~= "rain" or step[2] == "jungle" or step[2] == "swamp" or step[2] == "sky", "weather suits the level")
    end
end)

SimTest.add("jungle: toucans drawn in code, every frame, beside the original sheet", function()
    local game = setup()
    local new, classic = ToucanArt.imagetable(), Assets.imagetable("images/map/toucan")
    SimTest.expectEq(new:getLength(), 24, "the same 24 frames as the sheet")
    local w, h = new:getImage(1):getSize()
    SimTest.expect(w == 64 and h == 47, "the same size")
    SimTest.expect(Settings.get("toucanLook") == "new", "new by default")
    local found = false
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if s.tag == "toucan" then found = found or s:getImage() ~= nil end
    end
    SimTest.expect(found, "toucans in the jungle")
    if SimTest.outDir and playdate.simulator then
        local sheet = gfx.image.new(6 * 66, 8 * 49, gfx.kColorWhite)
        gfx.pushContext(sheet)
            for i = 1, 24 do
                local col, row = (i - 1) % 6, (i - 1) // 6
                new:getImage(i):draw(col * 66, row * 49)
                classic:getImage(i):draw(col * 66, (row + 4) * 49)
            end
        gfx.popContext()
        playdate.simulator.writeToFile(sheet:scaledImage(2), SimTest.outDir .. "/jungle_toucans.png")
    end
    H.pinHelicopter(game)
    SimTest.waitFrames(20)
    SimTest.screenshot("jungle_toucans_in_game")
end)
