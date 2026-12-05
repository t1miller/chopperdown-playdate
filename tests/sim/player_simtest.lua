---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Player movement, physics and collisions with the tilemap.

local function settle(game)
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    SimTest.waitFrames(5)
end

SimTest.add("player: starts standing on the ground at the start position", function()
    local game = H.freshGame()
    settle(game)
    local p = game.player
    SimTest.expect(p.onGround, "player on the ground")
    SimTest.expectEq(p.position.x, PLAYER_START_X, "start x")
    local y = p.position.y
    SimTest.waitFrames(30)
    SimTest.expectEq(p.position.y, y, "y stays put while standing (ground holds the player)")
    SimTest.expectEq(p:getHealth(), 100, "full health")
    SimTest.screenshot("01_start")
end)

SimTest.add("player: runs right and left, then friction stops them", function()
    local game = H.freshGame()
    settle(game)
    local p = game.player
    local x0 = p.position.x
    SimTest.holdFor(H.RIGHT, 30)
    SimTest.expect(p.position.x > x0 + 40, "moved right (from " .. x0 .. " to " .. p.position.x .. ")")
    SimTest.expect(not p.facingLeft, "facing right")
    SimTest.waitFrames(30)
    SimTest.expectEq(p.vx, 0, "stopped after letting go")

    local x1 = p.position.x
    SimTest.holdFor(H.LEFT, 20)
    SimTest.expect(p.position.x < x1 - 20, "moved left")
    SimTest.expect(p.facingLeft, "facing left")
end)

SimTest.add("player: can't leave the left edge of the map", function()
    local game = H.freshGame()
    settle(game)
    SimTest.holdFor(H.LEFT, 90)
    SimTest.expect(game.player.position.x >= PLAYER_MIN_X, "x >= PLAYER_MIN_X, got " .. game.player.position.x)
end)

SimTest.add("player: jumps and lands back on the ground", function()
    local game = H.freshGame()
    settle(game)
    local p = game.player
    local y0 = p.position.y
    SimTest.tap(H.A)
    SimTest.waitFrames(4)
    SimTest.expect(not p.onGround, "in the air after jumping")
    SimTest.expect(p.position.y < y0 - 10, "rose above the ground (y " .. p.position.y .. " vs " .. y0 .. ")")
    SimTest.waitUntil(function() return p.onGround end, 90, "landing")
    SimTest.expect(math.abs(p.position.y - y0) < 2, "landed at the same height")
end)

SimTest.add("player: holding A jumps higher than tapping it", function()
    local game = H.freshGame()
    settle(game)
    local p = game.player
    -- the highest point reached, tracked every frame from the press
    local function peak(holdFrames)
        settle(game)
        local y0, top = p.position.y, p.position.y
        SimTest.hold(H.A)
        SimTest.just[H.A] = true
        local frame = 0
        repeat
            frame += 1
            coroutine.yield()
            if frame == holdFrames then SimTest.release(H.A) end
            top = math.min(top, p.position.y)
        until p.onGround and frame > holdFrames
        SimTest.release(H.A)
        return y0 - top
    end
    local short, tall = peak(1), peak(12)
    SimTest.expect(tall > short + 5, ("held jump higher: tap %.1f px, hold %.1f px"):format(short, tall))
end)

SimTest.add("player: crouching shrinks the hitbox", function()
    local game = H.freshGame()
    settle(game)
    local p = game.player
    local standH = p:getCollideRect().height
    SimTest.hold(H.DOWN)
    SimTest.waitFrames(3)
    SimTest.expect(p.crouching, "crouching while holding down")
    local crouchH = p:getCollideRect().height
    SimTest.expect(crouchH < standH, "shorter hitbox: " .. crouchH .. " < " .. standH)
    SimTest.release(H.DOWN)
    SimTest.waitFrames(3)
    SimTest.expect(not p.crouching, "standing after letting go")
end)

SimTest.add("player: camera follows the player across the level", function()
    local game = H.freshGame()
    settle(game)
    local startCamera = game.cameraX
    SimTest.holdFor(H.RIGHT, 90)
    SimTest.expect(game.cameraX > startCamera, "camera scrolled right")
    local ox = playdate.graphics.getDrawOffset()
    SimTest.expectEq(ox, -game.cameraX, "draw offset matches camera")
    SimTest.screenshot("02_scrolled")
end)
