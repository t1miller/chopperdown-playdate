-- Tests for src/music/song.lua: the creatures' arrangement of Hava Nagila.
--   lua tests/unit/song_test.lua   (from the repo root)

---@diagnostic disable-next-line: undefined-global -- desktop Lua
package.path = "tests/unit/?.lua;" .. package.path
---@diagnostic disable-next-line: undefined-global -- desktop Lua
local T = require("support")

T.load("music/song.lua")

-- every bar adds up to a full 4/4 bar
for name, bar in pairs(Song.BAR_NOTES) do
    local steps = 0
    for i = 2, #bar, 2 do steps = steps + bar[i] end
    T.eq(steps, Song.BAR, "bar " .. name .. " is a full bar")
end
T.eq(#Song.BAR_NAMES, 24, "24 bars: A A' B B' C")
T.eq(Song.LENGTH, 24 * Song.BAR, "song length")

-- the opening: "Ha-va na-gi-la" = E E G# F E, then the same a third up, then A
local melody = Song.melody()
local opening = {}
for i = 1, 5 do opening[i] = melody[i].note end
T.eq(table.concat(opening, " "), "64 64 68 65 64", "Ha-va na-gi-la: E E G# F E")
T.eq(melody[6].note, 68, "second hava nagila starts on G#")
T.eq(melody[11].note, 69, "third starts on A")
T.eq(melody[#melody].note, 69, "ends on A")
T.eq(melody[#melody].step + melody[#melody].length, Song.LENGTH, "last note ends the song")

-- the band: eleven players, eleven instruments, Bigfoot on pan flute first,
-- and the full melody comes last
T.eq(#Song.PARTS, 11, "eleven parts")
T.eq(Song.PARTS[1].creature, "bigfoot", "bigfoot first")
T.eq(Song.PARTS[1].instrument, "panflute", "on the pan flute")
T.eq(Song.PARTS[11].instrument, "recorder", "the whole tune comes in last")
local seen = {}
for _, p in ipairs(Song.PARTS) do
    T.check(not seen[p.instrument], "instrument used once: " .. p.instrument)
    T.check(not seen[p.creature], "creature used once: " .. p.creature)
    seen[p.instrument], seen[p.creature] = true, true
end

local parts = Song.build()
T.eq(#parts, 11, "a part for each")
for i, part in ipairs(parts) do
    T.check(#part.notes > 0, part.instrument .. " has notes")
    for _, n in ipairs(part.notes) do
        if n[1] < 0 or n[1] >= Song.LENGTH or n[3] <= 0 or n[2] < 28 or n[2] > 108 or n[4] <= 0 or n[4] > 1 then
            T.check(false, ("%s: bad note step %s note %s length %s vel %s"):format(part.instrument, n[1], n[2], n[3], n[4]))
            break
        end
    end
end
-- the recorder is the melody an octave up; the pan flute only hints at it
T.eq(#parts[11].notes, #melody, "recorder plays every melody note")
T.eq(parts[11].notes[1][2], 64 + 12, "an octave up")
T.check(#parts[1].notes <= 24, "pan flute: one note a bar at most")
-- the shawm's harmony stays under the melody and in the chord
local melodyAt = {}
for _, n in ipairs(melody) do melodyAt[n.step] = n.note end
for _, n in ipairs(parts[9].notes) do
    local m = melodyAt[n[1]]
    T.check(m and n[2] < m and m - n[2] <= 9, "harmony below the melody at step " .. n[1])
end

T.done()
