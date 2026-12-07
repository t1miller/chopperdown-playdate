-- Decides what the round throws at the player: waves, how many
-- helicopters at once, which kinds and attack patterns, bosses and the sky.
-- Pure Lua (uses an Rng passed in), so it can be unit tested.

Director = {}
Director.__index = Director

Director.KILLS_PER_WAVE = 5
Director.BOSS_EVERY = 5           -- waves
Director.SKIES = {"clear", "rain"}
Director.LEVELS = {"jungle", "snow", "reef", "embers", "swamp", "sky", "moon"}   -- in rotation order (Levels.<name>)
Director.WAVES_PER_LEVEL = 2

-- attack patterns and the wave they first appear in
Director.PATTERNS = {
    {name = "hover", wave = 1},
    {name = "strafe", wave = 2},
    {name = "sniper", wave = 3},
    {name = "bomber", wave = 4},
}

function Director.new(rng)
    return setmetatable({rng = rng, wave = 1, kills = 0, waveKills = 0}, Director)
end

function Director:isBossWave()
    return self.wave % Director.BOSS_EVERY == 0
end

-- helicopters allowed in the air at once
function Director:maxHelicopters()
    if self:isBossWave() then return 1 end
    return self.wave >= 3 and 2 or 1
end

function Director:patternsUnlocked()
    local list = {}
    for _, p in ipairs(Director.PATTERNS) do
        if self.wave >= p.wave then list[#list + 1] = p.name end
    end
    return list
end

-- What to spawn next: {kind, pattern} ("boss" on boss waves).
function Director:nextHelicopter()
    if self:isBossWave() then
        return {kind = "boss", pattern = "boss"}
    end
    -- from wave 4, now and then a Hind: the rocket gunship, with its own attack
    if self.wave >= 4 and self.rng:chance(0.2) then return {kind = "hind", pattern = "rockets"} end
    -- from wave 3, now and then a swarm of three drones
    if self.wave >= 3 and self.rng:chance(0.15) then return {kind = "drone", pattern = "swarm"} end
    local kind = (self.wave >= 3 and self.rng:chance(0.4)) and "scout" or "gunship"
    return {kind = kind, pattern = self.rng:pick(self:patternsUnlocked())}
end

-- Counts a helicopter kill. Returns true when it starts a new wave.
-- A boss wave ends when the boss goes down.
function Director:onKill(kind)
    self.kills += 1
    self.waveKills += 1
    local waveOver
    if self:isBossWave() then
        waveOver = kind == "boss"
    else
        waveOver = self.waveKills >= Director.KILLS_PER_WAVE
    end
    if waveOver then
        self.wave += 1
        self.waveKills = 0
        return true
    end
    return false
end

-- the sky for the current wave: clear, rain, clear, ... (a level
-- can have its own list of weathers)
function Director:sky(skies)
    skies = skies or Director.SKIES
    return skies[(self.wave - 1) % #skies + 1]
end

-- the level for the current wave: each one lasts WAVES_PER_LEVEL waves
function Director:level()
    local n = (self.wave - 1) // Director.WAVES_PER_LEVEL
    return Director.LEVELS[n % #Director.LEVELS + 1]
end
