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

SimTest.add("harpoon: the new gun, a rope that droops and goes taut, and a lock-on aimer", function()
    local game = setup()
    local heli = H.pinHelicopter(game)
    heli.health = 1000
    Settings.set("tug", "off")   -- (it just drags them down)
    H.equip(game, "SPEAR")
    local gun = game.gun
    SimTest.expectEq(select(2, gun.imagetable[1]:getSize()), 17, "the new harpoon gun")
    SimTest.expectEq(gun.muzzleDistance, 59 / 2 - 8, "the muzzle's in from the head")
    -- aim off to the side: the aimer runs out with no lock
    H.crank(90, 0)
    SimTest.waitFrames(3)
    SimTest.expect(gun.harpoonAim:isVisible(), "aimer shown")
    SimTest.expect(gun.harpoonAim.target == nil, "nothing in the way")
    -- aim at the helicopter: it locks on
    H.crank(0, 0)
    SimTest.waitFrames(3)
    SimTest.expect(gun.harpoonAim.target == heli, "locked on to the helicopter")
    SimTest.screenshot("155_harpoon_lock")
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
    SimTest.expect(not gun.harpoonAim:isVisible(), "the aimer's away while the line's out")
    SimTest.screenshot("156_harpoon_flying")
    SimTest.waitUntil(function() return spear.hookedHelicopter ~= nil end, 60, "hooked")
    SimTest.waitFrames(4)
    SimTest.screenshot("157_harpoon_hooked")
    -- docked: auto-aim, no aimer
    Crank.override = {docked = true}
    SimTest.waitFrames(2)
    SimTest.expect(not gun.harpoonAim:isVisible(), "docked: no aimer")
    -- the classic look is still there
    Settings.set("harpoonLook", "classic")
    Settings.set("harpoonAim", "dashes")
    H.equip(game, "MACHINE_GUN")
    H.equip(game, "SPEAR")
    SimTest.expectEq(select(2, game.gun.imagetable[1]:getSize()), 12, "classic sheet")
    SimTest.expectEq(game.gun.muzzleDistance, 59 / 2, "muzzle at the edge")
    SimTest.expect(game.gun.harpoonAim == nil, "the dashed aim line instead")
    Settings.reset()
end)
