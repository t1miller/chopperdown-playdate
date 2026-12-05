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
local function gun(def)
    def.framesIdleReloaded = 1
    def.framesIdleReloadedFlipped = 8
    def.framesIdleNotReloaded = 7
    def.framesIdleNotReloadedFlipped = 14
    def.framesNormal = def.framesNormal or {1,1,2,2,3,3,4,4,5,5,6,6,7,7}
    def.framesFlipped = def.framesFlipped or {8,8,9,9,10,10,11,11,12,12,13,13,14,14}
    return def
end

local QUICK_FRAMES <const> = {1,2,3,4,5,6,7}
local QUICK_FRAMES_FLIPPED <const> = {8,9,10,11,12,13,14}

GUN_TYPE = {
    ABOMB = gun{
        label = "a-bomb",
        imgTable = "images/guns/abombgun",
        xOffsetFixed = -1, yOffsetFixed = -5, xOffset = 2, yOffset = 3,
        ammo = 3,
        reloadTime = 5,
        fire = "projectile",
        sound = "launcher",
        ammoType = "ABOMB",
        manualAim = true, chargeable = true,
    },
    RPG = gun{
        label = "rpg",
        imgTable = "images/guns/bazooka",
        xOffsetFixed = 0, yOffsetFixed = -5, xOffset = -5, yOffset = 0,
        ammo = 6,
        reloadTime = 1.5,
        fire = "projectile",
        sound = "launcher",
        ammoType = "RPG",
        manualAim = true,
    },
    GRENADE = gun{
        label = "grenades",
        imgTable = "images/guns/grenadelauncher",
        xOffsetFixed = 0, yOffsetFixed = -10, xOffset = 0, yOffset = 0,
        ammo = 6,
        reloadTime = 1,
        fire = "projectile",
        sound = "launcher",
        ammoType = "GRENADE",
        manualAim = true,
    },
    RAIL = gun{
        label = "rail",
        imgTable = "images/guns/railgun",
        xOffsetFixed = 0, yOffsetFixed = -5, xOffset = 10, yOffset = 10,
        ammo = 3,
        reloadTime = 2,
        fire = "rail",
        sound = "rail",
        ammoType = "RAIL",
        manualAim = true, chargeable = true,
    },
    SPEAR = gun{
        label = "harpoon",
        imgTable = "images/guns/speargun",
        xOffsetFixed = 0, yOffsetFixed = -10, xOffset = 5, yOffset = 3,
        ammo = 3,
        reloadTime = 2,
        framesNormal = QUICK_FRAMES, framesFlipped = QUICK_FRAMES_FLIPPED,
        fire = "spear",
        sound = "spear",
        ammoType = "SPEAR",
        manualAim = true,
    },
    MACHINE_GUN = gun{
        label = "machine gun",
        imgTable = "images/guns/machinegun",
        xOffsetFixed = 0, yOffsetFixed = -7, xOffset = 5, yOffset = 2,
        ammo = 0,
        infinite = true,
        reloadTime = 0.2,
        framesNormal = QUICK_FRAMES, framesFlipped = QUICK_FRAMES_FLIPPED,
        fire = "single",
        sound = "light",
        ammoType = "MACHINEGUN_BULLET",
    },
    SHOTGUN = gun{
        label = "shotgun",
        imgTable = "images/guns/shotgun",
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
        xOffsetFixed = 0, yOffsetFixed = -7, xOffset = 5, yOffset = 2,
        ammo = 100,
        reloadTime = 0.05,
        framesNormal = QUICK_FRAMES, framesFlipped = QUICK_FRAMES_FLIPPED,
        fire = "dual",
        sound = "light",
        ammoType = "UZI_BULLET",
    },
}

-- Ammo definitions are shared, read-only data: never modify them at runtime.
-- Shots spawn at the gun's muzzle; projectiles are placed just ahead of it
-- using their own image size.
AMMO_TYPE = {
    ABOMB = {
        blastSize = 40,   -- explosion radius when it hits
        terrainRadius = 55,   -- flattens scenery this close
        imgTable = Assets.imagetable("images/guns/abomb"),
        damage = 100,
        frames = {1,1,2,2,3,3,4,4,5,5,6,6},
        useCollideRect = true,
        easingFunctionFrameDuration = 50,
        easingFunctionStartValue = 0,
        easingFunctionEndValue = 2,
        easingFunctionType = playdate.easingFunctions.inSine,
    },
    GRENADE = {
        blastSize = 14,   -- explosion radius when it hits
        imgTable = Assets.imagetable("images/guns/grenade"),
        damage = 25,
        frames = {
            3,3,3,3,4,4,4,4,5,5,5,5,6,6,6,6,
            1,1,1,2,2,2,1,1,1,1,
            3,3,4,4,5,5,6,6,3,3,4,4,5,5,6,6,3,3,4,4,5,5,6,6,3,3,4,4,5,5,6,6,
            3,3,4,4,5,5,6,6,3,3,4,4,5,5,6,6,3,3,4,4,5,5,6,6,3,3,4,4,5,5,6,6,
            3,3,4,4,5,5,6,6,3,3,4,4,5,5,6,6,3,3,4,4,5,5,6,6,3,3,4,4,5,5,6,6,
        },
        useCollideRect = true,
        easingFunctionFrameDuration = 40,
        easingFunctionStartValue = 0,
        easingFunctionEndValue = 40,
        easingFunctionType = playdate.easingFunctions.inCubic,
    },
    RPG = {
        blastSize = 16,   -- explosion radius when it hits
        terrainRadius = 26,
        imgTable = Assets.imagetable("images/guns/rocket"),
        damage = 33,
        frames = {1,1,2,2,3,3,4,4,5,5,6,6},
        useCollideRect = true,
        easingFunctionFrameDuration = 50,
        easingFunctionStartValue = 3,
        easingFunctionEndValue = 30,
        easingFunctionType = playdate.easingFunctions.linear,
    },
    MACHINEGUN_BULLET = {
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
        damage = 4,
        speed = 5,
        pelletsPerShot = 12,
        isPlayerShooting = true,
    },
    UZI_BULLET = {
        damage = 4,
        speed = 7,
        isPlayerShooting = true,
    },
    SPEAR = {
        image = Assets.image("images/guns/spear"),
        damage = 100,
        speed = 8,
    },
    RAIL = {
        PROJECTILE = {
            imgTable = Assets.imagetable("images/guns/rail"),
            damage = 55,
            frames = {1,1,2,2},
            useCollideRect = false,
            timeToKill = 0.5,
            easingFunctionFrameDuration = 6,
            easingFunctionStartValue = 0,
            easingFunctionEndValue = 0,
            easingFunctionType = playdate.easingFunctions.inQuint,
        },
        BULLET = {
            damage = 55,
            speed = 100,
            width = 8,
            height = 8,
            color = gfx.kColorWhite,
            isPlayerShooting = true,
            freezeFrames = 9,   -- stuns the helicopter for 0.3 s
        },
    },
}
