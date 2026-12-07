---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Cloud Isles: clouds you stand on and jump up through, wind gusts, the
-- cloud that catches you when you fall, the general's gyrocopter, and the
-- winged ones in their floating mountain.

local gfx <const> = playdate.graphics

local function firstOf(cls)
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, cls) then return s end
    end
end

local function countOf(cls)
    local n = 0
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, cls) then n += 1 end
    end
    return n
end

local function onSky()
    local game = H.freshGame()
    game:loadLevel("sky")
    game.sky:set("clear")
    local heli = H.spawnOnly(game, "gunship", "hover")
    heli:stopFlying()
    heli.phase = "hover"
    heli.hoverLeft = math.huge
    heli:moveTo(-400, -100)
    heli.gun:stopShooting()
    Map.current.wind.calmLeft = math.huge   -- no gusts unless a test asks
    SimTest.waitFrames(30)
    SimTest.waitUntil(function() return game.player.onGround end, 200, "player lands on Cloud Isles")
    return game
end

local function standAt(game, x, y)
    local p = game.player
    p.position.x, p.position.y = x, y or 100
    p.vx, p.vy = 0, 0
    p.onGround = false
    p:moveTo(p.position.x, p.position.y)
    SimTest.waitFrames(2)
    SimTest.waitUntil(function() return p.onGround end, 120, "landing at " .. x)
end

SimTest.add("sky: Cloud Isles is in the rotation, islands, clouds, wind and geese", function()
    local game = onSky()
    SimTest.expectEq(Level.current.title, "CLOUD ISLES", "its banner")
    local found = false
    for _, name in ipairs(Director.LEVELS) do found = found or name == "sky" end
    SimTest.expect(found, "in the level rotation")
    SimTest.expectEq(countOf(Cloud), 5, "clouds")
    SimTest.expect(firstOf(Wind) ~= nil and firstOf(Windsock) ~= nil, "wind, and a windsock")
    SimTest.expect(firstOf(Geese) ~= nil, "geese")
    SimTest.expect(Map.current:groundY(PLAYER_START_X) >= 200, "solid ground at the start")
    SimTest.expectEq(Map.current:groundY(270), DISPLAY_HEIGHT, "nothing under the first gap")
    SimTest.screenshot("sky_01_start")
    standAt(game, 400)
    SimTest.waitFrames(10)
    SimTest.screenshot("sky_02_beanstalk")
    standAt(game, 640)
    SimTest.waitFrames(10)
    SimTest.screenshot("sky_03_windsock")
    standAt(game, 1000)
    SimTest.waitFrames(10)
    SimTest.screenshot("sky_04_far_isle")
end)

SimTest.add("sky: a cloud holds you up from above, and you jump up through it", function()
    local game = onSky()
    local p = game.player
    local cloud = Map.current.clouds[1]
    standAt(game, cloud.x, cloud.y - 30)
    SimTest.expect(math.abs(p.position.y - cloud.y) <= 3, ("standing on the cloud: %.0f vs %.0f"):format(p.position.y, cloud.y))
    SimTest.screenshot("sky_05_cloud")
    -- from under it, a jump goes up through
    local high = Map.current.clouds[4]
    p.position.x, p.position.y = high.x, high.y + 24
    p.vy = -420
    p.onGround = false
    p:moveTo(p.position.x, p.position.y)
    local top = p.position.y
    for _ = 1, 30 do
        SimTest.waitFrames(1)
        top = math.min(top, p.position.y)
    end
    SimTest.expect(top < high.y - 4, ("jumped up through it: top %.0f, cloud %.0f"):format(top, high.y))
    SimTest.waitUntil(function() return p.onGround end, 60, "comes down")
    SimTest.expect(math.abs(p.position.y - high.y) <= 3, ("and lands on top of it: %.0f vs %.0f"):format(p.position.y, high.y))
end)

SimTest.add("sky: a gust of wind shoves you sideways", function()
    local game = onSky()
    local p = game.player
    standAt(game, 140)
    local x0 = p.position.x
    Map.current.wind:gust(1)
    SimTest.waitFrames(30)
    SimTest.expect(p.position.x > x0 + 20, ("blown along: %.0f -> %.0f"):format(x0, p.position.x))
    SimTest.screenshot("sky_06_gust")
end)

SimTest.add("sky: fall off the bottom and a cloud catches you", function()
    local game = onSky()
    local p = game.player
    p.health = p.maxHealth
    standAt(game, 200)
    -- walk off into the first gap
    p.position.x, p.position.y = 270, 150
    p.vx, p.vy = 0, 0
    p.onGround = false
    p:moveTo(p.position.x, p.position.y)
    Map.current.clouds[1]:moveTo(-500, 0)   -- (out of the way)
    SimTest.waitUntil(function() return p.health < p.maxHealth end, 120, "caught")
    SimTest.expect(p.position.y < DISPLAY_HEIGHT, "back up in the level")
    SimTest.screenshot("sky_07_caught")
end)

SimTest.add("sky: the general flies a gyrocopter", function()
    local game = onSky()
    standAt(game, 140)
    local jeep = game:spawnJeep(1)
    SimTest.expectEq(jeep.modelName, "gyro", "a gyrocopter on Cloud Isles")
    jeep.grenadeLeft = math.huge
    SimTest.waitUntil(function() return jeep.onGround end, 150, "it lands")
    SimTest.waitFrames(20)
    SimTest.screenshot("sky_08_gyro")
end)

SimTest.add("bands: the winged ones, every one, and their cave full", function()
    local game = onSky()
    Settings.set("bandPerMap", "on")
    SimTest.waitFrames(2)
    SimTest.expectEq(game.band.key, "sky", "the winged ones on Cloud Isles")
    if SimTest.outDir and playdate.simulator then
        local members = Bands.LIST.sky.members
        local sheet = gfx.image.new(4 * 40, 3 * 48, gfx.kColorWhite)
        gfx.pushContext(sheet)
            for i, name in ipairs(members) do
                local img = Creatures.image(name, 3)
                local col, row = (i - 1) % 4, (i - 1) // 4
                img:draw(col * 40 + 4, row * 48 + 46 - select(2, img:getSize()))
            end
        gfx.popContext()
        playdate.simulator.writeToFile(sheet:scaledImage(4), SimTest.outDir .. "/sky_09_band.png")
    end
    game.band:setMembers(11)
    SimTest.waitFrames(5)
    if SimTest.outDir and playdate.simulator then
        playdate.simulator.writeToFile(game.band:caveSnapshot():scaledImage(3), SimTest.outDir .. "/sky_10_cave.png")
    end
    Bands.resetAll()
    Settings.reset()
end)
