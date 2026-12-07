-- Hava Nagila (traditional), arranged for the creatures' band: eleven parts
-- that come in one at a time. The first few are only fragments, drones and
-- rhythm, so the tune stays hidden until the last players add the melody.
--
-- Melody after Frank Nordberg's free transcription (musicaviva.com), in
-- A minor / E freygish. Pure data, no Playdate calls: unit-tested on desktop.

Song = {}

local EIGHTH <const> = 12              -- steps per eighth note (triplets fit)
local QUARTER <const> = 2 * EIGHTH
local BAR <const> = 8 * EIGHTH         -- 4/4
Song.EIGHTH, Song.BAR = EIGHTH, BAR
Song.STEPS_PER_SECOND = 280 / 60 * EIGHTH   -- quarter = 140 bpm

-- the band, in the order they arrive: each plays its own part
Song.PARTS = {
    {creature = "bigfoot", instrument = "panflute"},
    {creature = "dragon", instrument = "bagpipe"},
    {creature = "minotaur", instrument = "tabor"},
    {creature = "goblin", instrument = "hurdygurdy"},
    {creature = "unicorn", instrument = "lute"},
    {creature = "troll", instrument = "crumhorn"},
    {creature = "centaur", instrument = "harp"},
    {creature = "cyclops", instrument = "tambourine"},
    {creature = "griffin", instrument = "shawm"},
    {creature = "mermaid", instrument = "psaltery"},
    {creature = "phoenix", instrument = "recorder"},
}

-- ------------------------------------------------------------ the tune

local R <const> = false   -- a rest
local D4, E4, F4, G4, Gs4, A4, B4, C5, D5, E5 = 62, 64, 65, 67, 68, 69, 71, 72, 74, 76
local T <const>, DOT <const>, SIX <const> = 8, 18, 6   -- triplet eighth, dotted eighth, sixteenth

-- {note, steps} pairs, bar by bar
local BARS <const> = {
    hava1 = {E4, 24, E4, 24, R, 12, Gs4, 12, F4, 12, E4, 12},
    hava2 = {Gs4, 24, Gs4, 24, R, 12, B4, 12, A4, 12, Gs4, 12},
    hava3 = {A4, 24, A4, 24, R, 12, C5, 12, B4, 12, A4, 12},
    end1 = {Gs4, 24, F4, T, E4, T, F4, T, Gs4, 48},
    end2 = {Gs4, 24, F4, T, E4, T, F4, T, E4, 48},
    neranena1 = {Gs4, 12, Gs4, 24, F4, 12, E4, 12, E4, 12, E4, 24},
    neranena2 = {F4, 12, F4, 24, E4, 12, D4, 12, D4, 12, D4, 24},
    neranena3 = {D4, 24, F4, DOT, E4, SIX, D4, 12, D4, 12, A4, 24},
    uru1 = {A4, 48, A4, 48},
    uru2 = {A4, 24, A4, 24, A4, 24, A4, 24},
    achim1 = {A4, T, A4, T, A4, T, C5, DOT, B4, SIX, A4, 12, C5, 12, B4, 12, A4, 12},
    achim2 = {G4, T, G4, T, G4, T, D5, DOT, C5, SIX, B4, 12, D5, 12, C5, 12, B4, 12},
    achim3 = {B4, T, B4, T, B4, T, D5, DOT, C5, SIX, B4, 12, D5, 12, C5, 12, B4, 12},
    achim4 = {B4, T, B4, T, B4, T, E5, 24, B4, T, B4, T, B4, T, E5, DOT, E4, SIX},
    final = {E4, 12, E4, 12, C5, 12, B4, 12, A4, 48},
}

-- chords as pitch classes, root first
local E <const> = {4, 8, 11}
local Am <const> = {9, 0, 4}
local Dm <const> = {2, 5, 9}
local G <const> = {7, 11, 2}
local E7 <const> = {4, 8, 11, 2}

-- the whole song: each bar with its chord for the first and second half
local FORM <const> = {
    {"hava1", E, E}, {"hava2", E, E}, {"hava3", Am, Am}, {"end1", E, E},
    {"hava1", E, E}, {"hava2", E, E}, {"hava3", Am, Am}, {"end2", E, E},
    {"neranena1", E, E}, {"neranena2", Dm, Dm}, {"neranena3", Dm, Dm}, {"end1", E, E},
    {"neranena1", E, E}, {"neranena2", Dm, Dm}, {"neranena3", Dm, Dm}, {"end2", E, E},
    {"uru1", Am, Am}, {"uru2", Am, Am}, {"achim1", Am, Am}, {"achim1", Am, Am},
    {"achim2", G, G}, {"achim3", G, G}, {"achim4", E, E}, {"final", E7, Am},
}
Song.BAR_NAMES, Song.BAR_NOTES = {}, BARS
for i, entry in ipairs(FORM) do Song.BAR_NAMES[i] = entry[1] end
Song.LENGTH = #FORM * BAR

-- The melody as {step, note, length}, rests left out. form: a list of
-- {barName, chordFirstHalf, chordSecondHalf}; bars: barName -> {note, steps, ...}
-- (other songs in the same shape use this too).
function Song.melodyOf(form, bars)
    local notes = {}
    for i, entry in ipairs(form) do
        local bar = bars[entry[1]]
        local step = (i - 1) * BAR
        for j = 1, #bar, 2 do
            if bar[j] then notes[#notes + 1] = {step = step, note = bar[j], length = bar[j + 1]} end
            step += bar[j + 1]
        end
    end
    return notes
end

function Song.melody()
    return Song.melodyOf(FORM, BARS)
end

-- the chord sounding at a step of a form
local function chordIn(form, step)
    local entry = form[step // BAR + 1]
    return (step % BAR) < BAR / 2 and entry[2] or entry[3]
end

function Song.chordAt(step)
    return chordIn(FORM, step)
end

local function pitch(pc, octave) return 12 * (octave + 1) + pc end

-- ------------------------------------------------------------ the parts

-- Each builder takes (melody, form) and returns {step, note, length,
-- velocity} events.
local BUILD = {}

local function each(form, fn)   -- calls fn(barStart, chordFirstHalf, chordSecondHalf) per bar
    for i, entry in ipairs(form) do fn((i - 1) * BAR, entry[2], entry[3]) end
end

-- Bigfoot's panflute: only the first note of each bar, long and breathy,
-- an octave up. A hint of the tune.
BUILD.panflute = function(melody)
    local out, lastBar = {}, -1
    for _, n in ipairs(melody) do
        local bar = n.step // BAR
        if bar ~= lastBar then
            lastBar = bar
            out[#out + 1] = {n.step, n.note + 12, 3 * EIGHTH, 0.8}
        end
    end
    return out
end

-- bagpipe drone: root and fifth, low, held all bar
BUILD.bagpipe = function(_, form)
    local out = {}
    each(form, function(s, c1)
        local root = c1[1]
        out[#out + 1] = {s, pitch(root, 2), BAR, 0.8}
        out[#out + 1] = {s, pitch(root, 2) + 7, BAR, 0.6}
    end)
    return out
end

-- tabor drum: boom on 1 and 3, tak on 2, the "and" of 3, and 4
BUILD.tabor = function(_, form)
    local out = {}
    each(form, function(s)
        out[#out + 1] = {s, 40, 6, 1}
        out[#out + 1] = {s + QUARTER, 55, 3, 0.6}
        out[#out + 1] = {s + 2 * QUARTER, 40, 6, 1}
        out[#out + 1] = {s + 2 * QUARTER + EIGHTH, 55, 3, 0.5}
        out[#out + 1] = {s + 3 * QUARTER, 55, 3, 0.6}
    end)
    return out
end

-- hurdy-gurdy: a buzzing chord root that follows the harmony
BUILD.hurdygurdy = function(_, form)
    local out = {}
    each(form, function(s, c1, c2)
        out[#out + 1] = {s, pitch(c1[1], 3), BAR / 2 - 2, 0.7}
        out[#out + 1] = {s + BAR / 2, pitch(c2[1], 3), BAR / 2 - 2, 0.7}
    end)
    return out
end

-- lute: a strummed chord on beats 2 and 4 (the off-beat "pah")
BUILD.lute = function(_, form)
    local out = {}
    each(form, function(s, c1, c2)
        for _, beat in ipairs({{QUARTER, c1}, {3 * QUARTER, c2}}) do
            for k, pc in ipairs(beat[2]) do
                if k <= 3 then out[#out + 1] = {s + beat[1] + (k - 1), pitch(pc, 4), EIGHTH, 0.7} end
            end
        end
    end)
    return out
end

-- crumhorn: oom-pah bass, root on 1, fifth on 3
BUILD.crumhorn = function(_, form)
    local out = {}
    each(form, function(s, c1, c2)
        out[#out + 1] = {s, pitch(c1[1], 2), QUARTER - 4, 0.8}
        out[#out + 1] = {s + 2 * QUARTER, pitch(c2[1], 2) + 7, QUARTER - 4, 0.7}
    end)
    return out
end

-- harp: rolling eighth-note arpeggios
local ARP <const> = {1, 2, 3, 4, 3, 2, 3, 2}
BUILD.harp = function(_, form)
    local out = {}
    each(form, function(s, c1, c2)
        for k = 0, 7 do
            local chord = k < 4 and c1 or c2
            local root = pitch(chord[1], 4)
            local tones = {root}
            for t = 2, 3 do
                local p = pitch(chord[t], 4)
                if p < root then p += 12 end
                tones[t] = p
            end
            tones[4] = root + 12
            out[#out + 1] = {s + k * EIGHTH, tones[ARP[k + 1]], EIGHTH - 2, 0.5}
        end
    end)
    return out
end

-- tambourine: jingles on the off-beats
BUILD.tambourine = function(_, form)
    local out = {}
    each(form, function(s)
        for k = 0, 3 do out[#out + 1] = {s + k * QUARTER + EIGHTH, 96, 3, 0.7} end
    end)
    return out
end

-- shawm: a harmony line under the melody, from the chord
BUILD.shawm = function(melody, form)
    local out = {}
    for _, n in ipairs(melody) do
        local chord = chordIn(form, n.step)
        local harmony
        for p = n.note - 3, n.note - 9, -1 do
            for _, pc in ipairs(chord) do
                if p % 12 == pc then harmony = p break end
            end
            if harmony then break end
        end
        if harmony then out[#out + 1] = {n.step, harmony, n.length - 1, 0.6} end
    end
    return out
end

-- psaltery: melody notes that land on a beat, plucked high
BUILD.psaltery = function(melody)
    local out = {}
    for _, n in ipairs(melody) do
        if n.step % QUARTER == 0 then out[#out + 1] = {n.step, n.note + 12, EIGHTH, 0.7} end
    end
    return out
end

-- recorder: the whole tune
BUILD.recorder = function(melody)
    local out = {}
    for _, n in ipairs(melody) do out[#out + 1] = {n.step, n.note + 12, n.length - 1, 0.9} end
    return out
end

-- Every part's notes, in band order: {{instrument=..., notes={...}}, ...}.
-- Another song in 4/4 can use these parts too, with its own melody and
-- form; `overrides` (instrument -> builder) replaces any of them.
function Song.arrange(melody, form, overrides)
    local parts = {}
    for i, part in ipairs(Song.PARTS) do
        local build = overrides and overrides[part.instrument] or BUILD[part.instrument]
        parts[i] = {instrument = part.instrument, notes = build(melody, form)}
    end
    return parts
end

function Song.build()
    return Song.arrange(Song.melody(), FORM)
end
