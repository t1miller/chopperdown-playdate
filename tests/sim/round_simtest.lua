---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Whole rounds: game over, high score, restarting cleanly, and a long
-- scripted play session to catch crashes and leaks.

SimTest.add("round: dying shows game over with the score, and A starts a new game", function()
    local game = H.freshGame()
    resetPerks()
    game.helisDestroyed = 2
    game.score.total = 1234
    game.player.health = 0
    SimTest.waitFrames(2)
    SimTest.expect(not game.playing, "round stopped")
    SimTest.expect(game.gameOverScreen:isShowing(), "game over dialog showing")
    SimTest.expect(game.gameOverScreen.summary:find("Score 1,234", 1, true) ~= nil,
        "score in the dialog: " .. game.gameOverScreen.summary)
    SimTest.expect(Save.get("bestScore") >= 1234, "best score saved")
    SimTest.screenshot("11_game_over")

    -- B and movement do nothing while the dialog is up
    SimTest.holdFor(H.B, 10)
    local playerBullets = 0
    for _, b in ipairs(H.spritesTagged("bullet")) do
        if b:isPlayerShooting() then playerBullets += 1 end
    end
    SimTest.expectEq(playerBullets, 0, "can't shoot during game over")

    game.gameOverScreen.inputHandler.AButtonDown()
    SimTest.waitFrames(2)
    SimTest.expect(game.playing, "playing again")
    SimTest.expect(not game.gameOverScreen:isShowing(), "dialog gone")
    SimTest.expectEq(game.helisDestroyed, 0, "score reset")
    SimTest.expectEq(game.player:getHealth(), 100, "health reset")
    SimTest.expectEq(game.player.position.x, PLAYER_START_X, "player back at the start")
    SimTest.expectEq(#game.inventory.guns, 1, "back to just the machine gun")
    SimTest.expectEq(H.countTagged("crate"), 0, "old crates cleared")
end)

SimTest.add("round: a new best score says so", function()
    local game = H.freshGame()
    resetPerks()
    game.score.total = Save.get("bestScore") + 100
    game.player.health = 0
    SimTest.waitFrames(2)
    SimTest.expect(game.gameOverScreen.summary:find("New best!", 1, true) ~= nil, "new best message")
    game.gameOverScreen.inputHandler.AButtonDown()
    SimTest.waitFrames(2)
end)

SimTest.add("round: restarting many times doesn't leak sprites or timers", function()
    local game = H.freshGame()
    SimTest.waitFrames(30)
    local sprites0 = #playdate.graphics.sprite.getAllSprites()
    local timers0 = H.countTimers()
    for _ = 1, 5 do
        game.player.health = 0
        SimTest.waitFrames(3)
        game.gameOverScreen.inputHandler.AButtonDown()
        SimTest.waitFrames(30)
    end
    local sprites1 = #playdate.graphics.sprite.getAllSprites()
    local timers1 = H.countTimers()
    SimTest.expect(sprites1 <= sprites0 + 5, ("sprites: %d after 5 restarts vs %d"):format(sprites1, sprites0))
    SimTest.expect(timers1 <= timers0 + 3, ("timers: %d after 5 restarts vs %d"):format(timers1, timers0))
end)

SimTest.add("round: sound can be turned off and on", function()
    Sfx.setEnabled(false)
    Sfx.gun("light"); Sfx.explosion(); Sfx.pickup()
    Sfx.setEnabled(true)
    for _, kind in ipairs({"light", "shotgun", "launcher", "rail", "spear"}) do Sfx.gun(kind) end
    Sfx.enemyGun(); Sfx.heliHit(); Sfx.playerHurt(); Sfx.crash(); Sfx.explosion(); Sfx.pickup(); Sfx.gameOver()
end)

-- About 2 minutes of game time: run around, jump, switch guns and hold
-- fire with every weapon. Fails on any Lua error (via main.lua), and checks
-- sprite count and memory stay bounded.
SimTest.add("round: 3600-frame play session with every weapon", function()
    local game = H.freshGame()
    resetPerks()
    local maxSprites, startMem = 0, nil
    for frame = 1, 3600 do
        if frame % 400 == 1 then
            PERKS.INVINCIBLE:activate()
            for name in pairs(GUN_TYPE) do game.inventory:addGun(name) end
        end
        local phase = (frame // 45) % 4
        SimTest.held[H.RIGHT] = phase == 0
        SimTest.held[H.LEFT] = phase == 2
        SimTest.held[H.B] = frame % 150 < 120
        if frame % 37 == 0 then SimTest.just[H.A] = true end
        SimTest.held[H.A] = frame % 37 < 8
        if frame % 120 == 0 then SimTest.just[H.UP] = true end

        coroutine.yield()

        local sprites = #playdate.graphics.sprite.getAllSprites()
        if sprites > maxSprites then maxSprites = sprites end
        if frame == 300 then
            collectgarbage("collect")
            startMem = collectgarbage("count")
        end
        if frame == 1800 then SimTest.screenshot("12_play_session") end
    end
    SimTest.releaseAll()
    collectgarbage("collect")
    local endMem = collectgarbage("count")
    SimTest.print(("play session: %d helicopters down, max %d sprites, memory %.0f KB -> %.0f KB")
        :format(game.helisDestroyed, maxSprites, startMem, endMem))
    SimTest.expect(game.playing, "still playing (invincible)")
    SimTest.expect(game.helisDestroyed > 0, "brought down at least one helicopter")
    SimTest.expect(maxSprites < 400, "sprite count stayed bounded, max " .. maxSprites)
    SimTest.expect(endMem < startMem + 512, ("memory didn't grow much: %.0f -> %.0f KB"):format(startMem, endMem))
end)
