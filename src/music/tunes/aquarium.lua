-- Aquarium (Saint-Saëns, The Carnival of the Animals, 1886): the
-- shimmering glass-harmonica tune over rippling A minor arpeggios.

import 'music/tunes'

Tunes.define{
    key = "aquarium",
    title = "Aquarium",
    bpm = 72, beat = 4, beats = 4,
    bars = {
        a = "A4:4 E5:8 D5:2 C5:2",
        b = "B4:2 C5:2 A4:4 E4:8",
        c = "F4:4 C5:8 B4:2 A4:2",
        d = "G#4:2 A4:2 B4:4 E4:8",
        e = "A4:4 E5:8 F5:2 E5:2",
        f = "D5:2 C5:2 B4:4 A4:4 G#4:4",
        g = "A4:4 C5:4 E5:4 A5:4",
        h = "A5:2 G#5:2 E5:2 C5:2 A4:8",
        fin = "A4:16",
    },
    form = {
        {"a", "Am"}, {"b", "Am", "E"}, {"c", "Dm"}, {"d", "E7"},
        {"a", "Am"}, {"b", "Am", "E"}, {"c", "Dm"}, {"d", "E7"},
        {"e", "Am"}, {"f", "Dm", "E"}, {"g", "Am"}, {"h", "F", "Am"},
        {"e", "Am"}, {"f", "Dm", "E"}, {"g", "Am"}, {"fin", "Am"},
    },
}
