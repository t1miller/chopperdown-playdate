---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Things made easier to see (Settings, VISIBILITY): filled helicopters,
-- an outlined player, rimmed bullets. Ducking in the air (MOVES), popups
-- that don't cover each other, and the harpoon's new look (HARPOON).

local gfx <const> = playdate.graphics

local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    return game
end

-- the screen pixel at a world point
local function pixelAt(game, x, y)
    return gfx.getDisplayImage():sample(x - (game.cameraX or 0), y)
end

SimTest.add("visibility: helicopters have a solid body and a white edge (or see-through, if set)", function()
    local game = setup()
    game.sky:set("clear")
    local heli = H.pinHelicopter(game, true)
    heli:moveTo(heli.x, 30)
    SimTest.waitFrames(3)
    SimTest.screenshot("150_heli_filled")
    -- inside the body (the engine housing in frame 1): white now
    local img = HeliArt.imagetable(1)[1]
    SimTest.expectEq(img:sample(80, 37), gfx.kColorWhite, "filled body")
    SimTest.expectEq(Assets.imagetable("images/helicopter")[1]:sample(80, 37), gfx.kColorClear, "(the art itself is see-through)")
    Settings.set("heliFill", "shaded")
    local shaded = HeliArt.imagetable(1)[1]
    local dark = 0
    for x = 70, 90 do
        if shaded:sample(x, 37) == gfx.kColorBlack then dark += 1 end
    end
    SimTest.expect(dark > 0 and dark < 15, "shaded: dithered grey, " .. dark .. " of 21 dark")
    Settings.set("heliFill", "see-through")
    Settings.set("heliEdge", "off")
    SimTest.expect(HeliArt.imagetable(1) == Assets.imagetable("images/helicopter"), "see-through, no edge: the plain art")
    SimTest.expect(HeliArt.imagetable(0.6)[1]:getSize() < 136, "scouts scaled down")
    Settings.reset()
end)

SimTest.add("visibility: the player has a black and white outline; the hitbox stays the same", function()
    local game = setup()
    local p = game.player
    SimTest.waitFrames(2)
    local rect = p:getCollideRect()
    local feetY = p.y
    SimTest.expectEq(Settings.get("playerOutline"), "black+white", "outlined by default")
    SimTest.expectEq(p.width, 17 + 4, "a 2 px margin each side for the outline")
    Settings.set("playerOutline", "off")
    SimTest.waitFrames(2)
    SimTest.expectEq(p.width, 17, "no outline: the plain frame")
    local plain = p:getCollideRect()
    SimTest.expectEq(plain.height, rect.height, "same hitbox height")
    SimTest.expectEq(plain.width, rect.width, "same hitbox width")
    SimTest.expectEq(p.y, feetY, "feet in the same place")
    -- in world terms the hitbox didn't move
    Settings.set("playerOutline", "black+white")
    SimTest.waitFrames(2)
    local a = p:getBoundsRect()
    local r = p:getCollideRect()
    Settings.set("playerOutline", "off")
    SimTest.waitFrames(2)
    local b = p:getBoundsRect()
    local r2 = p:getCollideRect()
    SimTest.expectEq(a.x + r.x, b.x + r2.x, "hitbox left edge in the world")
    SimTest.expectEq(a.y + r.y, b.y + r2.y, "hitbox top in the world")
    -- crouching still works with the margin
    Settings.set("playerOutline", "black+white")
    SimTest.hold(H.DOWN)
    SimTest.waitFrames(3)
    SimTest.expect(p:getCollideRect().height < r.height, "crouching shrinks it")
    SimTest.release(H.DOWN)
    SimTest.waitFrames(2)
    SimTest.screenshot("151_player_outline")
    Settings.reset()
end)

SimTest.add("visibility: bullets have a white rim; enemy shots are round", function()
    local game = setup()
    H.pinHelicopter(game)
    Settings.set("weaponLook", "classic")   -- (the new look's are tracers: weaponlook_simtest)
    local mine = Bullet(200, 100, 0, AMMO_TYPE.MACHINEGUN_BULLET)
    local theirs = Bullet(200, 120, 0, AMMO_TYPE.MINIGUN_BULLET)
    SimTest.expectEq(mine.width, 5, "outlined: 3 px core, 1 px rim")
    SimTest.expectEq(mine:getCollideRect().width, 3, "the core is what hits")
    SimTest.expect(theirs.round and not mine.round, "enemy shots round, the player's square")
    mine:remove()
    theirs:remove()
    Settings.set("bullets", "big")
    local big = Bullet(200, 100, 0, AMMO_TYPE.MACHINEGUN_BULLET)
    SimTest.expectEq(big.width, 6, "big: 4 px core and the rim")
    big:remove()
    Settings.set("bullets", "classic")
    local classic = Bullet(200, 100, 0, AMMO_TYPE.MACHINEGUN_BULLET)
    SimTest.expectEq(classic.width, 3, "classic: the old 3 px square")
    classic:remove()
    Settings.reset()
    local heli = H.pinHelicopter(game, true)
    heli.gun:startShooting(5)
    SimTest.waitFrames(20)
    SimTest.screenshot("152_bullets")
end)

SimTest.add("moves: hold down in the air to duck; fast fall drops quicker", function()
    local game = setup()
    local p = game.player
    local standH = p:getCollideRect().height
    SimTest.tap(H.A)
    SimTest.waitFrames(4)
    SimTest.expect(not p.onGround, "in the air")
    SimTest.hold(H.DOWN)
    SimTest.waitFrames(2)
    SimTest.expect(p.crouching, "ducking in mid-air")
    SimTest.expect(p:getCollideRect().height < standH, "a smaller target")
    SimTest.screenshot("153_air_duck")
    SimTest.release(H.DOWN)
    SimTest.waitFrames(2)
    SimTest.expect(not p.crouching or p.onGround, "untucks when let go")
    SimTest.waitUntil(function() return p.onGround end, 60, "lands")

    -- steering still works while ducked in the air
    SimTest.tap(H.A)
    SimTest.waitFrames(3)
    SimTest.hold(H.DOWN)
    local x0 = p.position.x
    SimTest.holdFor(H.RIGHT, 6)
    SimTest.expect(p.position.x > x0 + 3, "steers while ducked")
    SimTest.releaseAll()
    SimTest.waitUntil(function() return p.onGround end, 60, "lands")

    -- the setting off: no ducking in the air
    Settings.set("airDuck", "off")
    SimTest.tap(H.A)
    SimTest.waitFrames(4)
    SimTest.hold(H.DOWN)
    SimTest.waitFrames(2)
    SimTest.expect(not p.crouching, "off: no ducking in the air")
    SimTest.releaseAll()
    SimTest.waitUntil(function() return p.onGround end, 60, "lands")

    -- fast fall: from the top of a jump, ducking lands sooner
    local function fallFrames(mode)
        Settings.set("airDuck", mode)
        SimTest.waitUntil(function() return p.onGround end, 60, "on the ground")
        SimTest.waitFrames(3)
        SimTest.tap(H.A)
        SimTest.waitUntil(function() return p.vy >= 0 end, 60, "the top of the jump")
        SimTest.hold(H.DOWN)
        local n = 0
        while not p.onGround and n < 90 do
            SimTest.waitFrames(1)
            n += 1
        end
        SimTest.releaseAll()
        return n
    end
    local normal, fast = fallFrames("on"), fallFrames("fast fall")
    SimTest.expect(fast < normal, ("fast fall lands sooner: %d < %d frames"):format(fast, normal))
    Settings.reset()
end)

SimTest.add("popups: the general's shouts never cover each other; they go side by side", function()
    local game = setup()
    local x, y = game.player.position.x + 60, 120
    local a = Popup(x, y, {"CHAAARGE!"})
    local b = Popup(x, y, {"FOR GLORY!"})
    local c = Popup(x + 10, y + 4, {"NO MERCY!"})
    local function overlap(p, q)
        return math.abs(p.x - q.x) < (p.width + q.width) / 2 and math.abs(p.y - q.y) < (p.height + q.height) / 2
    end
    SimTest.expect(not overlap(a, b), "second beside the first")
    SimTest.expect(not overlap(a, c) and not overlap(b, c), "third beside them both")
    SimTest.expectEq(b.y, a.y, "side by side, not stacked")
    SimTest.waitFrames(2)
    SimTest.screenshot("154_popups")
    SimTest.waitFrames(20)
    SimTest.expect(not overlap(a, b) and not overlap(b, c), "still apart as they float up")
    -- a jeep's shouts
    Debug.spawn("jeep")
    local jeep = game.jeeps[#game.jeeps]
    for _ = 1, 3 do
        jeep.shoutLeft = 1
        SimTest.waitFrames(1)
    end
    local popups = {}
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if (s --[[@as any]]).isPopup then popups[#popups + 1] = s end
    end
    for i = 1, #popups do
        for j = i + 1, #popups do
            SimTest.expect(not overlap(popups[i], popups[j]), "popups " .. i .. " and " .. j .. " apart")
        end
    end
end)

SimTest.add("harpoon: the new gun, and a rope that droops and goes taut", function()
    local game = setup()
    local heli = H.pinHelicopter(game)
    heli.health = 1000
    H.equip(game, "SPEAR")
    local gun = game.gun
    SimTest.expectEq(select(2, gun.imagetable[1]:getSize()), 17, "the new harpoon gun")
    SimTest.expectEq(gun.muzzleDistance, 59 / 2 - 8, "the muzzle's in from the head")
    SimTest.waitFrames(3)
    heli:moveTo(heli.x, -40)   -- (higher: a longer flight to see the line pay out)
    SimTest.tap(H.B)
    SimTest.waitFrames(12)
    local spear = nil ---@type Spear?
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, Spear) then spear = s --[[@as Spear]] end
    end
    SimTest.expect(spear ~= nil, "harpoon flying")
    SimTest.expectEq(spear:getImage():getSize(), 20, "the new harpoon")
    SimTest.expect(spear.rope.points ~= nil, "the new rope")
    SimTest.screenshot("156_harpoon_flying")
    SimTest.waitUntil(function() return spear.hookedHelicopter ~= nil end, 60, "hooked")
    SimTest.waitFrames(4)
    SimTest.screenshot("157_harpoon_hooked")
    -- the classic look is still there
    Settings.set("harpoonLook", "classic")
    H.equip(game, "MACHINE_GUN")
    H.equip(game, "SPEAR")
    SimTest.expectEq(select(2, game.gun.imagetable[1]:getSize()), 12, "classic sheet")
    SimTest.expectEq(game.gun.muzzleDistance, 59 / 2, "muzzle at the edge")
    Settings.reset()
end)

local function playerShows(game, what)
    local p = game.player
    local inList = false
    for _, s in ipairs(playdate.graphics.sprite.getAllSprites()) do if s == p then inList = true end end
    local img = p:getImage()
    local w = img and img:getSize() or 0
    SimTest.expect(inList, what .. ": the player is in the scene")
    SimTest.expect(p:isVisible(), what .. ": visible")
    SimTest.expect(w > 0, what .. ": has a picture")
    local cx = -playdate.graphics.getDrawOffset()
    SimTest.expect(p.x > cx and p.x < cx + DISPLAY_WIDTH, what .. ": on screen (" .. p.x .. " vs camera " .. cx .. ")")
end

SimTest.add("visible: the player shows again after dying and starting over, and after the map changes", function()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "on the ground")
    playerShows(game, "first game")
    -- some fighting first: blasts, popups
    Effects.blast(game.player.position.x + 40, game.player.position.y - 40, 20)
    Popup(game.player.position.x, game.player.position.y - 50, {"+100"})
    SimTest.waitFrames(10)
    while not game.player:isDead() do game.player:hit({ammo = {damage = 50}}) end
    SimTest.waitUntil(function() return not game.playing end, 120, "game over")
    SimTest.waitFrames(30)
    game.gameOverScreen.inputHandler.AButtonDown()
    SimTest.waitFrames(20)
    playerShows(game, "after dying")
    SimTest.screenshot("visible_after_death")
    Effects.blast(game.player.position.x + 40, game.player.position.y - 40, 20)
    SimTest.waitFrames(5)
    game:loadLevel("swamp")
    game.sky:set("fog")
    SimTest.waitFrames(20)
    playerShows(game, "after the map changed")
    SimTest.screenshot("visible_after_map")
    game:loadLevel("embers")
    SimTest.waitFrames(20)
    playerShows(game, "embers")
end)

-- black pixels in an image (sampled every other pixel)
local function inked(img)
    local w, h = img:getSize()
    local n = 0
    for y = 0, h - 1, 2 do
        for x = 0, w - 1, 2 do
            if img:sample(x, y) == playdate.graphics.kColorBlack then n += 1 end
        end
    end
    return n
end

SimTest.add("visible: the player's and gun's pictures survive full garbage collections", function()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "on the ground")
    for _, style in ipairs({"off", "black", "black+white"}) do
        Settings.set("playerOutline", style)
        SimTest.waitFrames(2)
        local before = inked(game.player:getImage())
        for _ = 1, 4 do collectgarbage("collect") end
        game.player.shownFrame = nil   -- (set the picture again from the tables)
        SimTest.waitFrames(2)
        local after = inked(game.player:getImage())
        SimTest.expect(before > 0 and after >= before * 0.9, ("%s: player inked %d then %d"):format(style, before, after))
    end
    game.player.health = game.player.maxHealth * 0.3   -- a damaged stage
    game.player.shownFrame = nil
    SimTest.waitFrames(2)
    for _ = 1, 4 do collectgarbage("collect") end
    game.player.shownFrame = nil
    SimTest.waitFrames(2)
    SimTest.expect(inked(game.player:getImage()) > 0, "damaged: still inked")
    local gunImg = game.gun:getImage()
    SimTest.expect(gunImg and inked(gunImg) > 0, "the gun is inked")
    SimTest.screenshot("visible_after_gc")
end)

local USER_SETTINGS = {
    ["carGatling"] = "on",
    ["airDuck"] = "on",
    ["bandSpeed"] = 3,
    ["tugStrength"] = "normal",
    ["songWaves"] = 1,
    ["gatlingOverheat"] = 30,
    ["tug"] = "on",
    ["jeepSpeed"] = 5,
    ["vehicleGun"] = 1.5,
    ["heliHover"] = 3,
    ["enemyShots"] = "round",
    ["digDepth"] = 8,
    ["toucanLook"] = "new",
    ["playerOutline"] = "black+white",
    ["hotwire"] = "any",
    ["harpoonAim"] = "lock-on",
    ["steerRate"] = 4,
    ["heliEdge"] = "on",
    ["weaponLook"] = "new",
    ["heliFill"] = "white",
    ["carGatlingRate"] = 2,
    ["gatlingDegreesPerShot"] = 45,
    ["vehicleArmor"] = 0.25,
    ["crateSteerStrength"] = 0.10000000149012,
    ["harpoonLook"] = "new",
    ["digDamage"] = 0.5,
    ["rocketSteer"] = "rpg",
    ["heliLeave"] = "swing over",
    ["unlitDamage"] = 0.25,
    ["crateSteer"] = "on",
    ["gatling"] = "crank",
    ["siren"] = "on",
    ["flashlightCone"] = 20,
    ["flashlight"] = "damage",
    ["bandGap"] = 2,
    ["sirenSeconds"] = 3,
    ["bullets"] = "outlined",
    ["dig"] = "on",
    ["bandSong"] = "hidden past",
    ["hotwireSeconds"] = 10,
    ["bandPerMap"] = "on",
    ["jeepRide"] = "on",
}

-- the screen where the player is, against the same place with the player moved away
local function playerOnScreen(game)
    local gfx = playdate.graphics
    local p = game.player
    local ox, oy = gfx.getDrawOffset()
    local x, y, w, h = p:getBounds()
    local screen = gfx.getDisplayImage()
    local n = 0
    for sy = y + oy, y + oy + h - 1 do
        for sx = x + ox, x + ox + w - 1 do
            if sx >= 0 and sx < 400 and sy >= 0 and sy < 240 and screen:sample(sx, sy) == gfx.kColorBlack then n += 1 end
        end
    end
    return n, x + ox, y + oy
end

SimTest.add("visible: with the user's own settings, the player shows on screen after dying and on a new map", function()
    local game = H.freshGame()
    for k, v in pairs(USER_SETTINGS) do
        if Settings.def and Settings.def(k) or pcall(Settings.get, k) then pcall(Settings.set, k, v) end
    end
    SimTest.waitUntil(function() return game.player.onGround end, 60, "on the ground")
    SimTest.waitFrames(5)
    local n0, sx, sy = playerOnScreen(game)
    SimTest.screenshot("user_01_start")
    while not game.player:isDead() do game.player:hit({ammo = {damage = 50}}) end
    SimTest.waitUntil(function() return not game.playing end, 120, "game over")
    SimTest.waitFrames(30)
    game.gameOverScreen.inputHandler.AButtonDown()
    SimTest.waitFrames(30)
    local n1, sx1, sy1 = playerOnScreen(game)
    SimTest.screenshot("user_02_after_death")
    SimTest.expect(n1 > 20, ("after dying: %d black pixels where the player is (%d at the start) at %.0f,%.0f"):format(n1, n0, sx1, sy1))
    game.director.wave = 3
    game:loadLevel("jungle")
    SimTest.waitFrames(30)
    local n2 = playerOnScreen(game)
    SimTest.screenshot("user_03_new_map")
    SimTest.expect(n2 > 20, ("new map: %d black pixels where the player is"):format(n2))
end)


SimTest.add("ground: a new wave (rain, banner, health crate dropped on you) never drops the player through the floor", function()
    local game = H.freshGame()
    for k, v in pairs(USER_SETTINGS) do pcall(Settings.set, k, v) end
    resetPerks()
    PERKS.INVINCIBLE:activate()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "on the ground")
    local rescues = Game.fallRescues
    local lowest = 0
    for i = 1, 12 do
        game.director.wave = i % 2 == 0 and 2 or 3
        local realRand = math.random
        math.random = function(a, b) if a == -80 and b == 80 then return (i - 6) * 12 end return realRand(a, b) end
        game:startWave()
        math.random = realRand
        for _ = 1, 60 do
            SimTest.waitFrames(1)
            lowest = math.max(lowest, game.player.position.y)
        end
        SimTest.holdFor(i % 2 == 0 and H.RIGHT or H.LEFT, 15)
    end
    SimTest.expectEq(Game.fallRescues, rescues, ("no falls (lowest %.0f)"):format(lowest))
    SimTest.expect(lowest < DISPLAY_HEIGHT, ("stayed on the level: lowest %.0f"):format(lowest))
end)

SimTest.add("ground: a player who drops below the level is put back on the ground", function()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "on the ground")
    local p = game.player
    local x = p.position.x
    local rescues = Game.fallRescues
    p.position.y = 2000
    p:moveTo(p.position.x, p.position.y)
    SimTest.waitFrames(2)
    SimTest.expectEq(Game.fallRescues, rescues + 1, "rescued once")
    SimTest.expect(p.position.y < DISPLAY_HEIGHT and math.abs(p.position.x - x) < 4, ("back at %.0f,%.0f"):format(p.position.x, p.position.y))
    SimTest.waitUntil(function() return p.onGround end, 30, "standing on the ground again")
    SimTest.screenshot("ground_rescued")
end)
