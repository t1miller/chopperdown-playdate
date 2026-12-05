-- Persistent settings and high score, stored with playdate.datastore.

local DEFAULTS <const> = {
    highScore = 0,
    soundEnabled = true,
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

-- Records a score; returns true when it is a new best.
function Save.submitScore(score)
    if score > data.highScore then
        Save.set("highScore", score)
        return true
    end
    return false
end
