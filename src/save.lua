-- Persistent settings and high score, stored with playdate.datastore.

local DEFAULTS <const> = {
    bestScore = 0,       -- most points
    soundOn = false,     -- sound effects (off by default; turn on in the system menu)
}

Save = {}

-- Settings older versions saved that nothing reads any more. They're
-- deleted the first time a new version loads the save, so updates don't
-- leave clutter behind.
local LEGACY_KEYS <const> = {
    "soundEnabled",   -- replaced by soundOn (sound now defaults to off)
    "highScore",      -- kills-based best, replaced by bestScore
}

local data = playdate.datastore.read() or {}
local cleaned = false
for _, key in ipairs(LEGACY_KEYS) do
    if data[key] ~= nil then
        data[key] = nil
        cleaned = true
    end
end
for key, value in pairs(DEFAULTS) do
    if data[key] == nil then
        data[key] = value
    end
end
if cleaned then
    playdate.datastore.write(data)
end

function Save.get(key)
    return data[key]
end

function Save.set(key, value)
    if data[key] ~= value then
        data[key] = value
        playdate.datastore.write(data)
    end
end

-- Back to a fresh save: defaults only (the debug panel's "Reset save data").
function Save.reset()
    data = {}
    for key, value in pairs(DEFAULTS) do data[key] = value end
    playdate.datastore.write(data)
end

-- Records a score under `key` (default "bestScore"); returns true when it
-- is a new best.
function Save.submitScore(score, key)
    key = key or "bestScore"
    if score > (data[key] or 0) then
        Save.set(key, score)
        return true
    end
    return false
end
