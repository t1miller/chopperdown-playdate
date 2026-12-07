---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- The guns' new look (Settings "weaponLook", WEAPONS): each gun's new sheet,
-- its shots leaving the barrel, tracers, pre-turned rockets and a-bombs, the
-- tumbling grenade, the rail beam, pooled trail puffs; and "classic" giving
-- back the old art.

local gfx <const> = playdate.graphics

local GUNS <const> = {"MACHINE_GUN", "UZI", "SHOTGUN", "GRENADE", "RPG", "RAIL", "ABOMB"}

-- the helicopter parked up and off to the right, so shots fly at an angle
local function setup()
    local game = H.freshGame()
    SimTest.waitUntil(function() return game.player.onGround end, 60, "player on the ground")
    resetPerks()
    PERKS.INVINCIBLE:activate()
    game.sky:set("clear")
    local heli = H.pinHelicopter(game)
    heli.health = 100000
    heli:moveTo(game.player.position.x + 150, 110)
    return game, heli
end

local function find(cls)
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        if H.isA(s, cls) then return s end
    end
end

local function playerBullet()
    for _, s in ipairs(H.spritesTagged("bullet")) do
        if (s --[[@as Bullet]]):isPlayerShooting() then return s end
    end
end

SimTest.add("weapon look: every gun has its new sheet, and its shots leave the barrel", function()
    local game = setup()
    SimTest.expectEq(Settings.get("weaponLook"), "new", "new by default")
    for _, name in ipairs(GUNS) do
        H.equip(game, name)
        local gun = game.gun
        local look = GUN_TYPE[name].newLook
        SimTest.expect(gun.imagetable == Assets.imagetable(look.imgTable), name .. " new sheet")
        SimTest.expectEq(#gun.imagetable, 14, name .. " 14 frames")
        local w, h = gun.imagetable[1]:getSize()
        SimTest.expectEq(gun.muzzleDistance, w / 2 - look.muzzleInset, name .. " muzzle in from the edge")
        -- the barrel's end is just behind the muzzle (in the unturned art,
        -- empty): on the axis, or for the uzis and the rail gun's rails, beside it
        local tipX = math.floor(w / 2 + gun.muzzleDistance) - 1
        local found = false
        for _, dy in ipairs({0, -1, 1, -2, 2, -3, 3}) do
            if gun.imagetable[7]:sample(tipX, h // 2 + dy) == gfx.kColorBlack then found = true end
        end
        SimTest.expect(found, name .. " barrel ends at the muzzle")
        SimTest.expect(gun.hold == look, name .. " held by the new look's offsets")
    end
end)

for i, name in ipairs(GUNS) do
    SimTest.add("weapon look: " .. name .. " fires the new look", function()
        local game = setup()
        H.equip(game, name)
        local gun = game.gun
        SimTest.waitFrames(3)   -- (turned to the helicopter)
        local tag = ("%d_%d_%s"):format(200 + i, i, name:lower())
        SimTest.hold(H.B)
        local shot = nil
        SimTest.waitUntil(function()
            shot = find(Projectile) or find(RailBeam) or playerBullet()
            return shot ~= nil
        end, 60, name .. " to fire")
        -- the flash (or back-blast): the frame it fired, and the two after
        for f = 0, 2 do
            if f > 0 then SimTest.waitFrames(1) end
            if SimTest.outDir and playdate.simulator then
                playdate.simulator.writeToFile(gfx.getWorkingImage(), SimTest.outDir .. "/" .. tag .. "_fire" .. f .. ".png")
            end
        end
        SimTest.release(H.B)
        local kind = GUN_TYPE[name].fire
        if kind == "projectile" then
            local p = shot --[[@as Projectile]]
            SimTest.expect(H.isA(p, Projectile), "a projectile")
            SimTest.expect(p.look == AMMO_TYPE[GUN_TYPE[name].ammoType].newLook, "the new look")
            SimTest.expectEq(p:getRotation(), 0, "never rotated (the art comes turned)")
            SimTest.waitFrames(name == "RPG" and 4 or 7)
            SimTest.screenshot(tag .. "_flight")
            if name ~= "GRENADE" then
                SimTest.expect(H.countClass(TrailPuff) > 0, "a trail of puffs")
            end
            local frames, changed = p.shownFrame, false
            for _ = 1, 6 do
                SimTest.waitFrames(1)
                if p.shownFrame ~= frames then changed = true end
            end
            SimTest.expect(changed or p.destroyed, "it animates in flight")
            SimTest.screenshot(tag .. "_flight2")
        elseif kind == "rail" then
            SimTest.expectEq(H.countClass(RailFlash), 0, "no classic flash")
            SimTest.waitFrames(2)
            SimTest.screenshot(tag .. "_beam")
            SimTest.waitFrames(4)
            SimTest.screenshot(tag .. "_beam2")
            SimTest.waitFrames(8)
            SimTest.expectEq(H.countClass(RailBeam), 0, "the beam fades away")
        else
            local b = shot --[[@as Bullet]]
            local w, h = b:getSize()
            SimTest.expect(w > 5 or h > 5, ("a tracer, not a dot: %dx%d"):format(w, h))
            SimTest.expectEq(b:getCollideRect().width, 3, "the same 3 px core hits")
            SimTest.waitFrames(4)
            SimTest.screenshot(tag .. "_flight")
        end
    end)
end

SimTest.add("weapon look: the grenade tumbles and flashes before it goes off", function()
    local game = setup()
    -- (straight up from high: in the air until the fuse runs out)
    local g = Projectile(game.player.position.x, 120, -90, AMMO_TYPE.GRENADE)
    local seen = {}
    local lit = false
    local tumble = g.look.tumble
    for _ = 1, AMMO_TYPE.GRENADE.fuseFrames - 2 do
        SimTest.waitFrames(1)
        if g.destroyed then break end
        seen[g.shownFrame] = true
        if g.shownFrame > tumble then lit = true end
    end
    local n = 0
    for _ in pairs(seen) do n += 1 end
    SimTest.expect(n >= 6, "tumbled through " .. n .. " frames")
    SimTest.expect(lit, "flashed as the fuse ran out")
end)

SimTest.add("weapon look: trail puffs are a fixed pool, not a new sprite each", function()
    local game = setup()
    for _ = 1, 4 do
        Projectile(game.player.position.x, 180, -80, AMMO_TYPE.RPG)
    end
    SimTest.waitFrames(30)
    SimTest.expect(H.countClass(TrailPuff) <= 24, "at most the pool: " .. H.countClass(TrailPuff))
    SimTest.expectEq(H.countClass(Smoke), 0, "no classic smoke sprites")
end)

SimTest.add("weapon look: classic gives back the old guns and shots", function()
    local game = setup()
    Settings.set("weaponLook", "classic")
    H.equip(game, "SPEAR")   -- (so the machine gun is made anew)
    for _, name in ipairs(GUNS) do
        H.equip(game, name)
        local gun = game.gun
        SimTest.expect(gun.imagetable == Assets.imagetable(GUN_TYPE[name].imgTable), name .. " classic sheet")
        SimTest.expectEq(gun.muzzleDistance, gun.imagetable[1]:getSize() / 2, name .. " muzzle at the edge")
        SimTest.expect(gun.hold == gun.gun, name .. " held by the gun's own offsets")
    end
    local b = Bullet(200, 100, 30, AMMO_TYPE.MACHINEGUN_BULLET)
    SimTest.expectEq(b.width, 5, "a square bullet")
    b:remove()
    local p = Projectile(200, 150, -45, AMMO_TYPE.RPG)
    SimTest.expect(p.look == nil, "the old rocket")
    SimTest.expect(p.imagetable == AMMO_TYPE.RPG.imgTable, "the old rocket art")
    p:destroy()
    RailShot(200, 150, -45, AMMO_TYPE.RAIL, 1)
    SimTest.expectEq(H.countClass(RailFlash), 1, "the old rail flash")
    SimTest.expectEq(H.countClass(RailBeam), 0, "no new beam")
    -- the harpoon has its own setting
    H.equip(game, "SPEAR")
    SimTest.expect(game.gun.imagetable == Assets.imagetable("images/guns/harpoongun"), "harpoon still new")
    Settings.reset()
end)

-- a sheet of every gun's new look, turned as in play, over light and dark
-- ground (for looking at: 210_showcase)
SimTest.add("weapon look: showcase", function()
    local game = setup()
    local backdrop = gfx.image.new(DISPLAY_WIDTH, DISPLAY_HEIGHT, gfx.kColorWhite)
    gfx.pushContext(backdrop)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(DISPLAY_WIDTH / 2, 0, DISPLAY_WIDTH / 2, DISPLAY_HEIGHT)
        ditherBlack(0.5)
        gfx.fillRect(0, DISPLAY_HEIGHT / 2, DISPLAY_WIDTH / 2, DISPLAY_HEIGHT / 2)
    gfx.popContext()
    local sprites = {}
    local function add(image, x, y, rotation)
        local s = gfx.sprite.new(image)
        s:setIgnoresDrawOffset(true)
        s:setZIndex(Z.HUD + 1)
        s:moveTo(x, y)
        if rotation then s:setRotation(rotation) end
        s:add()
        sprites[#sprites + 1] = s
        return s
    end
    add(backdrop, DISPLAY_WIDTH / 2, DISPLAY_HEIGHT / 2):setZIndex(Z.HUD)
    -- each gun ready, firing and just after, flat and turned up a little
    for i, name in ipairs(GUNS) do
        local sheet = Assets.imagetable(GUN_TYPE[name].newLook.imgTable)
        local y = 16 + (i - 1) * 32
        for k, frame in ipairs({1, 2, 3}) do
            add(sheet[frame], 30 + (k - 1) * 62, y, k == 3 and 340 or nil)
            add(sheet[frame], 230 + (k - 1) * 62, y, k == 3 and 340 or nil)
        end
    end
    SimTest.waitFrames(2)
    SimTest.screenshot("210_showcase_guns")
    for _, s in ipairs(sprites) do s:remove() end
    sprites = {}
    add(backdrop, DISPLAY_WIDTH / 2, DISPLAY_HEIGHT / 2):setZIndex(Z.HUD)
    -- the shots: rocket and a-bomb at headings, grenade tumbling, puffs, tracers
    local rocket, bomb = AMMO_TYPE.RPG.newLook.imgTable, AMMO_TYPE.ABOMB.newLook.imgTable
    local grenade = AMMO_TYPE.GRENADE.newLook.imgTable
    local puffs = Assets.imagetable("images/guns/puff-new")
    for half = 0, 1 do
        local x0 = half * 200
        for k = 0, 5 do
            add(rocket[k * 36 + 1 + (k % 3)], x0 + 20 + k * 32, 20)   -- every 30 degrees... (12 headings apart)
            add(bomb[k * 24 + 1], x0 + 20 + k * 32, 56)
            add(grenade[k * 3 + 1 + (k == 5 and 16 or 0)], x0 + 20 + k * 32, 88)
        end
        for k = 1, 11 do
            add(puffs[k], x0 + 10 + (k - 1) * 17, 112 + (half == 0 and 0 or 0))
        end
    end
    SimTest.waitFrames(2)
    SimTest.screenshot("211_showcase_shots")
    for _, s in ipairs(sprites) do s:remove() end
    -- tracers, live
    local camX = -gfx.getDrawOffset()
    for a = 0, 330, 30 do
        Bullet(camX + 40 + a // 30 * 28, 40, a - 90, AMMO_TYPE.MACHINEGUN_BULLET)
        Bullet(camX + 40 + a // 30 * 28, 75, a - 90, AMMO_TYPE.UZI_BULLET)
        Bullet(camX + 40 + a // 30 * 28, 100, a - 90, AMMO_TYPE.SHOTGUN_BULLET)
    end
    SimTest.waitFrames(1)
    SimTest.screenshot("212_showcase_tracers")
end)
