---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Phase 3: every gun auto-aims (crank aiming and charging were removed),
-- reeling in the harpoon. Crank input comes from Crank.override (see helpers.lua).

local gfx <const> = playdate.graphics

local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    local heli = H.pinHelicopter(game)
    return game, heli
end

SimTest.add("aim: every gun auto-aims, the crank out or not", function()
    local game, heli = setup()
    H.crank(90)
    SimTest.waitFrames(2)
    local hx, hy = heli:aimPoint()
    SimTest.expect(math.abs(game.gun.angle - angleTo(game.gun.x, game.gun.y, hx, hy)) < 3, "the machine gun auto-aims")
    H.equip(game, "RAIL")
    SimTest.waitFrames(2)
    SimTest.expect(math.abs(game.gun.angle - angleTo(game.gun.x, game.gun.y, hx, hy)) < 3, "and the rail gun: the crank doesn't aim it")
end)

SimTest.add("aim: smart auto-aim leads a moving target and sticks with it", function()
    local game, heli = setup()
    Settings.set("autoAim", "smart")
    local p = game.player.position
    heli:moveTo(p.x + 60, 20)
    SimTest.waitFrames(2)
    -- moving right: it aims ahead of it
    for _ = 1, 4 do
        heli:moveTo(heli.x + 4, heli.y)
        SimTest.waitFrames(1)
    end
    local hx = heli:aimPoint()
    SimTest.expect(game.aimX > hx + 4, ("leads it: aims at %.0f, it's at %.0f"):format(game.aimX, hx))
    SimTest.expect(game.aimTarget == heli, "the helicopter's the target")
    Settings.set("autoAim", "nearest")
    SimTest.waitFrames(2)
    hx = heli:aimPoint()
    SimTest.expect(math.abs(game.aimX - hx) < 1, "nearest: straight at it")
    Settings.reset()
end)

SimTest.add("aim: the rail gun fires on B like any gun (no charging)", function()
    local game, heli = setup()
    H.equip(game, "RAIL")
    H.crank(0, 30)
    SimTest.tap(H.B)
    SimTest.waitFrames(3)
    SimTest.expect(heli.health < 100, "fired straight away")
end)

