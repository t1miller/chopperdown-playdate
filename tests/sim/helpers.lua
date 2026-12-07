---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Helpers shared by the simulator tests.

local gfx <const> = playdate.graphics

H = {}

H.LEFT, H.RIGHT, H.UP, H.DOWN = playdate.kButtonLeft, playdate.kButtonRight, playdate.kButtonUp, playdate.kButtonDown
H.A, H.B = playdate.kButtonA, playdate.kButtonB

-- Starts a new round (the Game is created once: it adds system menu items).
function H.freshGame()
    SimTest.releaseAll()
    Crank.override = {docked = true}   -- tests that use the crank set it themselves
    Settings.reset()                   -- crank experiments at their defaults
    -- debug settings last for the session: start every test clean
    Debug.godMode, Debug.infiniteAmmo, Debug.freezeEnemies, Debug.crankDocked = false, false, false, false
    Debug.showFPS, Debug.showHitboxes, Debug.showStats, Debug.sky = false, false, false, "auto"
    Debug.crateRate = "2x"
    Debug.setSpeed("1x")
    if SimTest.game and SimTest.game.debugPanel:isOpen() then SimTest.game.debugPanel:close() end
    Save.set("band", 0)   -- no creatures gathered (tests that want some set it)
    if SimTest.game then
        SimTest.game:newGame()
    else
        SimTest.game = Game()
    end
    SimTest.waitFrames(2)
    return SimTest.game
end

-- Parks the helicopter right above the player, hovering and not leaving,
-- so shots have a fixed target. Optionally stops it shooting.
function H.pinHelicopter(game, keepShooting)
    local heli = game.helicopter
    heli:stopFlying()
    heli.phase = "hover"
    heli.hoverLeft = math.huge
    heli.facingLeft = false
    heli.gunTarget = nil
    heli:showPose("fly")
    local p = game.player.position
    heli:moveTo(p.x - HELICOPTER_WIDTH / 2, 0)
    if keepShooting then
        heli.gun:startShooting()
    else
        heli.gun:stopShooting()
    end
    return heli
end

-- adds a gun and makes it the current one
function H.equip(game, name)
    game.inventory:addGun(name)
    local index = game.inventory:findGun(name)
    game.inventory.currentIdx = index
    SimTest.waitFrames(2)   -- Game swaps the AnimatedGun on its next update
    SimTest.expectEq(game.gun.gun.name, name, "equipped gun")
    return game.gun.gun
end

function H.spritesTagged(tag)
    local found = {}
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if s.tag == tag then found[#found + 1] = s end
    end
    return found
end

function H.countTagged(tag)
    return #H.spritesTagged(tag)
end

function H.countTimers()
    return #playdate.timer.allTimers() + #playdate.frameTimer.allTimers()
end

-- a stand-in for a shot, for calling Helicopter:hit directly
function H.fakeShot(damage)
    return {ammo = {damage = damage}}
end

-- Replaces whatever is flying with one helicopter of the given kind and
-- pattern, and stops new ones arriving, so a test can watch it alone.
function H.spawnOnly(game, kind, pattern)
    for _, heli in ipairs(game.helicopters) do heli:destroy() end
    game.helicopters = {}
    game.spawnDelay = math.huge
    local p = game.player.position
    local level = Level.current or {}
    local heli = Helicopter{kind = kind, pattern = pattern, level = 0, playerX = p.x, playerY = p.y,
        boat = level.boats, lander = level.landers}   -- (the level's craft)
    heli.onDowned = function(h, cause) game:onHelicopterDowned(h, cause) end
    table.insert(game.helicopters, heli)
    game.helicopter = heli
    return heli
end

-- sprite:isa(Class), typed loosely: the Playdate stubs expect a plain table
---@param sprite any
---@param cls any
---@return boolean
function H.isA(sprite, cls)
    return sprite:isa(cls)
end

function H.countClass(cls)
    local n = 0
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, cls) then n += 1 end
    end
    return n
end

-- crank out at `position` degrees, turning `change` degrees per frame
function H.crank(position, change)
    Crank.override = {docked = false, position = position or 0, change = change or 0}
end
