-- In the Hall of the Mountain King (Grieg, Peer Gynt, 1875): the yetis
-- creeping up on you. B minor, the famous creeping figure, then the same
-- up in F#, then back.

import 'music/tunes'

Tunes.define{
    key = "mountain king",
    title = "In the Hall of the Mountain King",
    bpm = 138, beat = 4, beats = 4,
    bars = {
        a = "B3:2 C#4:2 D4:2 E4:2 F#4:2 D4:2 F#4:4",
        b = "F4:2 C#4:2 F4:4 E4:2 C4:2 E4:4",
        c = "B3:2 C#4:2 D4:2 E4:2 F#4:2 D4:2 F#4:2 B4:2",
        d = "A4:2 F#4:2 D4:2 F#4:2 A4:8",
        e = "F#4:2 G#4:2 A#4:2 B4:2 C#5:2 A#4:2 C#5:4",
        f = "D5:2 A#4:2 D5:4 C#5:2 A#4:2 C#5:4",
        g = "F#4:2 G#4:2 A#4:2 B4:2 C#5:2 A#4:2 C#5:2 F#5:2",
        h = "E5:2 C#5:2 A#4:2 C#5:2 E5:8",
        fin = "B3:4 F#4:4 B4:8",
    },
    form = {
        {"a", "Bm"}, {"b", "F#7"}, {"c", "Bm"}, {"d", "D", "F#"},
        {"a", "Bm"}, {"b", "F#7"}, {"c", "Bm"}, {"d", "D", "F#"},
        {"e", "F#"}, {"f", "Bm", "F#"}, {"g", "F#"}, {"h", "F#7"},
        {"e", "F#"}, {"f", "Bm", "F#"}, {"g", "F#"}, {"h", "F#7"},
        {"a", "Bm"}, {"b", "F#7"}, {"c", "Bm"}, {"d", "D", "F#"},
        {"a", "Bm"}, {"b", "F#7"}, {"c", "Bm"}, {"fin", "Bm"},
    },
}
