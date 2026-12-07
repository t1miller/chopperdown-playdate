-- Clair de Lune (Debussy, Suite bergamasque, published 1905): the slow
-- opening in D flat, 9/8, the high line drifting down step by step.

import 'music/tunes'

Tunes.define{
    key = "clair de lune",
    title = "Clair de Lune",
    bpm = 44, beat = 6, beats = 3,
    bars = {
        a = "R:2 Ab5:16",
        b = "Ab5:6 Gb5:4 F5:2 Gb5:6",
        c = "F5:6 Eb5:4 Db5:2 Eb5:6",
        d = "Eb5:6 Db5:4 C5:2 Db5:6",
        e = "C5:6 Bb4:4 Ab4:2 Bb4:6",
        f = "Ab4:6 Bb4:6 Db5:6",
        g = "Db5:6 C5:4 Bb4:2 C5:6",
        h = "Db5:18",
    },
    form = {
        {"a", "Db"}, {"b", "Ebm7"}, {"c", "Db"}, {"d", "Gb", "Ab7"},
        {"e", "Bbm"}, {"f", "Gb"}, {"g", "Ab7"}, {"h", "Db"},
        {"a", "Db"}, {"b", "Ebm7"}, {"c", "Db"}, {"d", "Gb", "Ab7"},
        {"e", "Bbm"}, {"f", "Ebm7"}, {"g", "Ab7"}, {"h", "Db"},
    },
}
