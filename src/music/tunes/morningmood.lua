-- Morning Mood (Grieg, Peer Gynt, 1875): the flute's sunrise in E major,
-- 6/8, rocking down the pentatonic and climbing to the top, twice.

import 'music/tunes'

Tunes.define{
    key = "morning mood",
    title = "Morning Mood",
    bpm = 66, beat = 6, beats = 2,
    bars = {
        a = "G#5:4 E5:2 D#5:4 C#5:2",
        b = "B4:4 C#5:2 D#5:4 G#5:2",
        c = "E5:4 D#5:2 C#5:4 B4:2",
        d = "C#5:4 D#5:2 E5:4 C#5:2",
        e = "D#5:4 E5:2 G#5:4 E5:2",
        f = "G#5:4 B5:2 G#5:4 B5:2",
        g = "C#6:4 B5:2 G#5:4 B5:2",
        h = "C#6:4 B5:2 G#5:4 E5:2",
        half = "B5:12",
        home = "E5:12",
    },
    form = {
        {"a", "E"}, {"b", "B"}, {"c", "E"}, {"d", "A"},
        {"e", "B7", "E"}, {"f", "E"}, {"g", "A", "E"}, {"half", "B7"},
        {"a", "E"}, {"b", "B"}, {"c", "E"}, {"d", "A"},
        {"e", "B7", "E"}, {"f", "E"}, {"h", "A", "B7"}, {"home", "E"},
    },
}
