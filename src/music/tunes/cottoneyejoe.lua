-- Cotton-Eyed Joe (traditional American fiddle tune, before the Civil
-- War): D major, 2/4, "If it hadn't been for Cotton-Eyed Joe".

import 'music/tunes'

Tunes.define{
    key = "cotton eye joe",
    title = "Cotton-Eyed Joe",
    bpm = 128, beat = 4, beats = 2,
    bars = {
        a = "A4:2 B4:2 D5:2 D5:2",
        b = "D5:2 D5:1 E5:1 F#5:2 E5:2",
        c = "D5:2 B4:2 A4:4",
        e = "D5:2 E5:1 F#5:1 E5:2 D5:2",
        f = "D5:8",
        r = "D5:4 A4:2 B4:2",
        g = "F#5:2 F#5:2 F#5:2 E5:2",
        h = "D5:2 E5:2 F#5:4",
        i = "A5:2 F#5:2 F#5:2 E5:2",
        k = "F#5:2 F#5:2 E5:2 D5:2",
    },
    form = {
        {"a", "D"}, {"b", "D"}, {"c", "G", "D"}, {"a", "D"},
        {"b", "D"}, {"e", "A7"}, {"f", "D"}, {"r", "D"},
        {"a", "D"}, {"b", "D"}, {"c", "G", "D"}, {"a", "D"},
        {"b", "D"}, {"e", "A7"}, {"f", "D"}, {"r", "D"},
        {"g", "D"}, {"h", "D"}, {"i", "G"}, {"c", "A7", "D"},
        {"g", "D"}, {"h", "D"}, {"k", "A7"}, {"f", "D"},
        {"g", "D"}, {"h", "D"}, {"i", "G"}, {"c", "A7", "D"},
        {"g", "D"}, {"h", "D"}, {"k", "A7"}, {"f", "D"},
    },
}
