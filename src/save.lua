-- Persistent settings and high score, stored with playdate.datastore.

local DEFAULTS <const> = {
    highScore = 0,       -- most helicopters downed (before scoring existed)
    bestScore = 0,       -- most points
    soundOn = false,     -- sound effects (off by default; turn on in the system menu)
}

Save = {}

local data = playdate.datastore.read() or {}
for key, value in pairs(DEFAULTS) do
    if data[key] == nil then
        data[key] = value
    end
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
