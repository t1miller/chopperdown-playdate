---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- Each perk does what it says, and the HUD shows it.

SimTest.add("perks: invincible blocks bullet damage", function()
    local game = H.freshGame()
    resetPerks()
    PERKS.INVINCIBLE:activate()
    H.pinHelicopter(game, true)
    SimTest.waitFrames(150)
    SimTest.expectEq(game.player:getHealth(), 100, "no damage while invincible")
end)

SimTest.add("perks: 3x damage triples hits on the helicopter", function()
    local game = H.freshGame()
    resetPerks()
    local heli = H.pinHelicopter(game)
    heli:hit(H.fakeShot(10))
    SimTest.expectEq(heli.health, 90, "normal hit")
    PERKS.X3_DAMAGE:activate()
    heli:hit(H.fakeShot(10))
    SimTest.expectEq(heli.health, 60, "tripled hit")
end)

SimTest.add("perks: slow-mo slows enemy bullets (even ones already flying) but not the player's", function()
    H.freshGame()
    resetPerks()
    local enemyAmmo = {damage = 1, speed = 5, isPlayerShooting = false}
    local enemy = Bullet(300, 20, 0, enemyAmmo)
    local mine = Bullet(300, 40, 0, AMMO_TYPE.MACHINEGUN_BULLET)
    local function travel(bullet, frames)
        local x = bullet.x
        SimTest.waitFrames(frames)
        return bullet.x - x
    end
    local fast = travel(enemy, 4)
    PERKS.TIME_SLOW:activate()
    local slow = travel(enemy, 4)
    local mineSlow = travel(mine, 4)
    SimTest.expect(math.abs(fast - 20) < 0.01, "enemy bullet normally 5 px/frame, moved " .. fast)
    SimTest.expect(math.abs(slow - 4) < 0.01, "slowed 5x mid-flight, moved " .. slow)
    SimTest.expect(math.abs(mineSlow - 28) < 0.01, "player bullet still 7 px/frame, moved " .. mineSlow)
    enemy:remove(); mine:remove()
end)

SimTest.add("perks: infinite ammo keeps the count from dropping", function()
    local game = H.freshGame()
    resetPerks()
    PERKS.INVINCIBLE:activate()
    H.pinHelicopter(game)
    local gun = H.equip(game, "UZI")
    local ammo = gun.ammo
    PERKS.INFINITE_AMMO:activate()
    SimTest.holdFor(H.B, 30)
    SimTest.expectEq(gun.ammo, ammo, "uzi ammo unchanged")
    SimTest.expectEq(game.hud.values.ammo, "inf", "HUD shows inf")
end)

SimTest.add("perks: HUD shows the active perk and its countdown", function()
    local game = H.freshGame()
    resetPerks()
    SimTest.waitFrames(2)
    SimTest.expectEq(game.hud.values.perkText, nil, "no perk shown")
    PERKS.TIME_SLOW:activate()
    SimTest.waitFrames(2)
    SimTest.expectEq(game.hud.values.perkText, "SLOW 15", "perk shown")
    SimTest.screenshot("10_hud_perk")
end)

SimTest.add("perks: health crate heals, capped at 100", function()
    local game = H.freshGame()
    resetPerks()
    local p = game.player
    p.health = 50
    game.inventory:addItem("ADD_HEALTH", p)
    SimTest.expectEq(p:getHealth(), 70, "healed by 20")
    p.health = 95
    game.inventory:addItem("ADD_HEALTH", p)
    SimTest.expectEq(p:getHealth(), 100, "capped at 100")
end)

SimTest.add("perks: every perk label fits in the HUD", function()
    for _, perk in pairs(PERKS) do
        local text = Hud.perkText(perk.label, 15)
        local width = Hud.FONT:getTextWidth(text)
        SimTest.expect(width <= Hud.TEXT_WIDTH, ("'%s' is %d px, HUD fits %d"):format(text, width, Hud.TEXT_WIDTH))
    end
end)
