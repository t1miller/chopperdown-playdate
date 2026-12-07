-- What Shall We Do with the Drunken Sailor (traditional sea shanty, sung
-- by the 1830s): D Dorian, 2/4, verse then the "Way hay and up she rises"
-- chorus, over Dm and C.

import 'music/tunes'

Tunes.define{
    key = "drunken sailor",
    title = "What Shall We Do with the Drunken Sailor",
    bpm = 108, beat = 4, beats = 2,
    bars = {
        a = "A4:2 A4:1 A4:1 A4:2 A4:1 A4:1",
        b = "A4:2 D4:2 F4:2 A4:2",
        c = "G4:2 G4:1 G4:1 G4:2 G4:1 G4:1",
        d = "G4:2 C4:2 E4:2 G4:2",
        e = "A4:2 B4:2 C5:2 D5:2",
        f = "C5:2 A4:2 G4:2 E4:2",
        g = "D4:4 D4:4",
        way = "A4:4 A4:4",
        hay = "G4:4 G4:4",
    },
    form = {
        {"a", "Dm"}, {"b", "Dm"}, {"c", "C"}, {"d", "C"},
        {"a", "Dm"}, {"e", "Dm"}, {"f", "C"}, {"g", "Dm"},
        {"way", "Dm"}, {"b", "Dm"}, {"hay", "C"}, {"d", "C"},
        {"way", "Dm"}, {"e", "Dm"}, {"f", "C"}, {"g", "Dm"},
        {"a", "Dm"}, {"b", "Dm"}, {"c", "C"}, {"d", "C"},
        {"a", "Dm"}, {"e", "Dm"}, {"f", "C"}, {"g", "Dm"},
        {"way", "Dm"}, {"b", "Dm"}, {"hay", "C"}, {"d", "C"},
        {"way", "Dm"}, {"e", "Dm"}, {"f", "C"}, {"g", "Dm"},
    },
}
