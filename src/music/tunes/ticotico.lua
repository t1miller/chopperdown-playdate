-- Tico-Tico no Fubá (Zequinha de Abreu, 1917): the Brazilian choro, the
-- main theme in A minor, the chattering half-step figure over Am and E7,
-- then the turn to D minor and home.

import 'music/tunes'

Tunes.define{
    key = "tico tico",
    title = "Tico-Tico no Fubá",
    bpm = 112, beat = 4, beats = 2,
    bars = {
        a = "E5:1 D#5:1 E5:1 D#5:1 E5:2 C5:2",
        b = "A4:1 G#4:1 A4:1 B4:1 C5:2 E5:2",
        c = "D5:1 C#5:1 D5:1 C#5:1 D5:2 B4:2",
        d = "G#4:1 F#4:1 G#4:1 A4:1 B4:2 D5:2",
        e = "C5:1 B4:1 C5:1 D5:1 E5:2 A4:2",
        f = "D5:1 C#5:1 D5:1 C#5:1 D5:2 F5:2",
        g = "A5:1 G#5:1 A5:1 G#5:1 A5:2 F5:2",
        h = "E5:1 D5:1 C5:1 B4:1 G#4:2 B4:2",
        fin = "A4:2 E4:2 A4:4",
    },
    form = {
        {"a", "Am"}, {"b", "Am"}, {"c", "E7"}, {"d", "E7"},
        {"c", "E7"}, {"d", "E7"}, {"e", "Am"}, {"fin", "Am"},
        {"a", "Am"}, {"b", "Am"}, {"c", "E7"}, {"d", "E7"},
        {"f", "Dm"}, {"g", "Dm"}, {"h", "E7"}, {"fin", "Am"},
    },
}
