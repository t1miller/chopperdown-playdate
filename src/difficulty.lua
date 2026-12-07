-- How tough each helicopter is. `level` is how many have been destroyed
-- so far, so every kill makes the next one a little harder. Pure data: no
-- Playdate APIs, so it can be unit tested with plain Lua.

local min <const>, max <const> = math.min, math.max

Difficulty = {}

function Difficulty.forLevel(level)
    return {
        health = min(100 + level * 20, 400),          -- hit points
        fireIntervalMS = max(500 - level * 30, 180),  -- time between minigun shots
        bulletSpeed = min(2 + level * 0.2, 4.5),      -- pixels per frame
        hoverMS = min(2000 + level * 100, 5000),      -- time over the player: longer on later waves
    }
end
