-- Night on Bald Mountain (Mussorgsky, 1867): the witches' sabbath.
-- D minor, the whirling strings and the menacing brass theme.

import 'music/tunes'

Tunes.define{
    key = "bald mountain",
    title = "Night on Bald Mountain",
    bpm = 132, beat = 4, beats = 4,
    bars = {
        a = "D4:1 C#4:1 D4:1 E4:1 F4:1 E4:1 D4:1 C#4:1 D4:1 C#4:1 D4:1 E4:1 F4:1 E4:1 D4:1 C#4:1",
        b = "D4:8 Eb4:4 D4:4",
        c = "A4:8 Bb4:4 A4:4",
        d = "G4:2 F4:2 E4:2 F4:2 D4:8",
        e = "D5:4 C#5:2 D5:2 Eb5:4 D5:4",
        f = "C5:2 Bb4:2 A4:2 G4:2 A4:8",
        g = "F4:2 G4:2 A4:2 Bb4:2 C#5:4 A4:4",
        h = "D5:2 A4:2 F4:2 C#4:2 D4:8",
        fin = "D4:4 A3:4 D4:8",
    },
    form = {
        {"a", "Dm"}, {"a", "Dm"}, {"b", "Dm", "Eb"}, {"c", "Dm", "Bb"},
        {"b", "Dm", "Eb"}, {"d", "Gm", "Dm"}, {"a", "Dm"}, {"a", "A7"},
        {"e", "Dm", "Gm"}, {"f", "Gm", "Dm"}, {"e", "Dm", "Gm"}, {"g", "Gm", "A7"},
        {"a", "Dm"}, {"a", "Dm"}, {"b", "Dm", "Eb"}, {"c", "Dm", "Bb"},
        {"h", "Dm", "A7"}, {"fin", "Dm"},
    },
}
