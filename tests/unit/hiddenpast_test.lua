-- Tests for src/music/hiddenpast.lua: the creatures' arrangement of Kevin
-- MacLeod's Hidden Past.
--   lua tests/unit/hiddenpast_test.lua   (from the repo root)

---@diagnostic disable-next-line: undefined-global -- desktop Lua
package.path = "tests/unit/?.lua;" .. package.path
---@diagnostic disable-next-line: undefined-global -- desktop Lua
local T = require("support")

T.load("music/song.lua")
T.load("music/hiddenpast.lua")

-- every bar is a full bar of 4/4
for name, bar in pairs(HiddenPast.BAR_NOTES) do
    local steps = 0
    for i = 2, #bar, 2 do steps = steps + bar[i] end
    T.eq(steps, HiddenPast.BAR, "bar " .. name .. " is a full bar")
end
T.eq(#HiddenPast.BAR_NAMES, 24, "24 bars: the tune, the second part, the climb")
T.eq(HiddenPast.LENGTH, 24 * Song.BAR, "song length")
T.eq(HiddenPast.STEPS_PER_SECOND * 60 / (2 * Song.EIGHTH), 70, "quarter = 70")

-- the opening: D up to A, around it with G and Bb
local melody = HiddenPast.melody()
local opening = {}
for i = 1, 9 do opening[i] = melody[i].note end
T.eq(table.concat(opening, " "), "62 69 69 69 69 67 69 70 67", "D A A A A G A Bb G")
-- D minor all the way: no B natural, F#, C# or Eb
for _, n in ipairs(melody) do
    local pc = n.note % 12
    T.check(pc ~= 11 and pc ~= 6 and pc ~= 1 and pc ~= 3, "in D minor at step " .. n.step)
end
-- the climb reaches A5, and it ends on a long D
local top = 0
for _, n in ipairs(melody) do top = math.max(top, n.note) end
T.eq(top, 81, "up to A5")
T.eq(melody[#melody].note, 74, "ends on D")
T.eq(melody[#melody].step + melody[#melody].length, HiddenPast.LENGTH, "held to the end")

-- the band: the same eleven players, with a drone for the bagpipe
local parts = HiddenPast.build()
T.eq(#parts, 11, "a part for each")
for i, part in ipairs(parts) do
    T.eq(part.instrument, Song.PARTS[i].instrument, "same instrument order: " .. part.instrument)
    T.check(#part.notes > 0, part.instrument .. " has notes")
    for _, n in ipairs(part.notes) do
        if n[1] < 0 or n[1] >= HiddenPast.LENGTH or n[3] <= 0 or n[2] < 28 or n[2] > 108 or n[4] <= 0 or n[4] > 1 then
            T.check(false, ("%s: bad note step %s note %s length %s vel %s"):format(part.instrument, n[1], n[2], n[3], n[4]))
            break
        end
    end
end
for _, n in ipairs(parts[2].notes) do
    T.check(n[2] == 38 or n[2] == 45, "bagpipe: only D and A")
end
T.eq(#parts[11].notes, #melody, "recorder plays every melody note")
T.eq(parts[11].notes[1][2], 62 + 12, "an octave up")

T.done()
