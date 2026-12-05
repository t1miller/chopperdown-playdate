---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Every weapon fires, uses ammo and actually hits a helicopter parked above
-- the player (which also checks the gun's aiming math).

local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    PERKS.INVINCIBLE:activate()   -- keep the player alive; not under test here
    local heli = H.pinHelicopter(game)
    return game, heli
end

local function isDamaged(heli, startHealth)
    return heli.health < startHealth or heli.phase == "crash" or heli.exploded
end

SimTest.add("weapons: machine gun hits the helicopter and never runs out", function()
    local game, heli = setup()
    local start = heli.health
    SimTest.hold(H.B)
    SimTest.waitUntil(function() return isDamaged(heli, start) end, 90, "a hit on the helicopter")
    SimTest.screenshot("03_machine_gun")
    SimTest.release(H.B)
    SimTest.expect(game.gun.gun.infinite, "machine gun is infinite")
    SimTest.expectEq(game.inventory:getCurrentGun().name, "MACHINE_GUN", "still holding the machine gun")
end)

SimTest.add("weapons: the gun aims at the helicopter", function()
    local game, heli = setup()
    SimTest.waitFrames(3)
    local gun = game.gun
    local expected = angleTo(gun.x, gun.y, heli.x + HELICOPTER_WIDTH / 2, heli.y)
    SimTest.expect(math.abs(gun.angle - expected) < 3, ("angle %.1f close to %.1f"):format(gun.angle, expected))
    SimTest.expect(gun.angle > 180 and gun.angle < 360, "aiming upward, got " .. gun.angle)
end)

-- one test per pickup weapon
local WEAPONS = {"UZI", "SHOTGUN", "GRENADE", "RPG", "RAIL", "ABOMB", "SPEAR"}
for _, name in ipairs(WEAPONS) do
    SimTest.add("weapons: " .. name .. " fires, uses ammo and hits", function()
        local game, heli = setup()
        local gun = H.equip(game, name)
        local ammo = gun.ammo
        local start = heli.health
        SimTest.hold(H.B)
        SimTest.waitUntil(function() return isDamaged(heli, start) end, 240, name .. " to hit the helicopter")
        SimTest.release(H.B)
        local _, entry = game.inventory:findGun(name)
        SimTest.expect(entry == nil or entry.ammo < ammo, name .. " used ammo")
        SimTest.screenshot("04_" .. name:lower())
    end)
end

SimTest.add("weapons: harpoon drags the helicopter down in one hit", function()
    local game, heli = setup()
    H.equip(game, "SPEAR")
    SimTest.hold(H.B)
    SimTest.waitUntil(function() return heli.phase == "crash" end, 120, "the harpoon to hook it")
    SimTest.release(H.B)
    SimTest.expect(H.countTagged("helicopter") >= 1, "helicopter still there while falling")
    SimTest.screenshot("05_harpooned")
    SimTest.waitUntil(function() return game.helisDestroyed == 1 end, 120, "the crash to count as a kill")
end)

SimTest.add("weapons: running out of ammo drops back to the machine gun", function()
    local game = setup()
    local gun = H.equip(game, "SHOTGUN")
    gun.ammo = 1
    SimTest.tap(H.B)
    SimTest.waitUntil(function() return game.gun.gun.name == "MACHINE_GUN" end, 30, "switch back to the machine gun")
    SimTest.expect(game.inventory:findGun("SHOTGUN") == nil, "empty shotgun removed from the inventory")
    SimTest.expect(H.countTagged("bullet") > 0, "the last shot was still fired")
end)

SimTest.add("weapons: up cycles through the guns you're carrying", function()
    local game = setup()
    game.inventory:addGun("UZI")
    game.inventory:addGun("RPG")
    local seen = {game.gun.gun.name}
    for _ = 1, 3 do
        SimTest.tap(H.UP)
        SimTest.waitFrames(1)
        seen[#seen + 1] = game.gun.gun.name
    end
    SimTest.expectEq(table.concat(seen, ","), "MACHINE_GUN,UZI,RPG,MACHINE_GUN", "gun order")
end)

SimTest.add("weapons: reload bar fills between shots", function()
    local game = setup()
    H.equip(game, "RPG")   -- 1.5 s reload
    SimTest.tap(H.B)
    SimTest.waitFrames(10)
    local progress = game.gun:getReloadProgress()
    SimTest.expect(progress > 0 and progress < 100, "reloading, got " .. progress)
    SimTest.expect(not game.gun:canFire(), "can't fire mid-reload")
    SimTest.waitUntil(function() return game.gun:canFire() end, 60, "reload to finish")
    SimTest.expectEq(game.gun:getReloadProgress(), 0, "bar empty when ready")
end)
