-- The garbage collector's settings (Settings "PERFORMANCE"), and a guard
-- that keeps memory from piling up.
--
-- The Playdate collects garbage in the time left over each frame, plus
-- Settings "gcTime" ms. When the game uses the whole frame (heavy fights on
-- the device) that's not enough: memory climbs, and when it runs out the
-- collector stops the game for a full collection, seconds on the device,
-- then it can crash. So above Settings "gcCap" the guard does extra
-- collecting every frame, up to GUARD_MS, until memory is back under it.

GC = {}

local GUARD_MS <const> = 4      -- the most it spends a frame
local elapsed <const> = playdate.getElapsedTime

function GC.apply()
    local get = Settings.get
    if playdate.setMinimumGCTime then playdate.setMinimumGCTime(get("gcTime")) end
    if playdate.setGCScaling then playdate.setGCScaling(get("gcScaling"), get("gcScaling") + 0.25) end
    -- generational: short-lived garbage (bullets, collision results) is
    -- cleared in quick young collections instead of whole sweeps
    collectgarbage(get("gcMode"))
end

GC.guardSteps = 0   -- (tests and the perf log: frames it worked)

-- each frame (Game.frame)
function GC.guard()
    local cap = Settings.get("gcCap")
    if cap == "off" or collectgarbage("count") < cap * 1024 then return end
    GC.guardSteps += 1
    local start = elapsed()
    repeat
        if collectgarbage("step", 16) then break end   -- (true: a cycle finished)
    until collectgarbage("count") < cap * 1024 or (elapsed() - start) * 1000 > GUARD_MS
end
