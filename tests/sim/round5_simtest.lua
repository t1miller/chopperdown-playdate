---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Fifth round: rail flash, projectile physics, spotlight lamps, banner and
-- shake, movement feel, and the player's battle damage.

local gfx <const> = playdate.graphics

local function setup(keepShooting)
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    return game, H.pinHelicopter(game, keepShooting)
end

-- --------------------------------------------------------------- rail gun

SimTest.add("rail: hits instantly and leaves a fading flash, not a flying beam", function()
    local game, heli = setup()
    H.equip(game, "RAIL")
    SimTest.tap(H.B)
    SimTest.expect(heli.health < 100, "hit on the same frame it fired")
    SimTest.expectEq(H.countClass(RailFlash) + H.countClass(RailBeam), 1, "beam flash (classic or new look)")
    SimTest.expectEq(H.countClass(Projectile), 0, "no long beam image flying across the screen")
    SimTest.screenshot("100_rail_flash")
    SimTest.waitFrames(12)   -- (the new look's crackling beam lingers a little longer)
    SimTest.expectEq(H.countClass(RailFlash) + H.countClass(RailBeam), 0, "flash gone after a few frames")
end)

SimTest.add("rail: walls stop it; a crashing helicopter doesn't", function()
    local game, heli = setup()
    -- aimed into the ground: stops at the wall, hits nothing
    local hit = RailShot(game.player.position.x + 20, 200, 90, AMMO_TYPE.RAIL, 1)
    SimTest.expect(hit == nil, "stopped by the ground")
    heli:takeDown()
    local hx, hy = heli:aimPoint()
    local x, y = game.gun:muzzle()
    hit = RailShot(x, y, angleTo(x, y, hx, hy + 20), AMMO_TYPE.RAIL, 1)
    SimTest.expect(hit ~= heli, "passes through a helicopter that's already going down")
end)

-- ------------------------------------------------------ projectile physics

local function latest(cls)
    local found
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, cls) then found = s end
    end
    return found
end

SimTest.add("physics: rockets launch slowly, accelerate and trail smoke", function()
    local game = setup()
    local rocket = Projectile(game.player.position.x, 150, 0, AMMO_TYPE.RPG)
    local s0 = rocket.speed
    SimTest.waitFrames(8)
    SimTest.expect(rocket.speed > s0 * 2, ("accelerates: %.1f -> %.1f"):format(s0, rocket.speed))
    local puffs = 0
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, TrailPuff) and s:isVisible() then puffs += 1 end
    end
    SimTest.expect(H.countClass(Smoke) > 0 or puffs > 0, "smoke trail (classic or new look)")
    SimTest.screenshot("101_rocket")
end)

SimTest.add("physics: grenades arc, bounce, then go off when the fuse runs out", function()
    local game = setup()
    -- thrown just below level so it hits the ground left of the pit quickly
    local g = Projectile(60, 160, 10, AMMO_TYPE.GRENADE)
    local log = {}
    local peakY = g.y
    local bounced = false
    for _ = 1, 120 do
        peakY = math.min(peakY, g.y)
        if g.bounces < AMMO_TYPE.GRENADE.bounces then bounced = true end
        log[#log + 1] = ("%.0f,%.0f b%d"):format(g.x, g.y, g.bounces)
        if g.destroyed then break end
        coroutine.yield()
    end
    SimTest.expect(bounced, "bounced off the ground: " .. table.concat(log, " "))
    SimTest.expect(g.destroyed, "exploded (fuse or last bounce)")
    SimTest.expect(H.countClass(Blast) > 0, "explosion")
end)

SimTest.add("physics: auto-aim lobs grenades and a-bombs in an arc that lands on the helicopter", function()
    for _, name in ipairs({"GRENADE", "ABOMB"}) do
        local game, heli = setup()
        heli:moveTo(heli.x + 90, 0)   -- off to the side
        H.equip(game, name)
        SimTest.waitFrames(3)
        local gun = game.gun
        local hx, hy = heli:aimPoint()
        local straight = angleTo(gun.x, gun.y, hx, hy)
        SimTest.expect(gun.angle < straight - 3, ("%s aims above the straight line: %.0f vs %.0f"):format(name, gun.angle, straight))
        local start = heli.health
        SimTest.tap(H.B)
        SimTest.waitUntil(function() return heli.health < start or heli.phase == "crash" end, 150, name .. " to land on it")
    end
end)

-- ------------------------------------------------------------ spotlight

SimTest.add("night: each helicopter has a lamp, and the beam comes from it and stays steady", function()
    local game, heli = setup()
    heli:moveTo(game.player.position.x + 20, 0)
    game.sky:set("night")
    SimTest.waitFrames(3)
    local lamp = game.sky.lamps[heli]
    SimTest.expect(lamp ~= nil, "a lamp on the helicopter")
    local light = game.sky.overlay.lights[1]
    SimTest.expect(math.abs(light.x - lamp.x) < 1 and math.abs(light.y - (lamp.y + 2)) < 1, "beam starts at the lamp")
    local groundY = light.ty
    SimTest.holdFor(H.A, 10)
    local steady = true
    for _ = 1, 15 do
        if game.sky.overlay.lights[1].ty ~= groundY then steady = false end
        coroutine.yield()
    end
    SimTest.expect(steady, "the pool of light stays on the ground while the player jumps")
    SimTest.screenshot("102_night_lamp")
    heli:takeDown()
    SimTest.waitUntil(function() return heli.exploded end, 60, "crash")
    SimTest.waitFrames(2)
    SimTest.expect(game.sky.lamps[heli] == nil, "lamp removed with the helicopter")
end)

-- ------------------------------------------------------- banner and shake

SimTest.add("banner: outlined text sliding in, no black slab", function()
    local game = setup()
    Banner("WAVE 5", "BOSS INCOMING")
    SimTest.waitFrames(12)
    local screen = gfx.getDisplayImage()
    -- along the banner's band, away from the text: mostly not black (the
    -- scenery shows through)
    local black = 0
    for x = 4, 396, 8 do
        if screen:sample(x, 90) == gfx.kColorBlack then black += 1 end
    end
    SimTest.expect(black < 25, "no black band behind the text: " .. black .. " of 50 black")
    SimTest.screenshot("103_banner")
end)

SimTest.add("shake: the HUD stays still while the world shakes", function()
    local game = setup()
    local hudY = game.hud.y
    Effects.shake(20, 6)
    local moved = false
    for _ = 1, 10 do
        coroutine.yield()
        local _, oy = gfx.getDrawOffset()
        if oy ~= 0 then moved = true end
        SimTest.expectEq(game.hud.y, hudY, "HUD in place")
    end
    SimTest.expect(moved, "world shook")
end)

-- --------------------------------------------------------------- movement

SimTest.add("movement: coyote time and jump buffering", function()
    local game = setup()
    local p = game.player
    -- just ran off a ledge: still allowed to jump for a moment
    p.onGround, p.coyote = false, 3
    SimTest.tap(H.A)
    SimTest.expect(p.vy < 0, "jumped during coyote time")
    SimTest.waitUntil(function() return p.onGround end, 90, "landing")
    -- pressed a little before landing: the jump happens on landing
    SimTest.holdFor(H.A, 14)
    SimTest.waitUntil(function() return p.vy > 0 and p.position.y > 180 end, 90, "falling near the ground")
    SimTest.tap(H.A)
    SimTest.waitUntil(function() return p.onGround or p.vy < 0 end, 20, "landing")
    SimTest.waitFrames(2)
    SimTest.expect(p.vy < 0 or not p.onGround, "buffered jump went off on landing")
end)

SimTest.add("movement: holding A no longer glides on the way down", function()
    local game = setup()
    local p = game.player
    -- air time of a full jump, counted from the press; A either stays held
    -- all the way down or is let go at the top
    local function airFrames(holdingAllTheWay)
        SimTest.waitUntil(function() return p.onGround end, 90, "ground")
        SimTest.waitFrames(3)
        SimTest.hold(H.A)
        SimTest.just[H.A] = true
        local frames = 0
        repeat
            frames += 1
            coroutine.yield()
            if not holdingAllTheWay and p.vy > 0 then SimTest.release(H.A) end
        until p.onGround and frames > 3
        SimTest.release(H.A)
        return frames
    end
    local held = airFrames(true)
    local released = airFrames(false)
    SimTest.expect(math.abs(held - released) <= 2, ("same air time whether A stays held: %d vs %d"):format(held, released))
end)

SimTest.add("movement: turning around is snappy", function()
    local game = setup()
    local p = game.player
    SimTest.holdFor(H.RIGHT, 30)
    SimTest.hold(H.LEFT)
    SimTest.waitFrames(4)
    SimTest.release(H.LEFT)
    SimTest.expect(p.vx < 0, "already moving left after 4 frames: " .. p.vx)
end)

SimTest.add("movement: a tap moves at once and stops at once", function()
    local game = setup()
    local p = game.player
    SimTest.waitUntil(function() return p.onGround end, 90, "on the ground")
    local x0 = p.position.x
    SimTest.holdFor(H.RIGHT, 1)
    SimTest.expect(p.position.x - x0 >= 3, ("one frame of right moves 3+ px: %.1f"):format(p.position.x - x0))
    SimTest.waitFrames(1)
    local x1 = p.position.x
    SimTest.waitFrames(30)
    SimTest.expect(p.position.x - x1 < 6, ("stops within a few px after letting go: %.1f"):format(p.position.x - x1))
    -- a short tap covers real ground
    x0 = p.position.x
    SimTest.holdFor(H.RIGHT, 5)
    SimTest.waitFrames(20)
    SimTest.expect(p.position.x - x0 >= 15, ("a 5-frame tap moves 15+ px: %.1f"):format(p.position.x - x0))
end)

SimTest.add("movement: steering in the air turns you at once", function()
    local game = setup()
    local p = game.player
    SimTest.waitUntil(function() return p.onGround end, 90, "on the ground")
    SimTest.holdFor(H.RIGHT, 10)
    SimTest.hold(H.RIGHT)
    SimTest.tap(H.A)
    SimTest.waitFrames(4)
    SimTest.releaseAll()
    SimTest.expect(not p.onGround, "in the air")
    SimTest.expect(p.vx > 0, "moving right in the air: " .. p.vx)
    SimTest.holdFor(H.LEFT, 1)
    SimTest.expect(not p.onGround and p.vx < 0, "moving left the frame after pressing left mid-air: " .. p.vx)
end)

-- ----------------------------------------------------------- battle damage

SimTest.add("damage: the player looks more beaten up in five stages", function()
    local game = setup()
    local p = game.player
    local stages = {}
    for _, hp in ipairs({100, 75, 55, 35, 10}) do
        p.health = hp
        SimTest.waitFrames(2)
        stages[#stages + 1] = p:damageStage()
        local shown = Player.stageImages(Settings.get("playerOutline"))   -- (outlined, by default)
        SimTest.expect(p:getImage() == shown[p:damageStage()]:getImage(p.shownFrame), "shows stage " .. p:damageStage())
    end
    SimTest.expectEq(table.concat(stages, ","), "1,2,3,4,5", "five stages")
    -- every stage's frames side by side, for a visual check
    if SimTest.outDir and playdate.simulator then
        local sheet = gfx.image.new(17 * 6 + 10, 30 * 5 + 8, gfx.kColorWhite)
        gfx.pushContext(sheet)
        for s = 1, 5 do
            for f = 1, 6 do Player.STAGE_IMAGES[s]:getImage(f):draw((f - 1) * 18 + 2, (s - 1) * 31 + 2) end
        end
        gfx.popContext()
        playdate.simulator.writeToFile(sheet, SimTest.outDir .. "/104_damage_stages.png")
    end
    p.health = 100
end)
