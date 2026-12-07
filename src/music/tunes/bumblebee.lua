-- Flight of the Bumblebee (Rimsky-Korsakov, The Tale of Tsar Saltan,
-- 1900): the buzzing chromatic sixteenth-note theme, A minor, then up in
-- D minor, a run down and back.

import 'music/tunes'

Tunes.define{
    key = "bumblebee",
    title = "Flight of the Bumblebee",
    bpm = 150, beat = 4, beats = 4,
    bars = {
        a = "A4:1 G#4:1 G4:1 F#4:1 F4:1 Bb4:1 A4:1 G#4:1 A4:1 G#4:1 G4:1 F#4:1 F4:1 F#4:1 G4:1 G#4:1",
        b = "A4:1 G#4:1 G4:1 F#4:1 F4:1 Bb4:1 A4:1 G#4:1 A4:1 A#4:1 B4:1 C5:1 C#5:1 D5:1 D#5:1 E5:1",
        c = "E5:1 D#5:1 D5:1 C#5:1 D5:1 C#5:1 C5:1 B4:1 C5:1 B4:1 Bb4:1 A4:1 G#4:1 G4:1 F#4:1 F4:1",
        d = "E4:1 F4:1 E4:1 D#4:1 E4:1 F4:1 F#4:1 G4:1 G#4:1 A4:1 A#4:1 B4:1 C5:1 C#5:1 D5:1 D#5:1",
        e = "D5:1 C#5:1 C5:1 B4:1 Bb4:1 Eb5:1 D5:1 C#5:1 D5:1 C#5:1 C5:1 B4:1 Bb4:1 B4:1 C5:1 C#5:1",
        f = "D5:1 C#5:1 C5:1 B4:1 Bb4:1 Eb5:1 D5:1 C#5:1 D5:1 D#5:1 E5:1 F5:1 F#5:1 G5:1 G#5:1 A5:1",
        g = "A5:1 G#5:1 G5:1 F#5:1 G5:1 F#5:1 F5:1 E5:1 F5:1 E5:1 Eb5:1 D5:1 C#5:1 C5:1 B4:1 Bb4:1",
        h = "A4:1 G#4:1 G4:1 F#4:1 F4:1 E4:1 D#4:1 D4:1 C#4:1 D4:1 D#4:1 E4:1 F4:1 F#4:1 G4:1 G#4:1",
        fin = "A4:2 G#4:1 A4:1 E4:4 A3:8",
    },
    form = {
        {"a", "Am", "E7"}, {"b", "Am", "E7"}, {"a", "Am", "E7"}, {"b", "Am", "E7"},
        {"c", "E7"}, {"d", "E7"}, {"c", "E7"}, {"d", "E7"},
        {"e", "Dm", "A7"}, {"f", "Dm", "A7"}, {"g", "Dm", "A7"}, {"h", "Dm", "E7"},
        {"a", "Am", "E7"}, {"b", "Am", "E7"}, {"c", "E7"}, {"fin", "Am"},
    },
}
