-- The Skaters' Waltz (Les Patineurs, Émile Waldteufel, 1882): the main
-- waltz theme in A major, 3/4, the long gliding notes swinging over A and
-- E7.

import 'music/tunes'

Tunes.define{
    key = "skaters waltz",
    title = "The Skaters' Waltz",
    bpm = 160, beat = 4, beats = 3,
    bars = {
        a = "C#5:12",
        b = "C#5:4 D5:4 E5:4",
        c = "A5:12",
        d = "G#5:4 F#5:4 E5:4",
        e = "B4:12",
        f = "B4:4 C#5:4 D5:4",
        g = "G#5:12",
        h = "F#5:4 E5:4 D5:4",
        i = "C#5:8 E5:4",
        j = "A4:12",
        k = "D5:4 F#5:4 A5:4",
        l = "B4:4 C#5:4 B4:4",
    },
    form = {
        {"a", "A"}, {"b", "A"}, {"c", "A"}, {"d", "A"},
        {"e", "E7"}, {"f", "E7"}, {"g", "E7"}, {"h", "E7"},
        {"a", "A"}, {"b", "A"}, {"c", "A"}, {"d", "A"},
        {"k", "D"}, {"i", "A"}, {"l", "E7"}, {"j", "A"},
    },
}
