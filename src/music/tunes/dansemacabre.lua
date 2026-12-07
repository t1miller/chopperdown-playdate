-- Danse Macabre (Saint-Saëns, 1874): Death fiddles at midnight and the
-- skeletons waltz. The main waltz theme in G minor, 3/4.

import 'music/tunes'

Tunes.define{
    key = "danse macabre",
    title = "Danse Macabre",
    bpm = 160, beat = 4, beats = 3,
    bars = {
        a = "G4:4 D5:4 D5:4",
        b = "D5:4 C#5:2 D5:2 Eb5:4",
        c = "D5:4 C5:4 Bb4:4",
        d = "A4:8 D4:4",
        e = "G4:4 Bb4:4 D5:4",
        f = "G5:4 F#5:2 G5:2 A5:4",
        g = "Bb5:4 A5:4 G5:4",
        h = "F#5:8 D5:4",
        i = "Eb5:4 D5:4 C5:4",
        j = "Bb4:4 A4:4 G4:4",
        k = "F#4:4 A4:4 C5:4",
        fin = "G4:12",
    },
    form = {
        {"a", "Gm"}, {"b", "D7"}, {"c", "Gm"}, {"d", "D"},
        {"a", "Gm"}, {"b", "D7"}, {"c", "Gm"}, {"d", "D7"},
        {"e", "Gm"}, {"f", "Cm"}, {"g", "Gm"}, {"h", "D7"},
        {"i", "Cm"}, {"j", "Gm"}, {"k", "D7"}, {"d", "D7"},
        {"e", "Gm"}, {"f", "Cm"}, {"g", "Gm"}, {"h", "D7"},
        {"i", "Cm"}, {"j", "Gm"}, {"k", "D7"}, {"fin", "Gm"},
    },
}
