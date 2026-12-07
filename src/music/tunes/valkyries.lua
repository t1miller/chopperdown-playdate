-- Ride of the Valkyries (Wagner, Die Walkure, 1856): the galloping 9/8
-- call, dotted eighth, sixteenth, eighth into a long note, climbing the
-- B minor chord, then in D and A, and home.

import 'music/tunes'

Tunes.define{
    key = "valkyries",
    title = "Ride of the Valkyries",
    bpm = 100, beat = 6, beats = 3,
    bars = {
        a = "B4:3 F#4:1 B4:2 D5:12",
        b = "D5:3 B4:1 D5:2 F#5:12",
        c = "F#5:3 D5:1 F#5:2 A5:12",
        x = "A5:6 F#5:6 D5:6",
        e = "D5:3 A4:1 D5:2 F#5:12",
        f = "F#5:3 D5:1 F#5:2 A5:12",
        g = "A5:3 E5:1 A5:2 C#6:12",
        h = "C#6:3 A5:1 E5:2 G5:6 E5:6",
        y = "E5:3 C#5:1 E5:2 G5:12",
        z = "F#5:6 E5:3 D5:1 C#5:2 F#5:6",
        fin = "D5:3 B4:1 D5:2 B4:12",
    },
    form = {
        {"a", "Bm"}, {"b", "Bm"}, {"c", "D"}, {"x", "D", "A7"},
        {"e", "D"}, {"f", "D"}, {"g", "A"}, {"h", "A7"},
        {"a", "Bm"}, {"b", "Bm"}, {"c", "D"}, {"x", "D", "A7"},
        {"y", "A7"}, {"z", "Bm", "F#7"}, {"a", "Bm"}, {"fin", "Bm"},
    },
}
