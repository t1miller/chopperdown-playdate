-- Checks that weapon, ammo, crate and sound definitions are complete and
-- that every image they name exists. Catches typos before they crash the
-- game halfway through a round.
--   lua tests/unit/content_test.lua   (from the repo root)

---@diagnostic disable-next-line: undefined-global -- desktop Lua
package.path = "tests/unit/?.lua;" .. package.path
---@diagnostic disable-next-line: undefined-global -- desktop Lua
local T = require("support")

T.load("utils.lua")
-- loading this loads every ammo image through Assets, which errors if missing
local ok, err = pcall(T.load, "gun_ammo_types.lua")
T.check(ok, "gun_ammo_types.lua loads (all ammo images exist): " .. tostring(err))
T.load("perk_types.lua")

local function read(path)
    ---@diagnostic disable-next-line: undefined-global -- desktop Lua
    local f = assert(io.open("src/" .. path, "r"))
    local s = f:read("a")
    f:close()
    return s
end

local info = read("pdxinfo")
local FIRE_KINDS = {single = true, dual = true, spread = true, projectile = true, rail = true, spear = true,
    boomerang = true, torpedo = true, flame = true, mortar = true, storm = true, beam = true}
local sfxSource = read("sfx.lua")

-- ---------------------------------------------------------------- weapons

for name in pairs(GUN_NAMES) do
    T.check(GUN_TYPE[name] ~= nil, "GUN_TYPE entry for " .. name)
end
for name, gun in pairs(GUN_TYPE) do
    local what = "gun " .. name
    T.check(GUN_NAMES[name] == name, what .. " is in GUN_NAMES")
    T.check(type(gun.label) == "string", what .. " has a label")
    T.check(FIRE_KINDS[gun.fire], what .. " has a valid fire kind: " .. tostring(gun.fire))
    T.check(AMMO_TYPE[gun.ammoType] ~= nil, what .. " ammo type exists: " .. tostring(gun.ammoType))
    T.check(gun.reloadTime and gun.reloadTime > 0, what .. " reload time > 0")
    T.check(gun.infinite or gun.ammo > 0, what .. " starts with ammo")
    T.check(sfxSource:find('kind == "' .. tostring(gun.sound) .. '"', 1, true) ~= nil,
        what .. " sound '" .. tostring(gun.sound) .. "' is handled in Sfx.gun")
    if gun.mapWeapon then
        -- a map weapon: drawn in code (gun/gunart.lua), refills, one map's own
        T.check(MAP_WEAPON[gun.mapWeapon] == name, what .. " is " .. gun.mapWeapon .. "'s map weapon")
        T.check(gun.art == name, what .. " is drawn in code")
        T.check(gun.maxAmmo and gun.ammo <= gun.maxAmmo, what .. " has a most it holds")
        T.check(gun.regen or gun.fire == "boomerang", what .. " refills")
    else
    T.check(pcall(Assets.image, gun.imgTable), what .. " HUD image exists: " .. gun.imgTable)
    T.check(pcall(Assets.imagetable, gun.imgTable), what .. " imagetable exists: " .. gun.imgTable)
    -- the new looks (Settings "weaponLook", the harpoon's "harpoonLook")
    local look = gun.newLook
    T.check(look ~= nil, what .. " has a new look")
    if look then
        T.check(look.setting == (name == "SPEAR" and "harpoonLook" or "weaponLook"), what .. " new look's setting")
        T.check(pcall(Assets.image, look.imgTable), what .. " new HUD image exists: " .. look.imgTable)
        T.check(pcall(Assets.imagetable, look.imgTable), what .. " new imagetable exists: " .. look.imgTable)
        T.check(look.xOffset ~= nil and look.yOffsetFixed ~= nil, what .. " new look has its offsets")
    end
    end
    for _, list in ipairs({gun.framesNormal, gun.framesFlipped}) do
        for _, frame in ipairs(list) do
            T.check(frame >= 1 and frame <= 14, what .. " frame " .. frame .. " in 1..14")
        end
    end
    if gun.fire == "projectile" then
        local ammo = AMMO_TYPE[gun.ammoType]
        T.check(ammo.imgTable ~= nil and ammo.frames ~= nil, what .. " projectile has images and frames")
        local look = ammo.newLook
        T.check(look ~= nil and look.imgTable ~= nil and look.collide and look.ahead,
            what .. " projectile has a new look")
        T.check(look and (look.tumble or (look.headings and look.flickers)), what .. " new look's frames")
    end
end
T.check(AMMO_TYPE.SHOTGUN_BULLET.pelletsPerShot > 0, "shotgun fires pellets")
T.check(AMMO_TYPE.RAIL.damage > 0 and AMMO_TYPE.RAIL.freezeFrames > 0, "rail does damage and stuns")
T.check(AMMO_TYPE.MINIGUN_BULLET.isPlayerShooting == false, "minigun bullets hurt the player")
for _, name in ipairs({"RPG", "GRENADE", "ABOMB"}) do
    local ammo = AMMO_TYPE[name]
    T.check(ammo.physics == "rocket" or ammo.physics == "lob" or ammo.physics == "bounce", name .. " has a physics model")
    if ammo.physics ~= "rocket" then
        T.check(ammo.speed and ammo.gravity, name .. " has a launch speed and gravity")
    else
        T.check(ammo.startSpeed and ammo.accel and ammo.maxSpeed, name .. " accelerates")
    end
end
for name, ammo in pairs(AMMO_TYPE) do
    if ammo.speed and not ammo.physics and name ~= "SPEAR" then   -- bullets (not lobbed projectiles)
        T.check(ammo.isPlayerShooting ~= nil, "bullet ammo " .. name .. " says who fired it")
    end
end

-- ----------------------------------------------------------------- crates

local crateSource = read("map/crate.lua")
local crateItems = {}
for item, parachute, crate in crateSource:gmatch('item = [%w_]+%.([%w_]+), parachute = "([^"]+)", crate = "([^"]+)"') do
    crateItems[item] = true
    T.check(GUN_TYPE[item] ~= nil or PERK_NAMES[item] ~= nil, "crate item exists: " .. item)
    T.check(T.fileExists("src/images/crates/" .. parachute .. ".png"), "parachute image exists: " .. parachute)
    T.check(T.fileExists("src/images/crates/" .. crate .. ".png"), "crate image exists: " .. crate)
end
T.check(next(crateItems) ~= nil, "found the crate list in map/crate.lua")
for name, gun in pairs(GUN_TYPE) do
    if name ~= "MACHINE_GUN" and not gun.mapWeapon then
        T.check(crateItems[name], "a crate drops the " .. name)
    elseif gun.mapWeapon then
        T.check(not crateItems[name], name .. " is only in its map's gold crate")
    end
end
for map, name in pairs(MAP_WEAPON) do
    T.check(GUN_TYPE[name] and GUN_TYPE[name].mapWeapon == map, map .. "'s weapon " .. name .. " exists")
end
T.check(crateItems.ADD_HEALTH, "a crate drops health")
for name in pairs(PERK_NAMES) do
    T.check(crateItems[name], "a crate gives the " .. name .. " perk")
end

-- ------------------------------------------------------------ other images

for _, path in ipairs({"images/helicopter", "images/player", "images/map/toucan",
        "images/guns/minigun", "images/helicopter-explosion-left", "images/helicopter-explosion-right"}) do
    T.check(pcall(Assets.imagetable, path), "imagetable exists: " .. path)
end
for _, font in ipairs({"Roobert-9-Mono-Condensed", "Roobert-24-Medium", "Roobert-11-Medium", "Roobert-11-Bold"}) do
    T.check(T.fileExists("src/fonts/" .. font .. ".fnt"), "font exists: " .. font)
end

-- ----------------------------------------------------------- launcher art

-- width and height from a PNG's header
local function pngSize(path)
    ---@diagnostic disable-next-line: undefined-global -- desktop Lua
    local f = io.open(path, "rb")
    if not f then return nil end
    local header = f:read(24)
    f:close()
    return string.unpack(">I4I4", header, 17)
end
local w, h = pngSize("src/assets/card.png")
T.eq(w, 350, "launcher card width")
T.eq(h, 155, "launcher card height")
w, h = pngSize("src/assets/icon.png")
T.eq(w, 32, "launcher icon width")
T.eq(h, 32, "launcher icon height")
T.check(info and info:find("imagePath=assets/", 1, true) ~= nil, "pdxinfo points at the launcher images")

-- ----------------------------------------------------------------- pdxinfo

T.check(info:find("name=Chopper Down", 1, true) ~= nil, "pdxinfo name")
T.check(info:find("bundleID=com.trent.chopperdown\n", 1, true) ~= nil, "pdxinfo bundleID")
T.check(not info:find("TODO", 1, true), "pdxinfo has no TODO")

T.done()
