---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- The creatures' band: mythical creatures walk into the cave one at a time,
-- each adding its instrument to Hava Nagila, until they all play together
-- around the fire. (Music is muted in tests; Music.state says what would play.)

local gfx <const> = playdate.graphics

local function setup(members)
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    H.pinHelicopter(game)
    if members then game.band:setMembers(members) end
    return game
end

-- moves the walking creature to just short of the cave and lets it walk in
local function walkIn(band)
    local w = band:current()
    local caveX = Background.cave(Level.current.background)
    w.x = caveX - w.dir * 3
    local before = band.members
    SimTest.waitUntil(function() return band.members == before + 1 end, 60, "creature enters the cave")
end

SimTest.add("band: bigfoot comes first, playing the pan flute, and lights a fire in the cave", function()
    local game = setup()
    local band = game.band
    SimTest.expectEq(band.members, 0, "nobody in the cave yet")
    SimTest.expect(band:current() == nil and not band.walkerSprite:isVisible(), "nobody walking at first")
    SimTest.expect(band.waitLeft >= 3 * 30 and band.waitLeft <= 6 * 30, "bigfoot comes soon: " .. band.waitLeft)
    SimTest.expect(not Music.state.playing, "no music before him")
    SimTest.expect(not band.fireSprite:isVisible(), "no fire yet")
    SimTest.screenshot("130_band_cave")

    band.waitLeft = 1
    SimTest.waitFrames(2)
    local w = band:current()
    SimTest.expectEq(w and w.name, "bigfoot", "bigfoot first")
    SimTest.expectEq(Song.PARTS[1].instrument, "panflute", "playing the pan flute")
    SimTest.expect(Music.state.playing, "his part plays")
    SimTest.expectEq(Music.state.members, 1, "only his part")
    SimTest.expectEq(Music.state.featured, 1, "loud: he's out here")
    SimTest.expect(band.walkerSprite:isVisible(), "walker shown")
    SimTest.expect(band.walkerSprite:getZIndex() < Z.MAP, "behind the level")

    -- walks toward the cave
    local caveX = Background.cave(Level.current.background)
    local d0 = math.abs(w.x - caveX)
    SimTest.waitFrames(40)
    SimTest.expect(math.abs(w.x - caveX) < d0 - 10, ("walking to the cave: %.1f -> %.1f"):format(d0, math.abs(w.x - caveX)))
    w.x = caveX - w.dir * 60
    SimTest.waitFrames(2)   -- (drawn at its new spot a frame later)
    SimTest.screenshot("131_band_bigfoot")

    walkIn(band)
    SimTest.expect(band:current() == nil, "inside now")
    SimTest.expect(Music.state.playing, "the music keeps going once he's in")
    SimTest.expectEq(Music.state.members, 1, "his part, from the cave")
    SimTest.expectEq(Save.get("band"), 1, "saved")
    SimTest.waitFrames(2)
    SimTest.expect(band.fireSprite:isVisible(), "fire lit")
    SimTest.screenshot("132_band_fire")
end)

SimTest.add("band: the next creature only comes once the one before is inside", function()
    local game = setup(1)
    local band = game.band
    band.waitLeft = 1
    SimTest.waitFrames(2)
    SimTest.expectEq(band:current().name, "dragon", "the dragon is next")
    SimTest.expectEq(Music.state.members, 2, "bigfoot's part, from the cave, and the dragon's")
    SimTest.expectEq(Music.state.featured, 2, "the dragon plays loud")
    band.waitLeft = 1
    SimTest.waitFrames(30)
    SimTest.expectEq(band:current().index, 2, "still the dragon: no one else while it walks")
    SimTest.expect(not Debug.summonCreature(), "can't summon another while one walks")
    walkIn(band)
    SimTest.expectEq(band.members, 2, "two in the cave")
    SimTest.expect(band.waitLeft >= 25 * 30, "a gap before the next: " .. band.waitLeft)
    SimTest.expect(Music.state.playing and Music.state.members == 2 and Music.state.featured == nil, "both keep playing in the gap")
    SimTest.waitFrames(60)
    SimTest.expect(Music.state.playing, "still playing")
    SimTest.expect(Debug.summonCreature(), "debug: summon the next now")
    SimTest.expectEq(band:current().name, "minotaur", "the minotaur next")
end)

SimTest.add("band: eleven creatures, each with its own instrument and part", function()
    local creatures, instruments = {}, {}
    for _, p in ipairs(Song.PARTS) do
        creatures[p.creature], instruments[p.instrument] = true, true
        for pose = 1, 4 do
            local img = Creatures.image(p.creature, pose)
            local w, h = img:getSize()
            SimTest.expect(w >= 28 and h == 32, p.creature .. " image size")
        end
    end
    local n = 0
    for _ in pairs(creatures) do n += 1 end
    SimTest.expectEq(n, 11, "eleven creatures")
    n = 0
    for _ in pairs(instruments) do n += 1 end
    SimTest.expectEq(n, 11, "eleven instruments")
    SimTest.expectEq(#Creatures.NAMES, 11, "a drawing for each")

    -- every creature in every pose, zoomed, for a visual check
    if SimTest.outDir and playdate.simulator then
        local sheet = gfx.image.new(4 * 36 + 8, 11 * 36 + 8, gfx.kColorWhite)
        gfx.pushContext(sheet)
            for i, p in ipairs(Song.PARTS) do
                for pose = 1, 4 do
                    Creatures.image(p.creature, pose):draw(4 + (pose - 1) * 36, 4 + (i - 1) * 36)
                end
            end
        gfx.popContext()
        playdate.simulator.writeToFile(sheet:scaledImage(3), SimTest.outDir .. "/134_band_creatures.png")
    end
end)

SimTest.add("band: the sequencer really plays: steps advance and notes sound (at zero volume)", function()
    Music.startSilentProbe()
    SimTest.waitFrames(45)
    local tracks, step, sounding = Music.probe()
    local maxSounding = sounding
    for _ = 1, 30 do
        SimTest.waitFrames(1)
        local _, _, n = Music.probe()
        if n > maxSounding then maxSounding = n end
    end
    Music.stopSilentProbe()
    SimTest.expectEq(tracks, 11, "a track per creature")
    SimTest.expect(step > 40, "the song moves along: step " .. step)
    SimTest.expect(maxSounding >= 3, "notes are sounding: up to " .. maxSounding .. " voices")
    SimTest.expect(not Music.isEnabled(), "and tests stay muted")
end)

SimTest.add("band: the last one in completes the band: all around the fire, playing the whole song", function()
    local game = setup(10)
    local band = game.band
    SimTest.expect(Debug.summonCreature(), "summon the last")
    SimTest.expectEq(band:current().name, "phoenix", "the phoenix last, with the melody")
    SimTest.expectEq(Music.state.members, 11, "all parts")
    walkIn(band)
    SimTest.expect(band:isComplete(), "complete")
    SimTest.expect(Music.state.playing and Music.state.featured == nil, "everyone loud")
    SimTest.expectEq(Music.state.members, 11, "the whole song")
    SimTest.expectEq(Music.state.loops, nil, "over and over")
    SimTest.waitFrames(3)
    SimTest.expect(band.cutawaySprite:isVisible(), "the cave opens up")
    SimTest.expect(not band.fireSprite:isVisible(), "(the small fire is in the cutaway now)")
    SimTest.screenshot("133_band_finale")
    -- in every level
    game:loadLevel("snow")
    game.sky:set("clear")
    SimTest.waitFrames(3)
    SimTest.expect(band.cutawaySprite:isVisible(), "still there in the snow")
    SimTest.screenshot("135_band_finale_snow")
    game:loadLevel("reef")
    SimTest.waitFrames(3)
    SimTest.screenshot("136_band_finale_reef")
    SimTest.waitFrames(90)
    SimTest.expect(Music.state.playing and band.cutawaySprite:isVisible(), "they keep playing")
end)

SimTest.add("band: the gathering is saved across runs and levels", function()
    local game = setup(3)
    game:newGame()
    SimTest.waitFrames(3)
    SimTest.expectEq(game.band.members, 3, "three still in the cave")
    SimTest.expect(game.band.fireSprite:isVisible(), "fire still lit")
    -- a creature walking keeps walking through a level change
    Debug.summonCreature()
    game:loadLevel("snow")
    SimTest.waitFrames(3)
    SimTest.expectEq(game.band:current().index, 4, "still walking")
    SimTest.expect(game.band.walkerSprite:isVisible(), "shown in the snow")
    SimTest.screenshot("137_band_snow_walk")
    -- the band plays from the start of a run (it doesn't wait for anyone)
    game:newGame()
    SimTest.waitFrames(2)
    SimTest.expect(Music.state.playing and Music.state.members == 3, "playing right away")
    game.band:setMembers(11)
    game:newGame()
    SimTest.waitFrames(2)
    SimTest.expect(Music.state.playing and Music.state.members == 11, "a finished band plays the whole song right away")
    Save.set("band", 0)
end)
