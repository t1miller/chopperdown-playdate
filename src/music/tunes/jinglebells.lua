-- Jingle Bells (James Lord Pierpont, 1857): the sleigh song, verse
-- ("Dashing through the snow") and chorus, in G major.

import 'music/tunes'

Tunes.define{
    key = "jingle bells",
    title = "Jingle Bells",
    bpm = 132, beat = 4, beats = 4,
    bars = {
        v1 = "D4:4 B4:4 A4:4 G4:4",
        v2 = "D4:12 D4:2 D4:2",
        v4 = "E4:16",
        v5 = "E4:4 C5:4 B4:4 A4:4",
        v6 = "F#4:16",
        v7 = "D5:4 D5:4 C5:4 A4:4",
        v8 = "B4:16",
        v12 = "E4:12 E4:4",
        v14 = "D5:4 D5:4 D5:4 D5:4",
        v15 = "E5:4 D5:4 C5:4 A4:4",
        v16 = "G4:8 D5:8",
        c1 = "B4:4 B4:4 B4:8",
        c3 = "B4:4 D5:4 G4:6 A4:2",
        c4 = "B4:16",
        c5 = "C5:4 C5:4 C5:6 C5:2",
        c6 = "C5:4 B4:4 B4:4 B4:2 B4:2",
        c7 = "B4:4 A4:4 A4:4 B4:4",
        c8 = "A4:8 D5:8",
        c15 = "D5:4 D5:4 C5:4 A4:4",
        c16 = "G4:16",
    },
    form = {
        {"v1", "G"}, {"v2", "G"}, {"v1", "G"}, {"v4", "C"},
        {"v5", "C"}, {"v6", "D"}, {"v7", "D7"}, {"v8", "G"},
        {"v1", "G"}, {"v2", "G"}, {"v1", "G"}, {"v12", "C"},
        {"v5", "C"}, {"v14", "D7"}, {"v15", "D7"}, {"v16", "G", "D7"},
        {"c1", "G"}, {"c1", "G"}, {"c3", "G"}, {"c4", "G"},
        {"c5", "C"}, {"c6", "G"}, {"c7", "G", "A7"}, {"c8", "D7"},
        {"c1", "G"}, {"c1", "G"}, {"c3", "G"}, {"c4", "G"},
        {"c5", "C"}, {"c6", "G"}, {"c15", "D7"}, {"c16", "G"},
    },
}
