-- Helpers shared by the simulator tests.

local gfx <const> = playdate.graphics

H = {}

H.LEFT, H.RIGHT, H.UP, H.DOWN = playdate.kButtonLeft, playdate.kButtonRight, playdate.kButtonUp, playdate.kButtonDown
H.A, H.B = playdate.kButtonA, playdate.kButtonB

-- Starts a new round (the Game is created once: it adds system menu items).
function H.freshGame()
    SimTest.releaseAll()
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
