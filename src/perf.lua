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
local SUMMARY_EVERY <const> = 30 * 30   -- frames between the live summaries (30 s)

Perf.enabled = true

local frame = nil                   -- this frame: {start, last, sections = {name = ms}}
local classMS = {}                  -- this frame's time per "Class:method" (Perf.instrument)
local instrumented = false
local lastFrameMS = nil
local history = {}                  -- the last HISTORY frames' work (ms), oldest first
-- a window of frames since Perf.takeWindow last read it (the device bot's
-- short reports: full lines for every slow frame swamp the USB link)
local win = {frames = 0, slow = 0, freezes = 0, worst = 0, sections = {}, classes = {}}
---@type table
local log = {}                      -- (filled in by Perf.reset)

local lastEntryFrame = -math.huge   -- (Perf.endFrame)

function Perf.reset()
    lastEntryFrame = -math.huge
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
-- (one frame table and one sections table, reused: a new pair every
-- frame was garbage for the collector)
local frameTable, sectionsTable = {sections = {}}, {}
function Perf.beginFrame()
    if not Perf.enabled or (Debug and Debug.perfLogging == false) then return end
    local t = elapsed()
    for k in pairs(sectionsTable) do sectionsTable[k] = 0 end
    frameTable.start, frameTable.last, frameTable.sections = t, t, sectionsTable
    frameTable.memBefore = collectgarbage("count")
    frame = frameTable
    if Debug and Debug.perfDeep then
        if not instrumented then Perf.instrument() end
        for k in pairs(classMS) do classMS[k] = 0 end   -- (reused: no new table each frame)
    end
end

-- the kinds of sprite that took the most time this frame, "Bullet:draw 6.1, ..."
local function topClasses()
    local list = {}
    for label, ms in pairs(classMS) do if ms >= 0.3 then list[#list + 1] = {label, ms} end end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    local parts = {}
    for i = 1, math.min(5, #list) do parts[i] = ("%s %.1f"):format(list[i][1], list[i][2]) end
    return table.concat(parts, ", ")
end

-- the part of the frame since the last lap (or the start) was `name`
-- -------------------------------------------------- per-class timing

-- Perf.instrument(): wraps every sprite class's update and draw so a slow
-- frame also says which kinds of sprite took the time ("Bullet:draw 6.1").
-- Each call costs two clock reads; Debug.perfDeep turns it on.
local function wrap(cls, method, label)
    local original = rawget(cls, method)
    if type(original) ~= "function" then return end
    cls[method] = function(self, ...)
        local t = elapsed()
        original(self, ...)
        classMS[label] = (classMS[label] or 0) + (elapsed() - t) * 1000
    end
end

function Perf.instrument()
    if instrumented then return end
    instrumented = true
    for name, value in pairs(_G) do
        if type(value) == "table" and rawget(value, "className") == name and value.isa
            and value ~= gfx.sprite and value.isa and value:isa(gfx.sprite) then
            wrap(value, "update", name .. ":update")
            wrap(value, "draw", name .. ":draw")
        end
    end
end

-- adds `ms` to a named part inside a sprite's update (Perf.since), shown
-- with the per-class times ("Helicopter.pattern 2.1")
function Perf.add(label, ms)
    if instrumented then classMS[label] = (classMS[label] or 0) + ms end
end

-- the time since t (from elapsed()), for Perf.add
function Perf.clock()
    return elapsed()
end

function Perf.since(label, t)
    if instrumented then classMS[label] = (classMS[label] or 0) + (elapsed() - t) * 1000 end
end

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
-- (an entry for a slow frame at most this often, unless it froze or the
-- per-kind timing is on: each is a few tables of garbage, and on the device
-- most frames can be slow)
local ENTRY_EVERY <const> = 30

function Perf.endFrame(level, wave)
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
    win.frames += 1
    if workMS > win.worst then win.worst = workMS end
    if gapMS > 60 and gapMS < 1000 then win.freezes += 1 end
    for name, ms in pairs(frame.sections) do win.sections[name] = (win.sections[name] or 0) + ms end
    if instrumented then
        for label, ms in pairs(classMS) do win.classes[label] = (win.classes[label] or 0) + ms end
    end
    history[#history + 1] = workMS
    if #history > HISTORY then table.remove(history, 1) end
    Perf.lastWorkMS, Perf.lastSections = workMS, frame.sections

    local over = workMS > Perf.BUDGET_MS
    if over then log.overBudget += 1 end
    -- (the first frame after a pause or a level load has a long gap of its own)
    if over or (gapMS > SLOW_GAP_MS and gapMS < 1000) then
        log.slowFrames += 1
        win.slow += 1
    end
    if (over or (gapMS > SLOW_GAP_MS and gapMS < 1000))
        and (log.frames - lastEntryFrame >= ENTRY_EVERY or gapMS > 60 or instrumented) then
        lastEntryFrame = log.frames
        local sections = {}
        for name, ms in pairs(frame.sections) do sections[name] = math.floor(ms * 10 + 0.5) / 10 end
        local entry = {
            frame = log.frames,
            at = math.floor(playdate.getSecondsSinceEpoch() - log.started),
            workMS = math.floor(workMS * 10 + 0.5) / 10,
            gapMS = gapMS,
            sections = sections,
            sprites = gfx.sprite.spriteCount(),
            kinds = Debug and (Debug.perfDeep or Debug.perfPrint) and topKinds() or "",   -- (a scan of every sprite: not in normal play)
            classes = instrumented and topClasses() or nil,
            memKB = math.floor(collectgarbage("count")),
            allocKB = math.floor(collectgarbage("count") - frame.memBefore),
        }
        entry.level, entry.wave = level, wave
        log.slow[#log.slow + 1] = entry
        if #log.slow > MAX_SLOW then table.remove(log.slow, 1) end
        if Debug and Debug.perfPrint then Perf.printSlow(entry) end
    end
    if Debug and Debug.perfPrint and log.frames % SUMMARY_EVERY == 0 then Perf.printSummary() end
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

-- Live lines over the USB cable (the Playdate sends print() over serial;
-- the Simulator shows them in its console), so the log can be watched
-- while you play. Each starts "PERF ".
function Perf.printSlow(e)
    local parts = {}
    for name, ms in pairs(e.sections) do parts[#parts + 1] = {name, ms} end
    table.sort(parts, function(a, b) return a[2] > b[2] end)
    local top = {}
    for i = 1, math.min(3, #parts) do top[i] = parts[i][1] .. " " .. parts[i][2] end
    print(("PERF slow f%.0f %.1fms gap%.0f %s w%s | %s | spr %.0f +%.0fKB mem %.0fK | %s"):format(
        e.frame, e.workMS, e.gapMS, tostring(e.level), tostring(e.wave), table.concat(top, ", "),
        e.sprites, e.allocKB, e.memKB, e.kinds) .. (e.classes and (" | " .. e.classes) or ""))
end

-- The window since the last call, as one short line: frames, slow ones,
-- freezes (over 60 ms between frames), the worst frame, the parts' average
-- ms, and the device's split of its time. Starts a new window.
function Perf.takeWindow()
    local parts = {}
    for name, ms in pairs(win.sections) do parts[#parts + 1] = {name, ms / math.max(win.frames, 1)} end
    table.sort(parts, function(a, b) return a[2] > b[2] end)
    local out = {}
    for i = 1, math.min(6, #parts) do out[i] = ("%s %.1f"):format(parts[i][1], parts[i][2]) end
    local line = ("slow %d/%d freezes %d worst %.0fms | %s"):format(win.slow, win.frames, win.freezes, win.worst,
        table.concat(out, " "))
    -- the kinds of sprite that cost the most (Debug.perfDeep), per frame
    local kinds = {}
    for label, ms in pairs(win.classes) do kinds[#kinds + 1] = {label, ms / math.max(win.frames, 1)} end
    if #kinds > 0 then
        table.sort(kinds, function(a, b) return a[2] > b[2] end)
        local top = {}
        for i = 1, math.min(8, #kinds) do top[i] = ("%s %.2f"):format(kinds[i][1], kinds[i][2]) end
        line = line .. " | " .. table.concat(top, " ")
    end
    win = {frames = 0, slow = 0, freezes = 0, worst = 0, sections = {}, classes = {}}
    return line
end

-- the device's own split of its time (playdate.getStats: the game, the
-- garbage collector, audio, the system...), as "game 62% audio 20% ..."
function Perf.deviceStats()
    if not playdate.getStats then return "" end
    if not Perf.statsOn then
        Perf.statsOn = true
        playdate.setStatsInterval(5)
        return ""
    end
    local stats = playdate.getStats()
    if not stats then return "" end
    local parts = {}
    for name, share in pairs(stats) do
        if type(share) == "number" and share >= 0.01 then parts[#parts + 1] = {name, share} end
    end
    table.sort(parts, function(a, b) return a[2] > b[2] end)
    local out = {}
    for i, p in ipairs(parts) do out[i] = ("%s %d%%"):format(p[1], math.floor(p[2] + 0.5)) end   -- (already percent)
    return " | device: " .. table.concat(out, " ")
end

function Perf.printSummary()
    local s = Perf.summary()
    local parts = {}
    for i = 1, math.min(4, #s.parts) do parts[i] = ("%s %.1f/%.1f"):format(s.parts[i].name, s.parts[i].avg, s.parts[i].worst) end
    print(("PERF summary %.0f frames, %.0f slow (%.1f%%), avg %.1fms, worst %.1fms | %s"):format(
        s.frames, s.slowFrames, s.slowPercent, s.avgWorkMS, s.worstMS, table.concat(parts, ", ")) .. Perf.deviceStats())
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
