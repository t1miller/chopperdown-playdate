---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- The debug panel: opening pauses the game, the list navigates, and each
-- setting does what it says.

local gfx <const> = playdate.graphics

local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    return game, game.debugPanel
end

local function press(panel, button)
    panel.inputHandler[button .. "ButtonDown"]()
    SimTest.waitFrames(1)
end

local function enemyBullets()
    local n = 0
    for _, b in ipairs(H.spritesTagged("bullet")) do
        if not b:isPlayerShooting() then n += 1 end
    end
    return n
end

SimTest.add("debug panel: opens over a paused game, navigates, closes with B", function()
    local game, panel = setup()
    local heli = game.helicopter
    panel:show()
    SimTest.waitFrames(2)
    local x, y = heli.x, heli.y
    SimTest.waitFrames(20)
    SimTest.expect(heli.x == x and heli.y == y, "helicopter frozen while the panel is open")
    SimTest.expectEq(panel:tabName(), "GAME", "on the GAME tab")
    SimTest.expectEq(panel:row().label, "Restart game", "first row selected")
    press(panel, "down")
    SimTest.expectEq(panel:row().label, "God mode", "down skips section headers")
    SimTest.screenshot("80_debug_panel")
    press(panel, "up")
    press(panel, "up")
    SimTest.expect(panel:row().tabBar, "up from the first row: the tab bar")
    press(panel, "right")
    SimTest.expectEq(panel:tabName(), "SPAWN", "right: the next tab")
    press(panel, "down")
    SimTest.expectEq(panel:row().label, "Wave", "down into it")
    press(panel, "up")
    press(panel, "left")
    press(panel, "left")
    SimTest.expectEq(panel:tabName(), "PERF", "left from the first tab wraps to the last")
    press(panel, "down")
    SimTest.screenshot("81_debug_panel_perf_tab")
    -- every row is on some tab, and every tab has rows
    local count = 0
    for _, tab in ipairs(panel.tabs) do
        local rows = 0
        for _, r in ipairs(tab.rows) do if not r.section then rows += 1 end end
        SimTest.expect(rows > 0, tab.name .. " has rows")
        count += rows
    end
    local all = 0
    for _, r in ipairs(panel.allRows) do if r.label then all += 1 end end
    SimTest.expectEq(count, all, "every row on a tab")
    panel:select("Car gatling (B fires)")
    SimTest.expectEq(panel:tabName(), "RIDES", "select finds a row on another tab")
    SimTest.waitFrames(1)
    SimTest.screenshot("82_debug_panel_rides_tab")
    press(panel, "B")
    SimTest.expect(not panel:isOpen(), "B closes")
    SimTest.waitFrames(10)
    SimTest.expect(heli.x ~= x or heli.y ~= y, "game runs again")
end)

SimTest.add("debug panel: god mode and infinite ammo", function()
    local game, panel = setup()
    panel:show()
    panel:select("God mode")
    press(panel, "A")
    panel:select("Infinite ammo")
    press(panel, "right")
    press(panel, "B")
    SimTest.expect(Debug.godMode and Debug.infiniteAmmo, "both on")

    local p = game.player
    Bullet(p.position.x, p.position.y - 70, 90, {damage = 50, speed = 4, isPlayerShooting = false})
    SimTest.waitFrames(30)
    SimTest.expectEq(p:getHealth(), 100, "no damage in god mode")

    local gun = H.equip(game, "UZI")
    local ammo = gun.ammo
    SimTest.holdFor(H.B, 20)
    SimTest.expectEq(gun.ammo, ammo, "ammo unchanged")
end)

SimTest.add("debug panel: give weapons, refill health", function()
    local game, panel = setup()
    game.player.health = 20
    panel:show()
    panel:select("Give all weapons")
    press(panel, "A")
    panel:select("Refill health")
    press(panel, "A")
    SimTest.expect(panel.message:find("health", 1, true) ~= nil, "feedback message: " .. panel.message)
    press(panel, "B")
    local all = 0
    for _ in pairs(GUN_TYPE) do all += 1 end
    SimTest.expectEq(#game.inventory.guns, all, "every weapon, the map weapons too")
    SimTest.expectEq(game.player:getHealth(), 100, "health refilled")
end)

SimTest.add("debug panel: spawn each pattern, a scout, the boss and a paratrooper", function()
    local game, panel = setup()
    PERKS.INVINCIBLE:activate()
    panel:show()
    local row = panel:select("Spawn")
    for i, what in ipairs(row.choices) do
        row.index = i
        press(panel, "A")
        SimTest.expect(panel.message:find(what, 1, true) ~= nil, "spawned " .. what .. ": " .. panel.message)
    end
    press(panel, "B")
    SimTest.waitFrames(2)
    local kinds, patterns = {}, {}
    for _, h in ipairs(game.helicopters) do
        kinds[h.kind] = true
        if h.patternName then patterns[h.patternName] = true end
    end
    SimTest.expect(kinds.boss and kinds.scout and kinds.gunship, "boss, scout and gunships")
    SimTest.expect(patterns.strafe and patterns.bomber and patterns.sniper and patterns.hover, "every pattern")
    SimTest.expectEq(#game.soldiers, 1, "a paratrooper")
    SimTest.waitFrames(40)
    SimTest.screenshot("82_debug_spawned")
end)

SimTest.add("debug panel: wave, sky, crate and kill all", function()
    local game, panel = setup()
    PERKS.INVINCIBLE:activate()
    panel:show()
    panel:select("Wave")
    press(panel, "right")
    press(panel, "right")
    press(panel, "right")
    SimTest.expectEq(game.director.wave, 4, "wave 4")
    SimTest.expectEq(game.sky.kind, game.director:sky(Level.current.skies), "the sky follows the new wave")
    local sky = panel:select("Sky")
    press(panel, "right")             -- clear
    SimTest.expectEq(game.sky.kind, "clear", "sky forced clear")
    local crate = panel:select("Drop crate")
    for i, item in ipairs(crate.choices) do
        if item == "SPEAR" then crate.index = i end
    end
    press(panel, "A")
    panel:select("Kill all enemies")
    press(panel, "A")
    press(panel, "B")
    SimTest.expectEq(game.helicopter.phase, "crash", "helicopter going down")
    local spear = false
    for _, c in ipairs(H.spritesTagged("crate")) do
        if c.itemName == "SPEAR" then spear = true end
    end
    SimTest.expect(spear, "harpoon crate dropped")
    -- a new wave keeps the forced sky
    game:startWave()
    SimTest.expectEq(game.sky.kind, "clear", "forced sky survives a new wave")
end)

SimTest.add("debug panel: freeze enemies, game speed, crank docked", function()
    local game, panel = setup()
    PERKS.INVINCIBLE:activate()
    local heli = H.pinHelicopter(game, true)
    panel:show()
    panel:select("Freeze enemies")
    press(panel, "A")
    panel:select("Game speed")
    press(panel, "left")
    SimTest.expectEq(playdate.display.getRefreshRate(), 15, "0.5x = 15 fps")
    press(panel, "right")
    SimTest.expectEq(playdate.display.getRefreshRate(), 30, "back to 30")
    panel:select("Crank")
    press(panel, "right")
    press(panel, "B")
    Crank.override = nil
    SimTest.waitFrames(2)
    SimTest.expect(Crank.docked, "crank treated as docked")

    local x, before = heli.x, enemyBullets()
    heli.gun.sinceShot = 0
    SimTest.waitFrames(60)
    SimTest.expectEq(heli.x, x, "frozen helicopter doesn't move")
    SimTest.expectEq(enemyBullets(), before, "frozen helicopter doesn't shoot")
    Debug.freezeEnemies = false
    SimTest.waitFrames(30)
    SimTest.expect(enemyBullets() > before, "shoots again when unfrozen")
    Crank.override = {docked = true}
end)

SimTest.add("debug panel: FPS, hitboxes and stats overlays", function()
    local game, panel = setup()
    PERKS.INVINCIBLE:activate()
    panel:show()
    panel:select("Show hitboxes")
    press(panel, "A")
    panel:select("Show stats")
    press(panel, "A")
    panel:select("Show FPS")
    press(panel, "A")
    press(panel, "B")
    SimTest.waitFrames(30)
    SimTest.expect(H.countClass(DebugOverlay) == 1, "overlay on")
    SimTest.screenshot("83_debug_overlays")
    Debug.showHitboxes, Debug.showStats = false, false
    SimTest.waitFrames(2)
    SimTest.expectEq(H.countClass(DebugOverlay), 0, "overlay off")
    -- it comes back after a restart if still on
    Debug.showStats = true
    game:newGame()
    SimTest.waitFrames(2)
    SimTest.expectEq(H.countClass(DebugOverlay), 1, "overlay survives a restart")
end)

SimTest.add("debug panel: unlock everything, reset save (with confirm), restart run", function()
    local game, panel = setup()
    Save.set("stats", {})
    panel:show()
    panel:select("Unlock everything")
    press(panel, "A")
    SimTest.expect(Progress.isUnlocked("RAIL", Save.get("stats")), "everything unlocked")
    panel:select("Reset save data")
    press(panel, "A")
    SimTest.expect(Progress.isUnlocked("RAIL", Save.get("stats")), "first A only asks to confirm")
    SimTest.expect(panel.message:find("again", 1, true) ~= nil, "asks to confirm: " .. panel.message)
    press(panel, "A")
    SimTest.expect(not Progress.isUnlocked("RAIL", Save.get("stats") or {}), "save reset")
    SimTest.expectEq(Save.get("audio"), "music", "defaults back")

    game.score.total = 500
    SimTest.expectEq(panel.tabs[1].rows[1].label, "Restart game", "restart is the very first row of the first tab")
    panel:select("Restart game")
    press(panel, "A")
    SimTest.expect(not panel:isOpen(), "panel closes")
    SimTest.expectEq(game.score.total, 0, "new run")
end)
