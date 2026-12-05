-- Plays the creatures' band: one sequencer track per instrument, built from
-- Song. Parts are switched on as creatures join; the one walking in plays
-- loud, the ones already in the cave are muffled until the finale.
--
-- Separate from sound effects: the "sound" menu option picks off, music
-- only, or music and effects. Tests mute everything (Music.muteAll).

import 'music/song'

local snd <const> = playdate.sound

local CAVE_VOLUME <const> = 0.35   -- players heard from inside the cave

-- waveform, attack, decay, sustain, release, volume, voices
local VOICES <const> = {
    panflute = {snd.kWaveSine, 0.08, 0.1, 0.8, 0.2, 0.45, 1},
    bagpipe = {snd.kWaveSawtooth, 0.1, 0, 1, 0.2, 0.08, 2},
    tabor = {snd.kWaveSine, 0, 0.14, 0, 0.05, 0.55, 2},
    hurdygurdy = {snd.kWaveSawtooth, 0.04, 0.1, 0.7, 0.1, 0.09, 1},
    lute = {snd.kWaveTriangle, 0, 0.35, 0, 0.1, 0.25, 3},
    crumhorn = {snd.kWaveSquare, 0.01, 0.1, 0.6, 0.05, 0.1, 1},
    harp = {snd.kWaveTriangle, 0, 0.5, 0, 0.2, 0.2, 2},
    tambourine = {snd.kWaveNoise, 0, 0.06, 0, 0.03, 0.12, 1},
    shawm = {snd.kWaveSawtooth, 0.02, 0.05, 0.8, 0.05, 0.08, 1},
    psaltery = {snd.kWaveSquare, 0, 0.25, 0, 0.1, 0.1, 2},
    recorder = {snd.kWaveTriangle, 0.03, 0.05, 0.9, 0.05, 0.45, 1},
}

Music = {}

local enabled = true
local muted = false
local sequence, tracks, instruments, volumes   -- built on first use
-- what the band is doing, kept even when silent (tests read it)
Music.state = {playing = false, members = 0, featured = nil, loops = nil}

local function build()
    sequence = snd.sequence.new()
    sequence:setTempo(Song.STEPS_PER_SECOND)
    tracks, instruments, volumes = {}, {}, {}
    for i, part in ipairs(Song.build()) do
        local v = VOICES[part.instrument]
        local synth = snd.synth.new(v[1])
        synth:setADSR(v[2], v[3], v[4], v[5])
        local inst = snd.instrument.new(synth)
        for _ = 2, v[7] do inst:addVoice(synth:copy()) end
        local track = snd.track.new()
        track:setInstrument(inst)
        -- (shifted one step: works whether steps count from 0 or 1)
        for _, n in ipairs(part.notes) do track:addNote(n[1] + 1, n[2], n[3], n[4]) end
        sequence:addTrack(track)
        tracks[i], instruments[i] = track, inst
        volumes[i] = v[6]
    end
end

local function apply()
    local s = Music.state
    if not s.playing or muted or not enabled then
        if sequence and sequence:isPlaying() then
            sequence:stop()
            sequence:allNotesOff()
        end
        return
    end
    if not sequence then build() end
    for i, track in ipairs(tracks) do
        track:setMuted(i > s.members)
        local loud = s.featured == nil or s.featured == i
        instruments[i]:setVolume(volumes[i] * (loud and 1 or CAVE_VOLUME))
    end
    if not sequence:isPlaying() then
        sequence:goToStep(1)
        sequence:setLoops(1, Song.LENGTH + 1, s.loops or 0)
        sequence:play()
    end
end

function Music.setEnabled(value)
    enabled = value
    apply()
end

function Music.isEnabled() return enabled and not muted end

-- silences the band for good (tests, autoplay)
function Music.muteAll()
    muted = true
    apply()
end

-- Plays the first `members` parts, looping (or `loops` times through; the
-- caller stops it when that time is up, so state stays right when muted).
-- `featured`: the part played loud; the others sound far off. nil: all loud.
function Music.play(members, featured, loops)
    local s = Music.state
    local restart = not s.playing
    s.members, s.featured, s.loops = members, featured, loops
    s.playing = true
    if restart and sequence and sequence:isPlaying() then sequence:stop() end
    apply()
end

function Music.stop()
    Music.state.playing = false
    apply()
end

function Music.isPlaying()
    return Music.state.playing
end

-- Tests: builds the band's sequence and plays it at zero volume for a
-- moment, so the sequencer code runs without making a sound. Returns the
-- track count, the length in steps and whether it was playing.
function Music.silentCheck()
    if not sequence then build() end
    for i, track in ipairs(tracks) do
        track:setMuted(false)
        instruments[i]:setVolume(0)
    end
    sequence:goToStep(1)
    sequence:setLoops(1, Song.LENGTH + 1, 1)
    sequence:play()
    local playing = sequence:isPlaying()
    sequence:stop()
    sequence:allNotesOff()
    return sequence:getTrackCount(), sequence:getLength(), playing
end
