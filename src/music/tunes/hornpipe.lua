-- The Sailor's Hornpipe (the College Hornpipe, traditional English, 18th
-- century): the deck dance, G major, running sixteenth-note arpeggios and
-- scales, an A part and a B part.

import 'music/tunes'

Tunes.define{
    key = "sailors hornpipe",
    title = "The Sailor's Hornpipe",
    bpm = 104, beat = 4, beats = 4,
    bars = {
        a1 = "B4:2 D5:2 G5:2 D5:2 B4:2 D5:2 G5:2 D5:2",
        a2 = "C5:2 E5:2 A5:2 E5:2 F#5:2 A5:2 D5:2 F#5:2",
        a3 = "B4:2 D5:2 G5:2 B5:2 A5:2 G5:2 F#5:2 E5:2",
        a4 = "D5:2 C5:2 B4:2 A4:2 G4:4 G4:4",
        b1 = "A4:2 D5:2 F#5:2 A5:2 F#5:2 D5:2 A4:2 D5:2",
        b2 = "G4:2 B4:2 D5:2 G5:2 D5:2 B4:2 G4:2 B4:2",
        b3 = "C5:2 E5:2 G5:2 E5:2 A4:2 C5:2 E5:2 C5:2",
        b4 = "D5:2 E5:2 F#5:2 G5:2 A5:2 F#5:2 D5:2 C5:2",
    },
    form = {
        {"a1", "G"}, {"a2", "Am", "D7"}, {"a3", "G"}, {"a4", "D7", "G"},
        {"a1", "G"}, {"a2", "Am", "D7"}, {"a3", "G"}, {"a4", "D7", "G"},
        {"b1", "D"}, {"b2", "G"}, {"b3", "C", "Am"}, {"b4", "D7"},
        {"b1", "D"}, {"b2", "G"}, {"a3", "G"}, {"a4", "D7", "G"},
    },
}
