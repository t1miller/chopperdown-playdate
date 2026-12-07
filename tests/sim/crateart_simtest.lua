---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- The crates drawn in code (map/crateart, Settings "crateLook" new) and the
-- gold crates the map weapons come in.

local gfx <const> = playdate.graphics

local ITEMS <const> = {
    "ABOMB", "GRENADE", "RPG", "RAIL", "SPEAR", "SHOTGUN", "UZI",
    "ADD_HEALTH", "INVINCIBLE", "INFINITE_AMMO", "X3_DAMAGE", "TIME_SLOW", "SIREN", "NOT_A_THING",
    "BOOMERANG", "FROST", "TORPEDO", "FLAMER", "MORTAR", "STORM", "TRACTOR",
}

-- a game with one helicopter that never shoots, and the player safe
local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    Debug.godMode = true
    local gun = H.spawnOnly(game, "gunship", "hover").gun
    gun:stopShooting()
    gun.startShooting = function() end
    return game
end

-- walks toward the crate until onPicked() is true
local function walkTo(game, crate, onPicked)
    local button = crate.x > game.player.position.x and H.RIGHT or H.LEFT
    SimTest.hold(button)
    SimTest.waitUntil(onPicked, 300, "the player walks into the crate and picks it up")
    SimTest.release(button)
end

local function fill(img, coverage)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(0, 0, img.width, img.height)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(coverage)
        gfx.fillRect(0, 0, img.width, img.height)
    gfx.popContext()
end

SimTest.add("crates: every item's crate is drawn (contact sheet)", function()
    for _, item in ipairs(ITEMS) do
        local chute, box = CrateArt.parachute(item), CrateArt.crate(item)
        local w, h = chute:getSize()
        SimTest.expect(w == 93 and h == 129, item .. ": parachute is 93 x 129")
        w, h = box:getSize()
        SimTest.expect(w == 30 and h == 30, item .. ": crate is 30 x 30")
        SimTest.expect(CrateArt.parachute(item) == chute and CrateArt.crate(item) == box, item .. ": cached")
        -- the box hangs where the old images had it (33, 99), its black rim inside a white edge
        SimTest.expectEq(chute:sample(33 + 15, 99 + 1), gfx.kColorBlack, item .. ": box top rim")
        SimTest.expectEq(chute:sample(33 + 15, 128 - 1), gfx.kColorBlack, item .. ": box bottom rim")
        SimTest.expectEq(chute:sample(33 + 15, 128), gfx.kColorWhite, item .. ": box's white edge")
    end
    SimTest.expectEq(CrateArt.familyOf("BOOMERANG"), "gold", "map weapons are gold")
    SimTest.expectEq(CrateArt.familyOf("ADD_HEALTH"), "power", "perks are power-ups")
    SimTest.expectEq(CrateArt.familyOf("RPG"), "weapon", "guns are wooden crates")
    if not (SimTest.outDir and playdate.simulator) then return end

    -- parachutes over a light sky, landed crates on white, grey and dark ground
    local perRow, cw, ch = 7, 100, 182
    local rows = math.ceil(#ITEMS / perRow)
    local sheet = gfx.image.new(perRow * cw, rows * ch, gfx.kColorWhite)
    fill(sheet, 0.25)
    gfx.pushContext(sheet)
        for i, item in ipairs(ITEMS) do
            local x, y = ((i - 1) % perRow) * cw, ((i - 1) // perRow) * ch
            CrateArt.parachute(item):draw(x + 3, y + 2)
            gfx.setColor(gfx.kColorWhite)
            gfx.fillRect(x, y + 136, 33, 46)
            gfx.setColor(gfx.kColorBlack)
            ditherBlack(0.5)
            gfx.fillRect(x + 33, y + 136, 34, 46)
            ditherBlack(0.8)
            gfx.fillRect(x + 67, y + 136, 33, 46)
            for k = 0, 2 do CrateArt.crate(item):draw(x + 2 + k * 33, y + 144) end
        end
    gfx.popContext()
    playdate.simulator.writeToFile(sheet:scaledImage(2), SimTest.outDir .. "/crateart_01_sheet.png")

    -- the landed crates big, to judge the icons
    local big = gfx.image.new(perRow * 36, rows * 36, gfx.kColorWhite)
    fill(big, 0.5)
    gfx.pushContext(big)
        for i, item in ipairs(ITEMS) do
            CrateArt.crate(item):draw(((i - 1) % perRow) * 36 + 3, ((i - 1) // perRow) * 36 + 3)
        end
    gfx.popContext()
    playdate.simulator.writeToFile(big:scaledImage(4), SimTest.outDir .. "/crateart_02_icons.png")
end)

SimTest.add("crates: with the new look a crate falls, lands and is picked up", function()
    local game = setup()
    Settings.set("crateLook", "new")
    local p = game.player.position
    local crate = Crate(p.x + 90, "SHOTGUN")
    SimTest.expect(crate:getImage() == CrateArt.parachute("SHOTGUN"), "the drawn parachute")
    SimTest.expect(not crate.tough, "a plain crate isn't tough")
    SimTest.waitUntil(function() return crate.landed end, 240, "landing")
    SimTest.expect(crate:getImage() == CrateArt.crate("SHOTGUN"), "the drawn crate on the ground")
    SimTest.expect(crate.lifeLeft > 7 * 30 and crate.lifeLeft <= 8 * 30, "8 s on the ground")
    SimTest.screenshot("crateart_03_landed")
    walkTo(game, crate, function() return game.inventory:findGun("SHOTGUN") ~= nil end)
    SimTest.expectEq(H.countTagged("crate"), 0, "picked up")

    -- a power-up too
    game.player.health = 1
    local health = Crate(game.player.position.x - 90, "ADD_HEALTH")
    SimTest.expect(health:getImage() == CrateArt.parachute("ADD_HEALTH"), "the power-up's parachute")
    SimTest.waitUntil(function() return health.landed end, 240, "landing")
    walkTo(game, health, function() return H.countTagged("crate") == 0 end)
    SimTest.expect(game.player.health > 1, "healed")
end)

SimTest.add("crates: classic look keeps the old images; the siren follows the setting", function()
    setup()
    Settings.set("crateLook", "classic")
    local crate = Crate(200, "RPG")
    local w, h = crate:getImage():getSize()
    SimTest.expect(crate:getImage() ~= CrateArt.parachute("RPG"), "the old parachute image")
    SimTest.expect(w == 93 and h == 129, "same size as ever")
    SimTest.expect(Siren_crateKind().parachuteImage ~= CrateArt.parachute("SIREN"), "classic siren: its own art")
    Settings.set("crateLook", "new")
    SimTest.expect(Siren_crateKind().parachuteImage == CrateArt.parachute("SIREN"), "new siren: CrateArt")
    crate:pickUp()
end)

SimTest.add("crates: map weapons come in tough gold crates that last 20 s", function()
    local game = setup()
    Settings.set("crateLook", "classic")   -- gold crates are drawn either way
    local p = game.player.position
    local crate = Crate(p.x + 120, "BOOMERANG")
    SimTest.expect(crate.tough, "tough")
    SimTest.expect(crate:getImage() == CrateArt.parachute("BOOMERANG"), "the gold parachute")
    SimTest.waitUntil(function() return crate.landed end, 240, "landing")
    SimTest.expect(crate:getImage() == CrateArt.crate("BOOMERANG"), "the gold crate")
    SimTest.expect(crate.lifeLeft > 19 * 30, "20 s on the ground")
    -- enemy fire doesn't break it
    Bullet(crate.x, crate.y - 40, 90, {damage = 5, speed = 4, isPlayerShooting = false})
    SimTest.waitFrames(30)
    SimTest.expectEq(H.countTagged("crate"), 1, "still there after being shot")
    -- still there when a plain crate would have gone
    SimTest.waitFrames(8 * 30)
    SimTest.expectEq(H.countTagged("crate"), 1, "still there after 9 s")
    SimTest.screenshot("crateart_04_gold")
    walkTo(game, crate, function() return game.inventory:findGun("BOOMERANG") ~= nil end)
    SimTest.expectEq(H.countTagged("crate"), 0, "picked up")
end)
