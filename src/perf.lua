-- The performance logger: times every frame, and each part of it, to find
-- what drops the game below 30 fps.
--
-- Each frame Game.frame calls Perf.beginFrame, the game marks the end of
-- each part with Perf.lap("name") (the player, helicopters, sprite
-- drawing...), and Perf.endFrame wraps it up. A frame that runs over its
-- budget (Perf.BUDGET_MS: 33 ms at 30 fps), or comes more than SLOW_GAP_MS
-- after the last one, is a slow frame: it's kept (the last MAX_SLOW of
-- them) with what took the time, how many sprites of each kind were about,
-- the memory, and where in the game it happened. Running totals cover
-- every frame.
--
-- The log is saved to the Playdate's data folder as perflog.json (Data/
-- <bundleID>/ on the device: tools/perflog.sh copies it off and sums it
-- up) when the system menu opens, at game over, and from the debug panel's
-- PERF tab. Debug.perfGraph shows the last frames as a graph on screen.

local gfx <const> = playdate.graphics
local elapsed <const> = playdate.getElapsedTime
local nowMS <const> = playdate.getCurrentTimeMilliseconds

Perf = {}

Perf.BUDGET_MS = 1000 / 30         -- one frame at 30 fps
local SLOW_GAP_MS <const> = 40      -- (the time between frames, with the system's own work)
local MAX_SLOW <const> = 60         -- slow frames kept
local HISTORY <const> = 100         -- frames in the graph
local TOP_KINDS <const> = 6         -- sprite kinds listed for a slow frame

Perf.enabled = true

local frame = nil                   -- this frame: {start, last, sections = {name = ms}}
local lastFrameMS = nil
local history = {}                  -- the last HISTORY frames' work (ms), oldest first
---@type table
local log = {}                      -- (filled in by Perf.reset)

function Perf.reset()
    log = {
        started = playdate.getSecondsSinceEpoch(),
        frames = 0,                 -- frames timed
        slowFrames = 0,             -- over budget (work) or a long gap
        overBudget = 0,             -- the game's own work over budget
        worstMS = 0,
        totalWorkMS = 0,
        sectionTotals = {},         -- name -> ms over all frames
        sectionWorst = {},          -- name -> the worst single frame
        slow = {},                  -- the last MAX_SLOW slow frames
    }
    history = {}
end
Perf.reset()

-- the frame starts (Game.frame)
function Perf.beginFrame()
    if not Perf.enabled or (Debug and Debug.perfLogging == false) then return end
    local t = elapsed()
    frame = {start = t, last = t, sections = {}, memBefore = collectgarbage("count")}
end

-- the part of the frame since the last lap (or the start) was `name`
function Perf.lap(name)
    if not frame then return end
    local t = elapsed()
    frame.sections[name] = (frame.sections[name] or 0) + (t - frame.last) * 1000
    frame.last = t
end

-- the most numerous kinds of sprite, "Bullet 34, Smoke 12, ..."
local function topKinds()
    local counts = {}
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        local cls = s.class   -- (the class, not the sprite's own type: s.className is "Sprite")
        local name = cls and cls.className or "sprite"
        if name == "Object" or name == "Sprite" or name == "sprite" then
            name = s.tag and tostring(s.tag) or "sprite"   -- plain sprites: the walls, by their tag
        end
        counts[name] = (counts[name] or 0) + 1
    end
    local list = {}
    for name, n in pairs(counts) do list[#list + 1] = {name, n} end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    local parts = {}
    for i = 1, math.min(TOP_KINDS, #list) do parts[i] = list[i][1] .. " " .. list[i][2] end
    return table.concat(parts, ", ")
end

-- the frame is done (Game.frame). where: what's going on (level, wave)
function Perf.endFrame(where)
    if not frame then return end
    local t = elapsed()
    local workMS = (t - frame.start) * 1000
    local now = nowMS()
    local gapMS = lastFrameMS and (now - lastFrameMS) or Perf.BUDGET_MS
    lastFrameMS = now

    log.frames += 1
    log.totalWorkMS += workMS
    if workMS > log.worstMS then log.worstMS = workMS end
    for name, ms in pairs(frame.sections) do
        log.sectionTotals[name] = (log.sectionTotals[name] or 0) + ms
        if ms > (log.sectionWorst[name] or 0) then log.sectionWorst[name] = ms end
    end
    history[#history + 1] = workMS
    if #history > HISTORY then table.remove(history, 1) end
    Perf.lastWorkMS, Perf.lastSections = workMS, frame.sections

    local over = workMS > Perf.BUDGET_MS
    if over then log.overBudget += 1 end
    -- (the first frame after a pause or a level load has a long gap of its own)
    if over or (gapMS > SLOW_GAP_MS and gapMS < 1000) then
        log.slowFrames += 1
        local sections = {}
        for name, ms in pairs(frame.sections) do sections[name] = math.floor(ms * 10 + 0.5) / 10 end
        local entry = {
            frame = log.frames,
            at = math.floor(playdate.getSecondsSinceEpoch() - log.started),
            workMS = math.floor(workMS * 10 + 0.5) / 10,
            gapMS = gapMS,
            sections = sections,
            sprites = #gfx.sprite.getAllSprites(),
            kinds = topKinds(),
            memKB = math.floor(collectgarbage("count")),
            allocKB = math.floor(collectgarbage("count") - frame.memBefore),
        }
        if where then for k, v in pairs(where) do entry[k] = v end end
        log.slow[#log.slow + 1] = entry
        if #log.slow > MAX_SLOW then table.remove(log.slow, 1) end
    end
    frame = nil
end

-- the slowest part of the frame on average, and its share
function Perf.summary()
    local parts = {}
    for name, ms in pairs(log.sectionTotals) do
        parts[#parts + 1] = {name = name, avg = ms / math.max(log.frames, 1), worst = log.sectionWorst[name] or 0}
    end
    table.sort(parts, function(a, b) return a.avg > b.avg end)
    return {
        frames = log.frames,
        slowFrames = log.slowFrames,
        overBudget = log.overBudget,
        slowPercent = log.frames > 0 and log.slowFrames / log.frames * 100 or 0,
        avgWorkMS = log.totalWorkMS / math.max(log.frames, 1),
        worstMS = log.worstMS,
        parts = parts,
    }
end

function Perf.log()
    return log
end

-- writes the log to perflog.json in the game's data folder
function Perf.save()
    local out = {}
    for k, v in pairs(log) do out[k] = v end
    out.summary = Perf.summary()
    out.savedAt = playdate.getSecondsSinceEpoch()
    playdate.datastore.write(out, "perflog", true)
end

-- ------------------------------------------------------------ the graph

-- The last frames as bars, the 30 fps line across them, the slowest part
-- of the last frame named (Debug.perfGraph). Drawn straight to the screen.
local GRAPH_X <const>, GRAPH_Y <const>, GRAPH_H <const> = 4, 20, 40
local FONT <const> = gfx.font.new("fonts/Roobert-9-Mono-Condensed")

-- the graph's gone: repaint where it was
function Perf.clearGraph()
    local ox, oy = gfx.getDrawOffset()
    gfx.sprite.addDirtyRect(GRAPH_X - 2 - ox, GRAPH_Y - 2 - oy, HISTORY * 2 + 6, GRAPH_H + 18)
end

function Perf.drawGraph()
    local ox, oy = gfx.getDrawOffset()
    gfx.setDrawOffset(0, 0)
    local scale = GRAPH_H / (Perf.BUDGET_MS * 2)      -- the graph's top is 2 frames
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(GRAPH_X - 2, GRAPH_Y - 2, HISTORY * 2 + 4, GRAPH_H + 16)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(GRAPH_X - 2, GRAPH_Y - 2, HISTORY * 2 + 4, GRAPH_H + 16)
    for i, ms in ipairs(history) do
        local h = math.min(ms * scale, GRAPH_H)
        if ms > Perf.BUDGET_MS then
            gfx.fillRect(GRAPH_X + (i - 1) * 2, GRAPH_Y + GRAPH_H - h, 2, h)
        else
            gfx.drawLine(GRAPH_X + (i - 1) * 2, GRAPH_Y + GRAPH_H - h, GRAPH_X + (i - 1) * 2, GRAPH_Y + GRAPH_H)
        end
    end
    local budgetY = GRAPH_Y + GRAPH_H - Perf.BUDGET_MS * scale
    for x = GRAPH_X, GRAPH_X + HISTORY * 2, 4 do gfx.drawLine(x, budgetY, x + 1, budgetY) end
    -- the slowest part of the last frame
    local worst, worstMS = "", 0
    for name, ms in pairs(Perf.lastSections or {}) do
        if ms > worstMS then worst, worstMS = name, ms end
    end
    gfx.setFont(FONT)
    gfx.drawText(("%.1fms  %s %.1f  slow %d"):format(Perf.lastWorkMS or 0, worst, worstMS, log.slowFrames),
        GRAPH_X, GRAPH_Y + GRAPH_H + 1)
    gfx.setDrawOffset(ox, oy)
end
