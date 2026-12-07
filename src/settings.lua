-- Experiments: features and tuning values that can be switched on and off
-- from the debug panel and are saved between launches. Every crank feature
-- falls back to the old behavior when the crank is docked.
--
-- Adding one: add an entry to Settings.DEFS (key, label, choices, default)
-- and read it with Settings.get(key). The debug panel builds its rows from
-- this list; {section = "..."} entries are its headers. Labels starting
-- with two spaces tune the feature above them.

Settings = {}

Settings.DEFS = {
    {section = "CRANK SETTINGS (saved)"},
    {key = "gatling", label = "Gatling machine gun", choices = {"off", "crank", "crank+B"}, default = "crank"},
    {key = "gatlingDegreesPerShot", label = "  crank deg per shot", choices = {30, 45, 60, 90}, default = 45},
    {key = "gatlingOverheat", label = "  overheats above", choices = {20, 30, 45, "never"}, default = 30,
        unit = " deg/f"},

    {key = "rocketSteer", label = "Steer rockets", choices = {"off", "rpg", "all"}, default = "rpg"},
    {key = "steerRate", label = "  turn rate", choices = {2, 4, 6, 10}, default = 4, unit = " deg/f"},

    {key = "tug", label = "Harpoon tug-of-war", choices = {"off", "on"}, default = "on"},
    {key = "tugStrength", label = "  heli strength", choices = {"weak", "normal", "strong"}, default = "normal"},

    {key = "dig", label = "Dig in (down+crank back)", choices = {"off", "on"}, default = "on"},
    {key = "digDepth", label = "  depth", choices = {4, 8, 12}, default = 8, unit = " px"},
    {key = "digDamage", label = "  damage taken dug in", choices = {0.25, 0.5, 0.75}, default = 0.5, percent = true},

    {key = "jeepRide", label = "Ride the wrecked jeep", choices = {"off", "on"}, default = "on"},
    {key = "jeepSpeed", label = "  top speed", choices = {3, 5, 7}, default = 5, unit = " px/f"},

    {key = "siren", label = "Air-raid siren crate", choices = {"off", "on"}, default = "on"},
    {key = "sirenSeconds", label = "  crank to call strike", choices = {2, 3, 5}, default = 3, unit = " s"},

    {key = "crateSteer", label = "Steer crate chutes", choices = {"off", "on"}, default = "on"},
    {key = "crateSteerStrength", label = "  steer strength", choices = {0.05, 0.1, 0.2}, default = 0.1,
        unit = " px/deg"},

    {key = "flashlight", label = "Night flashlight", choices = {"off", "damage", "dark"}, default = "damage"},
    {key = "unlitDamage", label = "  unlit damage", choices = {0, 0.25, 0.5}, default = 0.25, percent = true},
    {key = "flashlightCone", label = "  cone half-angle", choices = {12, 20, 30}, default = 20, unit = " deg"},

    {key = "hotwire", label = "Hotwire wrecks", choices = {"off", "boss", "any"}, default = "any"},
    {key = "hotwireSeconds", label = "  flight time", choices = {6, 10, 15}, default = 10, unit = " s"},

    {section = "VISIBILITY (saved)"},
    -- the helicopter art is outlines only: fill the body in, edge it in white
    {key = "heliFill", label = "Helicopter body", choices = {"see-through", "white", "shaded"}, default = "white"},
    {key = "heliEdge", label = "  white edge", choices = {"off", "on"}, default = "on"},
    {key = "playerOutline", label = "Player outline", choices = {"off", "black", "black+white"},
        default = "black+white"},
    {key = "bullets", label = "Bullets", choices = {"classic", "outlined", "big"}, default = "outlined"},
    {key = "enemyShots", label = "  enemy shots", choices = {"square", "round"}, default = "round"},

    {section = "HELICOPTERS (saved)"},
    -- hovering gunships: how long they stay over you, and what they do then
    {key = "heliHover", label = "Hover time", choices = {1, 2, 3, 4}, default = 3, unit = "x"},
    {key = "heliLeave", label = "  then", choices = {"fly off", "swing over"}, default = "swing over"},

    {section = "VEHICLES (saved)"},
    -- riding a hijacked jeep, snow track, sub or helicopter
    {key = "vehicleGun", label = "Gun damage riding", choices = {1, 1.5, 2, 3}, default = 1.5, unit = "x"},
    {key = "vehicleArmor", label = "Armour riding (less dmg)", choices = {0, 0.15, 0.25, 0.5}, default = 0.25,
        percent = true},
    -- driving a hijacked car, B sprays a gatling (infinite, your only gun)
    {key = "carGatling", label = "Car gatling (B fires)", choices = {"on", "off"}, default = "on"},
    {key = "carGatlingRate", label = "  rounds a frame", choices = {1, 2, 3, 4}, default = 2},

    {section = "MOVES (saved)"},
    {key = "airDuck", label = "Duck in the air (down)", choices = {"off", "on", "fast fall"}, default = "on"},

    {section = "WEAPONS (saved)"},
    -- new art for every gun but the harpoon, its shots and how they fly
    -- (tools/weapon_art.py); classic is the old art
    {key = "weaponLook", label = "Guns and shots", choices = {"new", "classic"}, default = "new"},

    {section = "HARPOON (saved)"},
    {key = "harpoonLook", label = "Harpoon gun and rope", choices = {"new", "classic"}, default = "new"},
    {key = "harpoonAim", label = "Harpoon aimer", choices = {"lock-on", "dashes"}, default = "lock-on"},

    {section = "MAPS (saved)"},
    -- the jungle's toucans: drawn in code (map/toucanart), or the original sheet
    {key = "toucanLook", label = "Toucans", choices = {"new", "classic"}, default = "new"},

    {section = "CREATURES' BAND (saved)"},
    -- each map's own band and cave (map/bands); off: the legends everywhere
    {key = "bandPerMap", label = "A band for each map", choices = {"on", "off"}, default = "on"},
    -- by map: the map's own songs (Level.songs), taking turns; by wave: every
    -- song in turn; or one song all the time
    {key = "bandSong", label = "Band song", choices = {"by map", "by wave", "hava nagila", "sumer", "hidden past", "agincourt", "mountain king", "skaters waltz", "jingle bells", "tico tico", "day o", "elephant", "drunken sailor", "sailors hornpipe", "aquarium", "scotland the brave", "bald mountain", "danse macabre", "saints", "turkey in the straw", "cotton eye joe", "bumblebee", "valkyries", "morning mood", "clair de lune", "zarathustra", "hey diddle diddle"},
        default = "by map"},
    {key = "songWaves", label = "  by wave: switch every", choices = {1, 2, 3, 5}, default = 2, unit = " waves"},
    {key = "bandGap", label = "Time between creatures", choices = {2, 5, 10, 20, 40}, default = 5, unit = " s"},
    {key = "bandSpeed", label = "Creatures walk and climb", choices = {1, 1.5, 2, 3}, default = 2, unit = "x"},
}

local byKey = {}
for _, def in ipairs(Settings.DEFS) do
    if def.key then byKey[def.key] = def end
end

local values = {}

local function load()
    local saved = Save.get("settings") or {}
    values = {}
    for _, def in pairs(byKey) do
        local v = saved[def.key]
        -- only keep saved values that are still one of the choices
        local valid = false
        for _, c in ipairs(def.choices) do
            if c == v then valid = true end
        end
        values[def.key] = valid and v or def.default
    end
end

function Settings.get(key)
    local def = byKey[key]
    assert(def, "unknown setting " .. tostring(key))
    return values[key]
end

-- true unless the setting is "off" (for the on/off and mode settings)
function Settings.on(key)
    return Settings.get(key) ~= "off"
end

function Settings.set(key, value)
    assert(byKey[key], "unknown setting " .. tostring(key))
    values[key] = value
    Save.set("settings", table.shallowcopy(values))
end

-- back to the defaults (tests; "Reset save data" clears them too)
function Settings.reset()
    for _, def in pairs(byKey) do values[def.key] = def.default end
    Save.set("settings", nil)
end

function Settings.reload()
    load()
end

-- how a value shows in the debug panel: 0.25 -> "25%", 30 -> "30 deg/f"
function Settings.format(def, value)
    if type(value) ~= "number" then return tostring(value) end
    if def.percent then return math.floor(value * 100 + 0.5) .. "%" end
    return tostring(value) .. (def.unit or "")
end

load()
