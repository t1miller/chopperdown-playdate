---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- The Bayou: murky pools you wade through, lily pads that sink, swamp gas
-- you can shoot, an alligator that snaps, herons, dragonflies and frogs,
-- fog, the general's airboat, and the swamp jug band in its mud cave.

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

-- the Bayou, the helicopter parked out of the way
local function onSwamp()
    local game = H.freshGame()
    game:loadLevel("swamp")
    game.sky:set("rain")
    game.sky:set("clear")
    local heli = H.spawnOnly(game, "gunship", "hover")
    heli:stopFlying()
    heli.phase = "hover"
    heli.hoverLeft = math.huge
    heli:moveTo(-400, -100)
    heli.gun:stopShooting()
    SimTest.waitFrames(30)
    SimTest.waitUntil(function() return game.player.onGround end, 200, "player lands in the Bayou")
    return game, heli
end

-- puts the player at x, dropped onto whatever's there
local function standAt(game, x, y)
    local p = game.player
    p.position.x, p.position.y = x, y or 100
    p.vx, p.vy = 0, 0
    p.onGround = false
    p:moveTo(p.position.x, p.position.y)
    SimTest.waitFrames(2)
    SimTest.waitUntil(function() return p.onGround end, 120, "landing at " .. x)
end

SimTest.add("swamp: the Bayou is in the rotation, with pools, pads, gas, a gator and critters", function()
    local game = onSwamp()
    SimTest.expectEq(Level.current.title, "THE BAYOU", "its banner")
    local found = false
    for _, name in ipairs(Director.LEVELS) do found = found or name == "swamp" end
    SimTest.expect(found, "in the level rotation")
    SimTest.expectEq(countOf(MurkyWater), 3, "three murky pools")
    SimTest.expectEq(countOf(LilyPad), 4, "lily pads")
    SimTest.expectEq(countOf(SwampGas), 3, "swamp gas")
    SimTest.expectEq(countOf(Gator), 1, "an alligator")
    SimTest.expectEq(countOf(Heron), 1, "a heron")
    SimTest.expect(countOf(Dragonfly) >= 1 and countOf(Frog) >= 1, "dragonflies and frogs")
    SimTest.expect(Map.current:groundY(PLAYER_START_X) >= 200, "solid ground at the start")
    SimTest.screenshot("swamp_01_start")
    standAt(game, 560)
    SimTest.expect(game.player.position.y <= 142, "up on the boardwalk")
    SimTest.waitFrames(10)
    SimTest.screenshot("swamp_02_boardwalk")
    standAt(game, 720)
    SimTest.waitFrames(10)
    SimTest.screenshot("swamp_03_shack")
    standAt(game, 1000)
    SimTest.waitFrames(10)
    SimTest.screenshot("swamp_04_far_bank")
end)

SimTest.add("swamp: wading through a pool is slow going", function()
    local game = onSwamp()
    local p = game.player
    standAt(game, 306, 190)   -- (between two lily pads)
    SimTest.expect(Map.current:wadeAt(p.position.x) ~= nil, "in a pool")
    local names = {}
    for k, v in pairs(Player.FOOTING) do names[v] = k end
    SimTest.expectEq(names[p:footing()], "wade", ("wading (at %.0f, %.0f)"):format(p.position.x, p.position.y))
    standAt(game, 140)
    SimTest.expectEq(names[p:footing()], "normal", "on the bank: normal footing")
end)

SimTest.add("swamp: a lily pad holds you a moment, then sinks", function()
    local game = onSwamp()
    local p = game.player
    local pad = firstOf(LilyPad) --[[@as LilyPad]]
    standAt(game, pad.x, pad.y - 20)
    SimTest.expect(p.position.y <= pad.homeY + 2, "standing on the pad: " .. p.position.y)
    SimTest.screenshot("swamp_05_lilypad")
    SimTest.waitUntil(function() return pad.state == "under" end, 120, "the pad sinks")
    SimTest.waitFrames(10)
    SimTest.expect(p.position.y > pad.homeY + 8, "down in the water")
end)

SimTest.add("swamp: shoot a fat bubble of swamp gas and it blows up the helicopter over it", function()
    local game, heli = onSwamp()
    local gas = firstOf(SwampGas) --[[@as SwampGas]]
    gas.state, gas.t = "fat", 0
    gas:setVisible(true)
    gas:setCollideRect(2, 2, 18, 18)
    heli:moveTo(gas.x - heli.width / 2, gas.y - 50)
    local health = heli.health
    SimTest.expect(gas:hit(), "the shot pops it")
    SimTest.expect(heli.health < health, ("the blast hits the helicopter: %d -> %d"):format(health, heli.health))
    SimTest.expectEq(gas.state, "rest", "gone till the next bubble")
    SimTest.waitFrames(3)
    SimTest.screenshot("swamp_06_gas_blast")
end)

SimTest.add("swamp: the alligator lies like a log, then snaps when you wade close", function()
    local game = onSwamp()
    local p = game.player
    p.health = p.maxHealth
    local gator = firstOf(Gator) --[[@as Gator]]
    -- beside it, on the pool's side (it may lie near an end)
    local pool = gator.pool
    local side = gator.x + 26 < pool.x2 - 4 and 26 or -26
    standAt(game, gator.x + side, 190)
    SimTest.waitUntil(function() return gator.state == "open" end, 30, "jaws open")
    SimTest.screenshot("swamp_07_gator")
    SimTest.waitUntil(function() return p.health < p.maxHealth end, 40, "snap")
end)

SimTest.add("swamp: the general rides an airboat", function()
    local game = onSwamp()
    standAt(game, 140)
    local jeep = game:spawnJeep(1)
    SimTest.expectEq(jeep.modelName, "airboat", "an airboat in the Bayou")
    jeep.grenadeLeft = math.huge
    SimTest.waitUntil(function() return jeep.onGround end, 150, "it lands")
    SimTest.waitFrames(20)
    SimTest.screenshot("swamp_08_airboat")
end)

SimTest.add("swamp: fog hides all but what's near you", function()
    local game = onSwamp()
    game.sky:set("fog")
    SimTest.waitFrames(3)
    SimTest.expect(firstOf(FogOverlay) ~= nil, "fog")
    SimTest.screenshot("swamp_09_fog")
    game.sky:set("clear")
    SimTest.waitFrames(1)
    SimTest.expect(firstOf(FogOverlay) == nil, "fog lifts")
end)

SimTest.add("bands: the swamp jug band, every one, and their cave full", function()
    local game = onSwamp()
    Settings.set("bandPerMap", "on")
    SimTest.waitFrames(2)
    SimTest.expectEq(game.band.key, "swamp", "the jug band in the Bayou")
    if SimTest.outDir and playdate.simulator then
        local members = Bands.LIST.swamp.members
        local sheet = gfx.image.new(4 * 40, 3 * 48, gfx.kColorWhite)
        gfx.pushContext(sheet)
            for i, name in ipairs(members) do
                local img = Creatures.image(name, 3)
                local col, row = (i - 1) % 4, (i - 1) // 4
                img:draw(col * 40 + 4, row * 48 + 46 - select(2, img:getSize()))
            end
        gfx.popContext()
        playdate.simulator.writeToFile(sheet:scaledImage(4), SimTest.outDir .. "/swamp_10_band.png")
    end
    game.band:setMembers(11)
    SimTest.waitFrames(5)
    if SimTest.outDir and playdate.simulator then
        playdate.simulator.writeToFile(game.band:caveSnapshot():scaledImage(3), SimTest.outDir .. "/swamp_11_cave.png")
    end
    Bands.resetAll()
    Settings.reset()
end)
