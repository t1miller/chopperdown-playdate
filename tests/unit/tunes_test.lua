-- Tests for src/music/tunes.lua and every song in src/music/tunes/: each
-- bar is full, the notes are in range, and the band gets its eleven parts.
--   lua tests/unit/tunes_test.lua   (from the repo root)

---@diagnostic disable-next-line: undefined-global -- desktop Lua
package.path = "tests/unit/?.lua;" .. package.path
---@diagnostic disable-next-line: undefined-global -- desktop Lua
local T = require("support")

T.load("music/song.lua")
T.load("music/tunes.lua")
-- (import does nothing here: load every song file)
---@diagnostic disable-next-line: undefined-global -- desktop Lua
for file in io.popen("ls src/music/tunes"):lines() do
    if file ~= "all.lua" then T.load("music/tunes/" .. file) end
end

T.eq(Tunes.pitch("C4"), 60, "middle C")
T.eq(Tunes.pitch("C#5"), 73, "C#5")
T.eq(Tunes.pitch("Bb3"), 58, "Bb3")
local rest = Tunes.parseBar("R:4 C4:4")
T.eq(rest[1], false, "a rest")
T.eq(rest[2], 4 * Song.EIGHTH // 2, "four sixteenths long")
T.eq(table.concat(Tunes.chord("F#m"), " "), "6 9 1", "F#m")
T.eq(table.concat(Tunes.chord("G7"), " "), "7 11 2 5", "G7")

T.check(#Tunes.LIST >= 1, "some tunes")
local keys = {}
for _, tune in ipairs(Tunes.LIST) do
    local name = tune.key
    T.check(not keys[name], name .. ": a key of its own")
    keys[name] = true
    T.check(type(tune.title) == "string" and #tune.title > 0, name .. ": a title")
    -- every bar is a full bar
    for barName, bar in pairs(tune.BAR_NOTES) do
        local steps = 0
        for i = 2, #bar, 2 do steps = steps + bar[i] end
        T.eq(steps, tune.barLen, name .. ": bar " .. barName .. " is a full bar")
    end
    T.check(#tune.form >= 8, name .. ": at least 8 bars")
    T.check(#tune.melody > 0, name .. ": a tune")
    local parts = tune.build()
    T.eq(#parts, 11, name .. ": a part for each")
    for i, part in ipairs(parts) do
        T.eq(part.instrument, Song.PARTS[i].instrument, name .. ": same instrument order")
        T.check(#part.notes > 0, name .. ": " .. part.instrument .. " has notes")
        for _, n in ipairs(part.notes) do
            if n[1] < 0 or n[1] >= tune.LENGTH or n[3] <= 0 or n[2] < 28 or n[2] > 108 or n[4] <= 0 or n[4] > 1 then
                T.check(false, ("%s %s: bad note step %s note %s length %s vel %s"):format(name, part.instrument, n[1], n[2], n[3], n[4]))
                break
            end
        end
    end
    -- the tune sits where the recorder (an octave up) can play it
    for _, n in ipairs(tune.melody) do
        if n.note < 52 or n.note > 88 then
            T.check(false, ("%s: tune note %d out of range at step %d"):format(name, n.note, n.step))
            break
        end
    end
end

T.done()
