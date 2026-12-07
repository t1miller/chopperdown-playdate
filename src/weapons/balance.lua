import 'gun_ammo_types'
import 'settings'

-- The weapons' numbers (Settings "weaponBalance"): "new" or "classic".
--
-- Classic, measured: the machine gun did 10 damage a second (40 s to bring
-- down a late helicopter), the uzis 320 (everything else was pointless),
-- the RPG 22 (weaker than grenades), and explosions only hurt what they
-- hit directly. New: every gun has a job, and blasts hurt what's round
-- them.
--
--              damage/s    its job
--   machine gun   20       the fallback that doesn't drag
--   uzis         100       a short burst that shreds
--   shotgun       60       close up (pellets lose punch with range)
--   grenades      35 +     clears troops and jeeps (blast)
--   rpg           50 +     heavy single hits (blast)
--   rail          37 +     stuns, and goes through everything in a line
--   harpoon       kills a gunship or scout outright; 150 to Hinds and bosses
--   a-bomb               the panic button: a huge blast
--
-- Applied to GUN_TYPE / AMMO_TYPE in place, so guns picked up afterwards
-- get them (one already in your hands keeps its ammo and fire rate).

Balance = {}

local NONE <const> = "none"   -- (a field to clear)

-- [kind][name] = {field = value}: the new numbers
local NEW <const> = {
    gun = {
        MACHINE_GUN = {reloadTime = 0.15},
        UZI = {reloadTime = 0.08, ammo = 120},
        SHOTGUN = {reloadTime = 1.0, ammo = 12},
        GRENADE = {ammo = 8},
        RPG = {reloadTime = 1.2},
        RAIL = {ammo = 4, reloadTime = 1.5},
    },
    ammo = {
        MACHINEGUN_BULLET = {damage = 3},
        UZI_BULLET = {damage = 8},
        -- pellets hit full for 8 frames, then lose punch to 40% by frame 20
        SHOTGUN_BULLET = {damage = 6, pelletsPerShot = 10, falloff = {from = 8, to = 20, least = 0.4}},
        GRENADE = {damage = 35, blastSize = 18, splash = {radius = 40, damage = 20}},
        RPG = {damage = 60, blastSize = 20, splash = {radius = 36, damage = 25}},
        RAIL = {pierce = true},
        SPEAR = {toughDamage = 150},
        ABOMB = {splash = {radius = 90, damage = 60}},
    },
}

-- the classic values of every field NEW changes (read once, at load)
local CLASSIC = {gun = {}, ammo = {}}
for kind, list in pairs(NEW) do
    local defs = kind == "gun" and GUN_TYPE or AMMO_TYPE
    for name, fields in pairs(list) do
        CLASSIC[kind][name] = {}
        for field in pairs(fields) do
            local v = defs[name][field]
            if v == nil then v = NONE end
            CLASSIC[kind][name][field] = v
        end
    end
end

Balance.mode = "classic"

-- mode: "new" or "classic"
function Balance.apply(mode)
    local source = mode == "new" and NEW or CLASSIC
    for kind, list in pairs(source) do
        local defs = kind == "gun" and GUN_TYPE or AMMO_TYPE
        for name, fields in pairs(list) do
            for field, v in pairs(fields) do
                if v == NONE then v = nil end
                defs[name][field] = v
            end
        end
    end
    Balance.mode = mode
end

function Balance.isNew()
    return Balance.mode == "new"
end

-- (for tests and the README: a gun's damage a second if every shot hits)
function Balance.dps(name)
    local gun = GUN_TYPE[name]
    local ammo = AMMO_TYPE[gun.ammoType]
    local perShot = ammo.damage * (ammo.pelletsPerShot or 1)
    return perShot / gun.reloadTime
end

Balance.apply(Settings.get("weaponBalance"))
