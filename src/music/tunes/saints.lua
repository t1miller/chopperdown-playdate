-- When the Saints Go Marching In (traditional American spiritual, late
-- 19th century): the chorus in C major, played twice.

import 'music/tunes'

Tunes.define{
    key = "saints",
    title = "When the Saints Go Marching In",
    bpm = 120, beat = 4, beats = 4,
    bars = {
        a = "G3:4 C4:4 E4:4 F4:4",
        b = "G4:16",
        f = "G4:8 E4:8",
        g = "C4:8 E4:8",
        h = "D4:16",
        i = "G4:4 E4:4 E4:4 D4:4",
        j = "C4:12 C4:4",
        k = "E4:4 G4:4 G4:4 G4:4",
        l = "F4:16",
        n = "E4:8 C4:8",
        o = "D4:12 D4:4",
        fin = "C4:16",
    },
    form = {
        {"a", "C"}, {"b", "C"}, {"a", "C"}, {"b", "C"},
        {"a", "C"}, {"f", "C"}, {"g", "C"}, {"h", "G7"},
        {"i", "C"}, {"j", "C", "C7"}, {"k", "F"}, {"l", "F"},
        {"a", "C"}, {"n", "C", "A7"}, {"o", "G7"}, {"fin", "C"},
        {"a", "C"}, {"b", "C"}, {"a", "C"}, {"b", "C"},
        {"a", "C"}, {"f", "C"}, {"g", "C"}, {"h", "G7"},
        {"i", "C"}, {"j", "C", "C7"}, {"k", "F"}, {"l", "F", "Fm"},
        {"a", "C"}, {"n", "C", "A7"}, {"o", "G7"}, {"fin", "C"},
    },
}
