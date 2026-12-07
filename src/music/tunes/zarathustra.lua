-- Also sprach Zarathustra (Richard Strauss, 1896): the sunrise fanfare.
-- C, G, C on the trumpets, the chord swelling major to minor and back,
-- the timpani pounding C and G, and the climb to the great C major.

import 'music/tunes'

Tunes.define{
    key = "zarathustra",
    title = "Also sprach Zarathustra",
    bpm = 66, beat = 4, beats = 4,
    bars = {
        call = "C4:4 G4:4 C5:8",
        majmin = "E5:8 Eb5:8",
        minmaj = "Eb5:8 E5:8",
        timp = "C4:2 G3:2 C4:2 G3:2 C4:2 G3:2 C4:2 G3:2",
        climbA = "E5:8 F5:8",
        climbB = "G5:8 A5:8",
        climbC = "B5:8 C6:8",
        top = "C6:16",
        fin = "C5:4 G4:4 C4:8",
    },
    form = {
        {"call", "C"}, {"majmin", "C", "Cm"}, {"timp", "C"}, {"timp", "C"},
        {"call", "C"}, {"minmaj", "Cm", "C"}, {"timp", "C"}, {"timp", "C"},
        {"call", "C"}, {"climbA", "C", "F"}, {"climbB", "G", "Am"}, {"climbC", "G", "C"},
        {"top", "C"}, {"timp", "C"}, {"timp", "C"}, {"fin", "C"},
    },
}
