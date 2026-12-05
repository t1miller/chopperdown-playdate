---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Phase 3: crank aiming, charging the rail gun and a-bomb, reeling in the
-- harpoon. Crank input comes from Crank.override (see helpers.lua).

local gfx <const> = playdate.graphics

local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    local heli = H.pinHelicopter(game)
    return game, heli
end

SimTest.add("crank: heavy weapons aim where the crank points, with an aim line", function()
    local game = setup()
    H.equip(game, "RPG")
    H.crank(0)            -- crank up
    SimTest.waitFrames(2)
    SimTest.expectEq(game.gun.angle, 270, "crank up aims up")
    SimTest.expect(game.gun.aimLine:isVisible(), "aim line shown")
    H.crank(90)           -- crank forward
    SimTest.waitFrames(2)
    SimTest.expectEq(game.gun.angle, 0, "crank forward aims right")
    H.crank(135)
    SimTest.waitFrames(2)
    SimTest.expectEq(game.gun.angle, 45, "crank down-forward aims down-right")
    H.crank(45)
    SimTest.waitFrames(2)
    SimTest.expectEq(game.gun.angle, 315, "crank up-forward aims up-right")
    SimTest.screenshot("60_crank_aim")
    -- the line is really on screen: count black pixels along it
    local screen = gfx.getDisplayImage()
    local mx, my = game.gun:muzzle()
    local black = 0
    for d = 10, 60 do
        local x, y = mx + d * 0.7071 - (game.cameraX or 0), my - d * 0.7071
        if screen:sample(x, y) == gfx.kColorBlack then black += 1 end
    end
    SimTest.expect(black > 15, "aim line visible on screen: " .. black .. " dark pixels")
    Crank.override = {docked = true}
    SimTest.waitFrames(2)
    SimTest.expect(not game.gun.aimLine:isVisible(), "docked: no aim line")
    SimTest.expect(game.gun.angle > 180, "docked: auto-aims up at the helicopter")
end)

SimTest.add("crank: bullet guns keep auto-aim even with the crank out", function()
    local game, heli = setup()
    H.crank(90)
    SimTest.waitFrames(2)
    SimTest.expect(not game.gun.aimLine:isVisible(), "no aim line for the machine gun")
    local hx, hy = heli:aimPoint()
    SimTest.expect(math.abs(game.gun.angle - angleTo(game.gun.x, game.gun.y, hx, hy)) < 3, "still auto-aims")
end)

SimTest.add("crank: hold B and crank to charge the rail gun; a full charge doubles the damage", function()
    local game, heli = setup()
    H.equip(game, "RAIL")
    H.crank(0, 0)                 -- aim straight up at the helicopter
    SimTest.waitFrames(2)

    -- uncharged shot: tap B
    SimTest.tap(H.B)
    SimTest.waitFrames(3)
    local plain = 100 - heli.health
    SimTest.expectEq(plain, 55, "an uncharged rail hit")
    SimTest.waitUntil(function() return game.gun:canFire() end, 90, "reload")

    -- charged shot
    heli.health = 100
    SimTest.hold(H.B)
    SimTest.waitFrames(2)
    SimTest.expect(game.gun.charging, "charging while B is held")
    H.crank(0, 40)                -- turn the crank 40 degrees a frame
    SimTest.waitFrames(20)
    SimTest.expect(game.gun.charge >= 1, "fully charged after two turns: " .. game.gun.charge)
    SimTest.expectEq(game.gun.angle, 270, "aim stays locked while charging")
    SimTest.waitFrames(2)
    SimTest.expectEq(game.hud.values.progress, 100, "HUD shows the charge")
    SimTest.screenshot("61_charging")
    -- the bar is really drawn full: a pixel near its right end is white
    local screen = gfx.getDisplayImage()
    SimTest.print(("charge debug: progress=%s charging=%s reload=%s"):format(
        tostring(game.hud.values.progress), tostring(game.gun.charging), tostring(game.gun:getReloadProgress())))
    SimTest.expectEq(screen:sample(270, DISPLAY_HEIGHT - 8), gfx.kColorWhite, "charge bar filled on screen")
    H.crank(0, 0)
    SimTest.release(H.B)
    SimTest.waitFrames(3)
    SimTest.expect(heli.health <= 100 - 110 or heli.phase == "crash", "double damage: health " .. heli.health)
end)

SimTest.add("crank: a charged a-bomb blasts wider", function()
    local game, heli = setup()
    H.equip(game, "ABOMB")
    H.crank(0, 0)
    SimTest.hold(H.B)
    SimTest.waitFrames(2)
    H.crank(0, 40)
    SimTest.waitFrames(20)
    H.crank(0, 0)
    SimTest.release(H.B)
    SimTest.waitUntil(function()
        for _, s in ipairs(gfx.sprite.getAllSprites()) do
            if H.isA(s, Blast) and (s --[[@as Blast]]).size >= 59 then return true end
        end
    end, 240, "a 1.5x a-bomb blast")
end)

SimTest.add("crank: docked, the rail gun fires on B like any gun", function()
    local game, heli = setup()
    H.equip(game, "RAIL")
    SimTest.tap(H.B)
    SimTest.waitFrames(3)
    SimTest.expect(not game.gun.charging, "no charging when docked")
    SimTest.expect(heli.health < 100, "fired straight away")
end)

SimTest.add("crank: cranking reels a harpooned helicopter down faster", function()
    local function fallFrames(reel)
        local game, heli = setup()
        Settings.set("tug", "off")   -- the reel without the tug-of-war (see crank_simtest)
        heli:moveTo(heli.x, -10)
        H.equip(game, "SPEAR")
        H.crank(0, 0)             -- aim up
        SimTest.tap(H.B)
        SimTest.waitUntil(function() return heli.phase == "crash" end, 60, "the harpoon to hook it")
        if reel then H.crank(0, 60) end
        local frames = 0
        while not heli.exploded do
            frames += 1
            coroutine.yield()
            if frames > 120 then error("never landed") end
        end
        return frames
    end
    local normal, reeled = fallFrames(false), fallFrames(true)
    SimTest.expect(reeled < normal * 0.6, ("reeling: %d frames vs %d"):format(reeled, normal))
end)
