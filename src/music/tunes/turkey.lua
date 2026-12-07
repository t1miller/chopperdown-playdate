-- Turkey in the Straw (traditional American fiddle tune, 1820s-30s):
-- G major, 2/4, the A part and the "turkey in the straw" chorus.

import 'music/tunes'

Tunes.define{
    key = "turkey in the straw",
    title = "Turkey in the Straw",
    bpm = 112, beat = 4, beats = 2,
    bars = {
        a = "B4:2 A4:2 G4:2 G4:2",
        b = "G4:2 G4:1 G4:1 G4:2 A4:1 B4:1",
        c = "C5:2 B4:1 A4:1 B4:2 G4:2",
        d = "A4:2 A4:1 A4:1 A4:2 B4:1 A4:1",
        e = "G4:2 B4:2 D5:2 D5:2",
        f = "E5:2 D5:2 C5:2 B4:2",
        g = "A4:2 B4:1 A4:1 G4:2 F#4:2",
        h = "G4:6 D4:2",
        i = "D5:2 B4:1 B4:1 B4:2 G4:2",
        j = "C5:2 A4:1 A4:1 A4:2 F#4:2",
        k = "G4:2 B4:2 D5:2 G5:2",
        l = "E5:2 D5:2 B4:2 G4:2",
    },
    form = {
        {"a", "G"}, {"b", "G"}, {"c", "C", "G"}, {"d", "D7"},
        {"a", "G"}, {"b", "G"}, {"g", "D7"}, {"h", "G"},
        {"e", "G"}, {"f", "C", "G"}, {"c", "C", "G"}, {"d", "D7"},
        {"e", "G"}, {"f", "C", "G"}, {"g", "D7"}, {"h", "G"},
        {"i", "G"}, {"j", "D7"}, {"k", "G"}, {"l", "C", "G"},
        {"i", "G"}, {"j", "D7"}, {"g", "D7"}, {"h", "G"},
        {"i", "G"}, {"j", "D7"}, {"k", "G"}, {"l", "C", "G"},
        {"i", "G"}, {"j", "D7"}, {"g", "D7"}, {"h", "G"},
    },
}
