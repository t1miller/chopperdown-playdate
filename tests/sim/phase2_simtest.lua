---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Phase 2: paratroopers, the boss, burning wrecks and destructible scenery.

local gfx <const> = playdate.graphics

local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    return game
end

local function quietSky(game)
    local heli = H.spawnOnly(game, "gunship", "hover")
    heli:stopFlying()
    heli.phase = "hover"
    heli.hoverLeft = math.huge
    heli:moveTo(-400, -100)   -- parked out of the way
    heli.gun:stopShooting()
    return heli
end

-- ------------------------------------------------------------ paratroopers

SimTest.add("paratroopers: float down, walk over and shoot at chest height", function()
    local game = setup()
    quietSky(game)
    game.director.wave = 2
    local fake = {centerX = function() return game.player.position.x + 120 end, y = 0, height = 60}
    local soldier = game:dropTrooper(fake)
    SimTest.expect(soldier ~= nil, "dropped")
    SimTest.expectEq(soldier.state, "fall", "parachuting")
    SimTest.waitFrames(40)
    SimTest.screenshot("50_paratrooper_falling")
    SimTest.waitUntil(function() return soldier.state ~= "fall" end, 200, "landing")
    local x0 = soldier.x
    SimTest.waitUntil(function() return soldier.state == "shoot" end, 200, "getting in range")
    SimTest.expect(soldier.facingLeft, "faces the player")
    local shot
    SimTest.waitUntil(function()
        for _, b in ipairs(H.spritesTagged("bullet")) do
            if not b:isPlayerShooting() and math.abs(b.dy) < 0.01 then shot = b return true end
        end
    end, 120, "a level shot")
    local feet = soldier.y
    SimTest.expect(math.abs((feet - shot.y) - 26) < 3, "chest height: " .. (feet - shot.y))
    SimTest.screenshot("51_paratrooper_shooting")
end)

SimTest.add("paratroopers: crouching ducks under their shots", function()
    local game = setup()
    resetPerks()
    quietSky(game)
    local p = game.player
    SimTest.hold(H.DOWN)
    SimTest.waitFrames(3)
    -- a soldier's shot from the right at chest height
    Bullet(p.position.x + 60, p.position.y - 26, 180, {damage = 6, speed = 3, isPlayerShooting = false})
    SimTest.waitFrames(40)
    SimTest.expectEq(p:getHealth(), 100, "missed the crouching player")
    SimTest.release(H.DOWN)
    SimTest.waitFrames(3)
    Bullet(p.position.x + 60, p.position.y - 26, 180, {damage = 6, speed = 3, isPlayerShooting = false})
    SimTest.waitFrames(40)
    SimTest.expectEq(p:getHealth(), 94, "hits a standing player")
end)

SimTest.add("paratroopers: the gun aims at them and shots kill them for points", function()
    local game = setup()
    quietSky(game)
    game.director.wave = 2
    local soldier = game:dropTrooper({centerX = function() return game.player.position.x + 90 end, y = 120, height = 20})
    SimTest.waitUntil(function() return soldier.state ~= "fall" end, 200, "landing")
    SimTest.waitFrames(3)
    SimTest.expect(game:nearestTarget(game.gun.x, game.gun.y) == soldier, "auto-aim picks the soldier")
    SimTest.hold(H.B)
    SimTest.waitUntil(function() return not soldier:isAlive() end, 120, "the soldier to go down")
    SimTest.release(H.B)
    SimTest.expect(game.score.total >= 25, "worth points: " .. game.score.total)
    SimTest.waitUntil(function() return soldier.removed end, 90, "body removed")
end)

SimTest.add("paratroopers: none in wave 1, at most three at once", function()
    local game = setup()
    quietSky(game)
    local fake = {centerX = function() return 300 end, y = 0, height = 50}
    SimTest.expect(game:dropTrooper(fake) == nil, "none in wave 1")
    game.director.wave = 2
    for _ = 1, 5 do game:dropTrooper(fake) end
    SimTest.expectEq(#game.soldiers, 3, "capped at three")
end)

-- ------------------------------------------------------------------- boss

local function bossFight(game)
    local p = game.player   -- (mid-level, so it's all on screen)
    p.position.x = 600
    p:moveTo(p.position.x, p.position.y)
    SimTest.waitUntil(function() return p.onGround end, 60, "on the ground")
    game.director.wave = 10
    for _, heli in ipairs(game.helicopters) do heli:destroy() end
    game.helicopters = {}
    game.spawnDelay = 0
    SimTest.waitUntil(function() return game.helicopter and game.helicopter.kind == "boss" end, 30, "the boss")
    local boss = game.helicopter --[[@as Boss]]
    SimTest.waitUntil(function() return boss.phase == "fight" end, 200, "the boss to arrive")
    return boss
end

SimTest.add("boss: turret and pods first, then the core behind its hatch; the hull is armoured", function()
    local game = setup()
    local boss = bossFight(game)
    SimTest.expectEq(H.countClass(BossBar), 1, "boss health bar")
    SimTest.screenshot("52_boss")
    local turret, front, rear, core = boss.parts[1], boss.parts[2], boss.parts[3], boss.parts[4]
    SimTest.expectEq(core.name, "core", "the core last")
    for _, p in ipairs(boss.parts) do
        local _, top = p:getBounds()
        SimTest.expect(top >= boss.y + 66, p.name .. " hangs under the hull, where shots from below reach it")
    end
    SimTest.expect(core.shielded, "core shut away at first")
    boss:hitPart(core, {ammo = {damage = 50}})
    SimTest.expectEq(core.health, core.maxHealth, "the shut hatch takes no damage")
    SimTest.expect(boss:currentTarget() ~= core, "auto-aim goes for a turret or pod")

    -- each part warns before it fires
    SimTest.waitUntil(function() return turret.warn > 0 or front.warn > 0 or rear.warn > 0 end, 200, "a warning flash")
    SimTest.screenshot("52_boss_warning")
    SimTest.waitUntil(function() return H.countClass(BossRocket) > 0 end, 300, "rockets from a pod")
    SimTest.screenshot("52_boss_rockets")

    boss:hitPart(turret, {ammo = {damage = 999}})
    boss:hitPart(front, {ammo = {damage = 999}})
    SimTest.expect(core.shielded, "core still shut with a pod left")
    boss:hitPart(rear, {ammo = {damage = 999}})
    SimTest.expect(not core.shielded and boss.enraged, "the hatch blows open")
    SimTest.expect(boss:currentTarget() == core, "auto-aim goes for the core")
    SimTest.waitUntil(function() return H.countClass(Bomb) > 0 end, 120, "the core phase bombing")
    SimTest.waitUntil(function() return boss.y > 30 end, 120, "it comes lower")
    SimTest.screenshot("53_boss_core")

    local scoreBefore = game.score.total
    boss:hitPart(core, {ammo = {damage = 999}})
    SimTest.expectEq(boss.phase, "crash", "boss going down")
    SimTest.expect(game.score.total >= scoreBefore + 2000, "boss worth 2000+")
    SimTest.expectEq(game.director.wave, 11, "next wave after the boss")
    SimTest.waitFrames(10)
    SimTest.screenshot("53_boss_down")
    SimTest.waitUntil(function() return boss.exploded end, 150, "the boss to hit the ground")
    SimTest.expectEq(H.countClass(BossBar), 0, "boss bar gone")
end)

SimTest.add("boss: shots at the hull bounce off; weak points take real shots", function()
    local game = setup()
    local boss = bossFight(game)
    Bullet(boss.x + 175, boss.y + 60, 270, AMMO_TYPE.MACHINEGUN_BULLET)
    SimTest.waitFrames(6)
    for _, p in ipairs(boss.parts) do
        SimTest.expectEq(p.health, p.maxHealth, p.name .. " untouched by a hull hit")
    end
    SimTest.hold(H.B)
    SimTest.waitUntil(function()
        for _, p in ipairs(boss.parts) do
            if p.health < p.maxHealth then return true end
        end
        return false
    end, 240, "machine gun hitting a weak point")
    SimTest.release(H.B)
end)

SimTest.add("boss: you can shoot it down for real, core and all", function()
    local game = setup()
    local boss = bossFight(game)
    Debug.godMode, Debug.infiniteAmmo = true, true
    H.equip(game, "UZI")
    SimTest.hold(H.B)
    SimTest.waitUntil(function() return boss.enraged end, 900, "the turret and pods shot off")
    SimTest.waitUntil(function() return boss.phase == "crash" end, 900, "the core shot out")
    SimTest.release(H.B)
    Debug.godMode, Debug.infiniteAmmo = false, false
end)

-- ---------------------------------------------------------------- wrecks

SimTest.add("wrecks: a crashed gunship leaves smoking cover that stops bullets", function()
    local game = setup()
    resetPerks()
    local heli = quietSky(game)
    heli:moveTo(game.player.position.x + 40, 60)
    heli:takeDown()
    SimTest.waitUntil(function() return heli.exploded end, 60, "the crash")
    local wreck
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, Wreck) then wreck = s end
    end
    SimTest.expect(wreck ~= nil, "a wreck on the ground")
    SimTest.waitFrames(20)
    SimTest.expect(H.countClass(Smoke) > 0, "smoking")
    SimTest.screenshot("54_wreck")

    -- a shot through the wreck toward the player is stopped
    if wreck.tag == "wall" then
        local p = game.player
        local health = p:getHealth()
        Bullet(wreck.x + 40, wreck.y - 8, 180, {damage = 5, speed = 3, isPlayerShooting = false})
        SimTest.waitFrames(40)
        SimTest.expectEq(p:getHealth(), health, "cover works")
    end
    SimTest.waitUntil(function() return not wreck:isVisible() or H.countClass(Wreck) == 0 end, 15 * 30 + 30, "burning out")
end)

SimTest.add("wrecks: don't trap the player if they land on them", function()
    local game = setup()
    local p = game.player
    local wreck = Wreck(p.position.x, p.position.y)
    SimTest.expectEq(wreck.tag, "wreck", "just scenery when on top of the player")
    SimTest.holdFor(H.RIGHT, 20)
    SimTest.expect(p.position.x > PLAYER_START_X + 10, "player can walk away")
end)

-- ------------------------------------------------------------- scenery

SimTest.add("terrain: rocket and a-bomb blasts flatten plants and bridge rails, not the ground", function()
    local game = setup()
    local map = Map.current
    local BLANK = 0   -- empty: the background shows through
    -- a bridge rail tile (row 9, column 15 of the map) and the ground below
    local railX, railY = 290, 170
    local groundX, groundY = 200, 230
    SimTest.expectEq(map:tileAt(railX, railY), Levels.jungle.tileIds.RAIL, "bridge rail tile to start with")
    local ground = map:tileAt(groundX, groundY)

    -- an RPG rocket going off at the rail
    local rocket = Projectile(railX, railY, 0, AMMO_TYPE.RPG)
    rocket:explode()
    SimTest.expectEq(map:tileAt(railX, railY), BLANK, "rail blown away")
    SimTest.waitFrames(5)
    SimTest.screenshot("55_terrain")

    -- a big blast on the ground doesn't dig a hole
    local bomb = Projectile(groundX, groundY - 10, 0, AMMO_TYPE.ABOMB)
    bomb:explode()
    SimTest.expectEq(map:tileAt(groundX, groundY), ground, "the ground can't be destroyed")
    -- and the player still stands on it
    SimTest.waitFrames(30)
    SimTest.expect(game.player.onGround, "still on solid ground")

    -- grenades don't flatten scenery (only rockets and the a-bomb)
    local plantX, plantY = 30, 150   -- (the monstera on the mound at the start)
    local plant = map:tileAt(plantX, plantY)
    Projectile(plantX, plantY, 0, AMMO_TYPE.GRENADE):explode()
    SimTest.expectEq(map:tileAt(plantX, plantY), plant, "grenade leaves the plant")
end)
