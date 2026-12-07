-- The Elephant, from Saint-Saëns's Carnival of the Animals (1886): the
-- double bass lumbering through a waltz. E-flat major, 3/4, the heavy
-- arpeggio climb and the stepping-down answer.

import 'music/tunes'

Tunes.define{
    key = "elephant",
    title = "The Elephant (Carnival of the Animals)",
    bpm = 132, beat = 4, beats = 3,
    bars = {
        a = "Eb4:4 G4:4 Bb4:4",
        b = "Eb5:6 D5:2 C5:2 Bb4:2",
        c = "Ab4:4 F4:4 D4:4",
        d = "Bb4:6 Ab4:2 G4:2 F4:2",
        e = "G4:4 Bb4:4 Eb5:4",
        f = "G5:6 F5:2 Eb5:2 D5:2",
        g = "C5:4 Ab4:4 F4:4",
        h = "Eb4:12",
        i = "D4:4 F4:4 Bb4:4",
        j = "D5:6 C5:2 Bb4:2 Ab4:2",
    },
    form = {
        {"a", "Eb"}, {"b", "Eb"}, {"c", "Bb7"}, {"d", "Bb7"},
        {"e", "Eb"}, {"f", "Eb"}, {"g", "Ab", "Bb7"}, {"h", "Eb"},
        {"i", "Bb"}, {"j", "Bb7"}, {"a", "Eb"}, {"b", "Eb"},
        {"c", "Bb7"}, {"d", "Bb7"}, {"g", "Ab", "Bb7"}, {"h", "Eb"},
    },
}
