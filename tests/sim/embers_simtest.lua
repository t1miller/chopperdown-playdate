---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Ember Crags (the dragons' land: lava pits, heat vents, ravens, the
-- general's flamethrower half-track) and a band for each map: the dragons
-- gather in Ember Crags' mountain, the legends everywhere else, each
-- band's count saved on its own.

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

-- Ember Crags, the helicopter parked out of the way
local function onEmbers()
    local game = H.freshGame()
    game:loadLevel("embers")
    game.sky:set("clear")
    local heli = H.spawnOnly(game, "gunship", "hover")
    heli:stopFlying()
    heli.phase = "hover"
    heli.hoverLeft = math.huge
    heli:moveTo(-400, -100)
    heli.gun:stopShooting()
    SimTest.waitFrames(30)
    SimTest.waitUntil(function() return game.player.onGround end, 200, "player lands in Ember Crags")
    return game
end

-- puts the player at x, dropped onto the ground there
local function standAt(game, x, y)
    local p = game.player
    p.position.x, p.position.y = x, y or 100
    p.vx, p.vy = 0, 0
    p.onGround = false
    p:moveTo(p.position.x, p.position.y)
    SimTest.waitFrames(2)
    SimTest.waitUntil(function() return p.onGround end, 120, "landing at " .. x)
end

SimTest.add("embers: the dragons' land is in the rotation, with lava, vents, ravens and salamanders", function()
    local game = onEmbers()
    SimTest.expectEq(Level.current.name, "embers", "Ember Crags")
    SimTest.expectEq(Level.current.title, "EMBER CRAGS", "its banner")
    local found = false
    for _, name in ipairs(Director.LEVELS) do found = found or name == "embers" end
    SimTest.expect(found, "in the level rotation")
    SimTest.expectEq(countOf(LavaPit), 3, "two lava pits and the moat")
    SimTest.expectEq(countOf(HeatVent), 3, "heat vents")
    SimTest.expectEq(countOf(Raven), 3, "ravens")
    SimTest.expect(countOf(Salamander) >= 2, "salamanders")
    SimTest.expect(Map.current:groundY(PLAYER_START_X) >= 200, "solid ground at the start")
    SimTest.screenshot("embers_01_start")
    standAt(game, 540, 150)
    SimTest.expect(game.player.position.y <= 182, "the drawbridge holds you up over the moat")
    SimTest.waitFrames(10)
    SimTest.screenshot("embers_02_drawbridge")
    standAt(game, 700, 60)
    SimTest.waitFrames(10)
    SimTest.screenshot("embers_03_tower")
    standAt(game, 1000, 60)
    SimTest.waitFrames(10)
    SimTest.screenshot("embers_04_crags")
end)

SimTest.add("embers: lava burns you and bounces you out", function()
    local game = onEmbers()
    local p = game.player
    p.health = p.maxHealth
    standAt(game, 290, 120)   -- into the first pit
    SimTest.waitUntil(function() return p.health < p.maxHealth end, 60, "burnt")
    SimTest.expect(p.vy < 0 or p.position.y < 215, "bounced back up")
    SimTest.screenshot("embers_05_lava")
end)

SimTest.add("embers: a heat vent's hot air carries you up", function()
    local game = onEmbers()
    local p = game.player
    local vent = firstOf(HeatVent) --[[@as HeatVent]]
    standAt(game, vent.x, vent.y - 40)
    local groundY = p.position.y
    vent.t = 74   -- about to blow
    local highest = groundY
    for _ = 1, 40 do
        SimTest.waitFrames(1)
        highest = math.min(highest, p.position.y)
    end
    SimTest.expect(highest < groundY - 30, ("lifted: %.0f -> %.0f"):format(groundY, highest))
    SimTest.screenshot("embers_06_vent")
end)

SimTest.add("embers: the general rides a half-track and hoses you with flame", function()
    local game = onEmbers()
    Debug.godMode = true
    standAt(game, 140)
    local jeep = game:spawnJeep(1)
    SimTest.expectEq(jeep.modelName, "halftrack", "a half-track in Ember Crags")
    jeep.chargeCooldown = math.huge
    SimTest.waitUntil(function() return jeep.onGround end, 150, "it lands")
    jeep.facingLeft = jeep.x > game.player.position.x
    jeep.x = game.player.position.x + (jeep.facingLeft and 70 or -70)
    jeep:moveTo(jeep.x, jeep.y)
    jeep.grenadeLeft = 1
    SimTest.waitUntil(function() return firstOf(FlamePuff) ~= nil end, 30, "flames")
    SimTest.waitFrames(10)
    SimTest.screenshot("embers_07_flamethrower")
    Debug.godMode = false
end)

SimTest.add("bands: each map has its own band, counted on its own", function()
    local game = H.freshGame()
    Settings.set("bandPerMap", "on")
    Bands.resetAll()
    game.band:setMembers(0)
    SimTest.waitFrames(2)
    SimTest.expectEq(game.band.key, "legends", "the legends in the jungle")
    game.band:setMembers(4)
    game:loadLevel("embers")
    SimTest.waitFrames(2)
    SimTest.expectEq(game.band.key, "dragon", "the dragons in Ember Crags")
    SimTest.expectEq(game.band.members, 0, "none of them here yet")
    SimTest.expectEq(game.band:band().members[1], "elderdragon", "the elder leads them in")
    game.band:setMembers(11)
    SimTest.expectEq(Save.get("band_dragon"), 11, "the dragons' count is saved")
    SimTest.expectEq(Save.get("band"), 4, "the legends' too, separately")
    game:loadLevel("jungle")
    SimTest.waitFrames(2)
    SimTest.expectEq(game.band.members, 4, "back to the legends in the jungle")
    Settings.set("bandPerMap", "off")
    game:loadLevel("embers")
    SimTest.waitFrames(2)
    SimTest.expectEq(game.band.key, "legends", "setting off: the legends everywhere")
    Settings.reset()
    Bands.resetAll()
end)

SimTest.add("bands: the dragons, every one, and their cave full", function()
    local game = onEmbers()
    Settings.set("bandPerMap", "on")
    SimTest.waitFrames(2)
    -- every dragon in every pose, zoomed, for a visual check
    if SimTest.outDir and playdate.simulator then
        -- standing and playing, four to a row
        local members = Bands.LIST.dragon.members
        local sheet = gfx.image.new(4 * 40, 3 * 48, gfx.kColorWhite)
        gfx.pushContext(sheet)
            for i, name in ipairs(members) do
                local img = Creatures.image(name, 3)
                local col, row = (i - 1) % 4, (i - 1) // 4
                img:draw(col * 40 + 4, row * 48 + 46 - select(2, img:getSize()))
            end
        gfx.popContext()
        playdate.simulator.writeToFile(sheet:scaledImage(4), SimTest.outDir .. "/embers_08_dragons.png")
    end
    game.band:setMembers(11)
    -- stand on the drawbridge: from there the cave's mid-screen
    standAt(game, 543, 100)
    SimTest.waitFrames(60)   -- (the popups fade)
    local caveX = Background.cave("embers")
    local x = caveX - Background.scroll()
    SimTest.expect(x > 60 and x < 340, "the cave's on screen: " .. x)
    SimTest.expect(game.band.cutawaySprite:isVisible(), "the cave's open")
    SimTest.screenshot("embers_09_dragon_cave")
    -- and the cave, zoomed
    if SimTest.outDir and playdate.simulator then
        local _, floorY = Background.cave("embers")
        local screen = gfx.getDisplayImage()
        local crop = gfx.image.new(240, 120, gfx.kColorWhite)
        gfx.pushContext(crop)
            screen:draw(120 - x, 110 - floorY)
        gfx.popContext()
        playdate.simulator.writeToFile(crop:scaledImage(3), SimTest.outDir .. "/embers_10_dragon_cave_zoom.png")
        -- the cave alone, the dragons' and the legends'
        playdate.simulator.writeToFile(game.band:caveSnapshot():scaledImage(3), SimTest.outDir .. "/embers_11_cave_dragons.png")
        Settings.set("bandPerMap", "off")
        SimTest.waitFrames(2)
        game.band:setMembers(11)
        SimTest.waitFrames(3)
        playdate.simulator.writeToFile(game.band:caveSnapshot():scaledImage(3), SimTest.outDir .. "/embers_12_cave_legends.png")
    end
    Bands.resetAll()
    Settings.reset()
end)
