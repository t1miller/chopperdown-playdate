import 'settings'
import 'gun/gunart'
local gfx <const> = playdate.graphics

-- Adding a weapon: add it to GUN_NAMES and GUN_TYPE (and AMMO_TYPE if it
-- needs new ammo), then add a crate for it in map/crate.lua.

GUN_NAMES = {
    ABOMB = "ABOMB",
    RPG = "RPG",
    GRENADE = "GRENADE",
    RAIL = "RAIL",
    SPEAR = "SPEAR",
    UZI = "UZI",
    MACHINE_GUN = "MACHINE_GUN",
    SHOTGUN = "SHOTGUN",
    -- each map's own weapon (MAP_WEAPON), in a gold crate once a visit
    BOOMERANG = "BOOMERANG",
    FROST = "FROST",
    TORPEDO = "TORPEDO",
    FLAMER = "FLAMER",
    MORTAR = "MORTAR",
    STORM = "STORM",
    TRACTOR = "TRACTOR",
}

-- the map whose gold crate holds each map weapon (Levels names)
MAP_WEAPON = {
    jungle = "BOOMERANG", snow = "FROST", reef = "TORPEDO", embers = "FLAMER",
    swamp = "MORTAR", sky = "STORM", moon = "TRACTOR",
}

-- How a gun fires, used by AnimatedGun:fire():
--   "single"     one bullet
--   "dual"       two parallel bullets
--   "spread"     ammo.pelletsPerShot bullets fanned out
--   "projectile" an animated Projectile (rockets, grenades, bombs)
--   "rail"       instant beam + invisible fast bullet
--   "spear"      harpoon that drags the helicopter down

-- Every gun sheet has 7 frames facing right then 7 facing left, so the
-- idle frames are the same for all of them.
--
-- newLook: the gun's new art, shown when its setting (newLook.setting,
-- Settings "weaponLook" unless said) is "new". Its sheet turns round the
-- middle of its art, `shift` px further along the barrel than the old
-- sheet's middle (the flash and back-blast make the art lopsided), so it
-- sits `shift` further out along the aim to stay in the player's hands.
-- kick: shakes the screen this much when it fires.
local function gun(def)
    def.framesIdleReloaded = 1
    def.framesIdleReloadedFlipped = 8
    def.framesIdleNotReloaded = 7
    def.framesIdleNotReloadedFlipped = 14
    def.framesNormal = def.framesNormal or {1,1,2,2,3,3,4,4,5,5,6,6,7,7}
    def.framesFlipped = def.framesFlipped or {8,8,9,9,10,10,11,11,12,12,13,13,14,14}
    local look = def.newLook
    if look then
        look.setting = look.setting or "weaponLook"
        local shift = look.shift or 0
        look.xOffset, look.yOffset = def.xOffset + shift, def.yOffset + shift
        look.xOffsetFixed, look.yOffsetFixed = def.xOffsetFixed, def.yOffsetFixed
    end
    return def
end

-- the gun's look: its image sheet (and HUD icon), how far in from the
-- sheet's edge the muzzle is, and where it's held (the new look's own
-- offsets, or nil for the gun's)
function gunLook(gun)
    local look = gun.newLook
    if look and Settings.get(look.setting) == "new" then
        return look.imgTable, look.muzzleInset, look
    end
    return gun.imgTable, 0, nil
end

-- the gun's sheet (an imagetable), how far in from its edge the muzzle
-- is, and where it's held (as gunLook). Map weapons are drawn in code.
function gunSheet(gun)
    if gun.art then return GunArt.sheet(gun.art), GunArt.MUZZLE[gun.art] or 0, nil end
    local sheet, inset, look = gunLook(gun)
    return Assets.imagetable(sheet), inset, look
end

-- the gun's picture in the HUD
function gunIcon(gun)
    if gun.art then return GunArt.icon(gun.art) end
    return Assets.image((gunLook(gun)))
end

-- the shot's new look (AMMO_TYPE newLook) when Settings "weaponLook" is new
function ammoLook(ammo)
    if ammo.newLook and Settings.get("weaponLook") == "new" then
        return ammo.newLook
    end
    return nil
end

local QUICK_FRAMES <const> = {1,2,3,4,5,6,7}
local QUICK_FRAMES_FLIPPED <const> = {8,9,10,11,12,13,14}

GUN_TYPE = {
    ABOMB = gun{
        label = "a-bomb",
        imgTable = "images/guns/abombgun",
        newLook = {imgTable = "images/guns/abombgun-new", muzzleInset = 7, shift = -14.5, kick = 3},
        xOffsetFixed = -1, yOffsetFixed = -5, xOffset = 2, yOffset = 3,
        ammo = 3,
        reloadTime = 5,
        fire = "projectile",
        sound = "launcher",
        ammoType = "ABOMB",
    },
    RPG = gun{
        label = "rpg",
        imgTable = "images/guns/bazooka",
        newLook = {imgTable = "images/guns/bazooka-new", muzzleInset = 17, shift = -4.5, kick = 1},
        xOffsetFixed = 0, yOffsetFixed = -5, xOffset = -5, yOffset = 0,
        ammo = 6,
        reloadTime = 1.5,
        fire = "projectile",
        sound = "launcher",
        ammoType = "RPG",
    },
    GRENADE = gun{
        label = "grenades",
        imgTable = "images/guns/grenadelauncher",
        newLook = {imgTable = "images/guns/grenadelauncher-new", muzzleInset = 9, shift = 4},
        xOffsetFixed = 0, yOffsetFixed = -10, xOffset = 0, yOffset = 0,
        ammo = 6,
        reloadTime = 1,
        fire = "projectile",
        sound = "launcher",
        ammoType = "GRENADE",
    },
    RAIL = gun{
        label = "rail",
        imgTable = "images/guns/railgun",
        newLook = {imgTable = "images/guns/railgun-new", muzzleInset = 9, shift = 3.5},
        xOffsetFixed = 0, yOffsetFixed = -5, xOffset = 10, yOffset = 10,
        ammo = 3,
        reloadTime = 2,
        fire = "rail",
        sound = "rail",
        ammoType = "RAIL",
    },
    SPEAR = gun{
        label = "harpoon",
        imgTable = "images/guns/speargun",
        -- Settings "harpoonLook" new: a chunkier gun with a line reel; its
        -- muzzle is this far in from the image's edge (the loaded head sticks out)
        newLook = {imgTable = "images/guns/harpoongun", muzzleInset = 8, setting = "harpoonLook"},
        xOffsetFixed = 0, yOffsetFixed = -10, xOffset = 5, yOffset = 3,
        ammo = 3,
        reloadTime = 2,
        framesNormal = QUICK_FRAMES, framesFlipped = QUICK_FRAMES_FLIPPED,
        fire = "spear",
        sound = "spear",
        ammoType = "SPEAR",
    },
    MACHINE_GUN = gun{
        label = "machine gun",
        imgTable = "images/guns/machinegun",
        newLook = {imgTable = "images/guns/machinegun-new", muzzleInset = 9, shift = 6},
        xOffsetFixed = 0, yOffsetFixed = -7, xOffset = 5, yOffset = 2,
        ammo = 0,
        infinite = true,
        reloadTime = 0.2,
        framesNormal = QUICK_FRAMES, framesFlipped = QUICK_FRAMES_FLIPPED,
        fire = "single",
        sound = "light",
        ammoType = "MACHINEGUN_BULLET",
        gatling = true,   -- with the crank out, the crank fires it (Settings "gatling")
    },
    SHOTGUN = gun{
        label = "shotgun",
        imgTable = "images/guns/shotgun",
        newLook = {imgTable = "images/guns/shotgun-new", muzzleInset = 11, shift = 4},
        xOffsetFixed = 0, yOffsetFixed = -7, xOffset = 5, yOffset = 2,
        ammo = 10,
        reloadTime = 1.5,
        framesNormal = {1,2,2,3,3,4,5,5,6,6,7}, framesFlipped = {8,9,9,10,10,11,12,12,13,13,14},
        fire = "spread",
        sound = "shotgun",
        ammoType = "SHOTGUN_BULLET",
    },
    UZI = gun{
        label = "uzis",
        imgTable = "images/guns/uzi",
        newLook = {imgTable = "images/guns/uzi-new", muzzleInset = 8, shift = 2.5},
        xOffsetFixed = 0, yOffsetFixed = -7, xOffset = 5, yOffset = 2,
        ammo = 100,
        reloadTime = 0.05,
        framesNormal = QUICK_FRAMES, framesFlipped = QUICK_FRAMES_FLIPPED,
        fire = "dual",
        sound = "light",
        ammoType = "UZI_BULLET",
    },

    -- ------------------------------------------------------ map weapons
    -- (xOffset/yOffset: their art turns about its middle, so it's pushed
    -- out along the aim by how far the grip is behind that: the gun in
    -- the hands)
    -- One per map (MAP_WEAPON), never in ordinary crates. They never run
    -- out: `ammo` refills one every `regen` seconds up to `maxAmmo`, so
    -- once found they stay with you map to map. `ammoPerShot`: used a shot
    -- (the flamethrower and tractor beam burn fuel). weapons/mapweapons.lua.

    -- Jungle: thrown out in an arc to the target and back, hitting on the
    -- way out and on the way back; two of them, caught again on return
    BOOMERANG = gun{
        label = "boomerang", art = "BOOMERANG", mapWeapon = "jungle",
        xOffsetFixed = 0, yOffsetFixed = -9, xOffset = 11.5, yOffset = 11.5,
        ammo = 2, maxAmmo = 2,
        reloadTime = 0.35,
        fire = "boomerang", sound = "light", ammoType = "BOOMERANG",
    },
    -- Snowfield: an ice ball that freezes what it hits for a moment; the
    -- next hit on a frozen helicopter does double damage
    FROST = gun{
        label = "frost cannon", art = "FROST", mapWeapon = "snow",
        xOffsetFixed = 0, yOffsetFixed = -7, xOffset = 14, yOffset = 14,
        ammo = 8, maxAmmo = 8, regen = 1.5,
        reloadTime = 0.6,
        fire = "single", sound = "rail", ammoType = "FROST",
    },
    -- Reef: a torpedo that steers itself to the nearest enemy; boats take
    -- double
    TORPEDO = gun{
        label = "torpedoes", art = "TORPEDO", mapWeapon = "reef",
        xOffsetFixed = 0, yOffsetFixed = -6, xOffset = 12, yOffset = 12,
        ammo = 4, maxAmmo = 4, regen = 3,
        reloadTime = 1.0,
        fire = "torpedo", sound = "launcher", ammoType = "TORPEDO",
    },
    -- Ember Crags: a short cone of fire, constantly, that sets things
    -- burning; fuel refills when you let go
    FLAMER = gun{
        label = "flamethrower", art = "FLAMER", mapWeapon = "embers",
        xOffsetFixed = 0, yOffsetFixed = -7, xOffset = 7, yOffset = 7,
        ammo = 100, maxAmmo = 100, regen = 1 / 12, ammoPerShot = 3,
        reloadTime = 0.1,
        framesNormal = QUICK_FRAMES, framesFlipped = QUICK_FRAMES_FLIPPED,
        fire = "flame", sound = "flame", ammoType = "FLAME",
    },
    -- Bayou: a jug of moonshine lobbed high that bursts into a burning
    -- puddle; troops and jeeps that cross it burn
    MORTAR = gun{
        label = "mortar", art = "MORTAR", mapWeapon = "swamp",
        xOffsetFixed = 0, yOffsetFixed = -8, xOffset = 7.5, yOffset = 7.5,
        ammo = 5, maxAmmo = 5, regen = 3,
        reloadTime = 1.2,
        fire = "mortar", sound = "launcher", ammoType = "MORTAR",
    },
    -- Cloud Isles: lightning to the target that jumps on to two more
    STORM = gun{
        label = "storm caller", art = "STORM", mapWeapon = "sky",
        xOffsetFixed = 0, yOffsetFixed = -8, xOffset = 11.5, yOffset = 11.5,
        ammo = 6, maxAmmo = 6, regen = 2.5,
        reloadTime = 0.8,
        fire = "storm", sound = "rail", ammoType = "STORM",
    },
    -- Moon: hold it on a helicopter to drag it down; on the ground it's
    -- wrecked. Bosses resist (they just take damage)
    TRACTOR = gun{
        label = "tractor beam", art = "TRACTOR", mapWeapon = "moon",
        xOffsetFixed = 0, yOffsetFixed = -7, xOffset = 12.5, yOffset = 12.5,
        ammo = 100, maxAmmo = 100, regen = 1 / 8, ammoPerShot = 1,
        reloadTime = 1 / 15,
        framesNormal = QUICK_FRAMES, framesFlipped = QUICK_FRAMES_FLIPPED,
        fire = "beam", sound = "beam", ammoType = "TRACTOR",
    },
}

-- The gatling bolted to a hijacked car (Game:updateGun, Settings
-- "carGatling"): the only gun while you drive, never runs dry, and sprays
-- rounds out at a huge rate, several a frame. Not one of the guns you find
-- (it's not in GUN_TYPE), so it never turns up in crates.
VEHICLE_GATLING = gun{
    label = "gatling",
    imgTable = "images/guns/machinegun",
    newLook = {imgTable = "images/guns/machinegun-new", muzzleInset = 9, shift = 6},
    xOffsetFixed = 0, yOffsetFixed = -7, xOffset = 5, yOffset = 2,
    ammo = 0,
    infinite = true,
    reloadTime = 1 / 60,
    framesNormal = QUICK_FRAMES, framesFlipped = QUICK_FRAMES_FLIPPED,
    fire = "single",
    sound = "light",
    ammoType = "MACHINEGUN_BULLET",
    spray = 6,                -- degrees either way each round strays
    vehicleOnly = true,
}

-- The minigun in a hotwired chopper's door (Settings "chopperMinigun"): the
-- only gun while you fly it, infinite, spraying (Game:updateGun).
CHOPPER_MINIGUN = gun{
    label = "minigun",
    imgTable = "images/guns/machinegun",
    newLook = {imgTable = "images/guns/machinegun-new", muzzleInset = 9, shift = 6},
    xOffsetFixed = 0, yOffsetFixed = -7, xOffset = 5, yOffset = 2,
    ammo = 0,
    infinite = true,
    reloadTime = 1 / 60,
    framesNormal = QUICK_FRAMES, framesFlipped = QUICK_FRAMES_FLIPPED,
    fire = "single",
    sound = "light",
    ammoType = "MACHINEGUN_BULLET",
    spray = 4,
    vehicleOnly = true,
}

-- Ammo definitions are shared, read-only data: never modify them at runtime.
-- Shots spawn at the gun's muzzle; projectiles are placed just ahead of it
-- using their own image size.
--
-- newLook (Settings "weaponLook" new; tools/weapon_art.py): projectiles'
-- art drawn already turned, `headings` of them (x `flickers` frames, each
-- shown `flickerEvery` game frames), or for a grenade `tumble` turned frames
-- and the same lit up; `wobble` degrees of sway; it starts `ahead` px past
-- the muzzle; a `collide` px square hits; a Trail puff of kind `trail`
-- every `trailEvery` frames, `back` px behind its middle. Bullets' `tracer`:
-- a streak `length` px long (`core`: its head's size).
AMMO_TYPE = {
    ABOMB = {
        blastSize = 40,   -- explosion radius when it hits
        terrainRadius = 55,   -- flattens scenery this close
        imgTable = Assets.imagetable("images/guns/abomb"),
        damage = 100,
        frames = {1,1,2,2,3,3,4,4,5,5,6,6},
        -- fat, with box fins, wobbling as it flies; its nose light blinks
        newLook = {imgTable = Assets.imagetable("images/guns/abomb-new"), headings = 72, flickers = 2,
            flickerEvery = 4, wobble = 9, ahead = 6, collide = 18, trail = "exhaust", trailEvery = 3, back = 12},
        physics = "lob",       -- a heavy, slow arc
        speed = 8,             -- enough to reach a hovering helicopter off to the side
        gravity = 0.13,
        trail = true,
    },
    GRENADE = {
        blastSize = 14,   -- explosion radius when it hits
        imgTable = Assets.imagetable("images/guns/grenade"),
        damage = 25,
        frames = {3,3,4,4,5,5,6,6},   -- tumbling
        -- tumbles end over end as fast as it's flying, and flashes as the
        -- fuse runs out; a fizz of sparks behind it
        newLook = {imgTable = Assets.imagetable("images/guns/grenade-new"), tumble = 16, ahead = 4, collide = 9,
            trail = "spark", trailEvery = 3, back = 0},
        physics = "bounce",    -- arcs, bounces off the ground, then the fuse runs out
        speed = 12,            -- enough to reach a hovering helicopter off to the side
        gravity = 0.32,
        bounces = 2,
        restitution = 0.45,    -- bounce height kept
        friction = 0.7,        -- sideways speed kept on each bounce
        fuseFrames = 75,
    },
    RPG = {
        blastSize = 16,   -- explosion radius when it hits
        terrainRadius = 26,
        imgTable = Assets.imagetable("images/guns/rocket"),
        damage = 33,
        frames = {1,1,2,2,3,3,4,4,5,5,6,6},
        -- an exhaust flame that flickers, and puffs of smoke behind
        newLook = {imgTable = Assets.imagetable("images/guns/rocket-new"), headings = 72, flickers = 3,
            ahead = 6, collide = 18, trail = "exhaust", trailEvery = 2, back = 12},
        physics = "rocket",    -- launches slowly, then accelerates
        startSpeed = 2.5,
        accel = 0.7,
        maxSpeed = 13,
        wobble = 1.5,          -- degrees of weave
        trail = true,
    },
    -- tracer: the new look's streak (Settings "weaponLook"; core: its head)
    MACHINEGUN_BULLET = {
        tracer = {length = 9},
        damage = 2,
        speed = 7,
        isPlayerShooting = true,
    },
    MINIGUN_BULLET = {
        damage = 5,
        speed = 2,
        isPlayerShooting = false,
    },
    SHOTGUN_BULLET = {
        tracer = {length = 4, core = 2},
        damage = 4,
        speed = 5,
        pelletsPerShot = 12,
        isPlayerShooting = true,
    },
    UZI_BULLET = {
        tracer = {length = 6},
        damage = 8,   -- (one barrel a shot, taking turns: the same as both at 4)
        speed = 7,
        isPlayerShooting = true,
    },
    SPEAR = {
        image = Assets.image("images/guns/spear"),
        damage = 100,
        speed = 8,
    },
    -- instant: traces a line from the barrel (ammo/railshot.lua)
    RAIL = {
        damage = 55,
        freezeFrames = 9,   -- stuns the helicopter for 0.3 s
    },

    -- the map weapons' (weapons/mapweapons.lua)
    BOOMERANG = {
        damage = 30,            -- each pass: out, and back
        speed = 7,
        reach = {120, 300},     -- how far out it goes (to the target, within these)
        isPlayerShooting = true,
    },
    FROST = {
        damage = 15,
        speed = 6,
        width = 8, height = 8,
        shotArt = "FROST",      -- its picture: GunArt.shot
        freezeFrames = 40,      -- frozen 1.3 s
        chill = true,           -- and the next hit does double
        isPlayerShooting = true,
    },
    TORPEDO = {
        damage = 45,
        boatDamage = 2,         -- times this against boats
        startSpeed = 2, accel = 0.35, maxSpeed = 8,
        turn = 6,               -- degrees a frame it can steer
        blastSize = 12,
        splash = {radius = 24, damage = 15},
        isPlayerShooting = true,
    },
    FLAME = {
        damage = 6,             -- each tick (every 0.1 s held), to all in the cone
        range = 100, cone = 18, -- px long, degrees either side
        burnFrames = 90,
        isPlayerShooting = true,
    },
    MORTAR = {
        damage = 30,
        speed = 9,
        gravity = 0.3,          -- (lobbed: the gun aims the arc)
        blastSize = 12,
        splash = {radius = 28, damage = 15},
        poolFrames = 120, poolWidth = 54,   -- the burning puddle
        burnFrames = 75,
        isPlayerShooting = true,
    },
    STORM = {
        damage = 25,
        range = 260,            -- to the first
        chain = 3,              -- enemies in all
        chainRange = 120,       -- each jump
        isPlayerShooting = true,
    },
    TRACTOR = {
        range = 260,
        pull = 1.4,             -- px a frame down
        bossDamage = 1,         -- a tick, to what won't come down
        isPlayerShooting = true,
    },
}
