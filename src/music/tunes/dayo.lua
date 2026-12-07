-- Day-O (the Banana Boat Song): the traditional Jamaican work song of the
-- dock hands loading bananas at night, made famous in 1956. C major,
-- the "Day-o" calls, then "Come mister tally man, tally me banana".

import 'music/tunes'

Tunes.define{
    key = "day o",
    title = "Day-O (The Banana Boat Song)",
    bpm = 120, beat = 4, beats = 4,
    bars = {
        call = "E5:8 C5:8",
        call2 = "E5:4 F5:2 E5:2 D5:2 E5:2 C5:4",
        day = "G4:2 G4:2 C5:2 C5:2 E5:2 D5:2 C5:2 D5:2",
        home = "C5:16",
        work = "E5:2 E5:2 E5:2 D5:2 C5:2 D5:2 E5:4",
        tally = "G4:2 C5:1 C5:1 C5:2 C5:2 A4:2 C5:2 C5:4",
        tally2 = "G4:2 D5:1 D5:1 D5:2 D5:2 B4:2 D5:2 D5:4",
    },
    form = {
        {"call", "C"}, {"call2", "C", "G7"}, {"day", "G7", "C"}, {"home", "C"},
        {"call", "C"}, {"call2", "C", "G7"}, {"day", "G7", "C"}, {"home", "C"},
        {"work", "C"}, {"day", "G7", "C"}, {"work", "C"}, {"home", "C"},
        {"tally", "C"}, {"day", "G7", "C"}, {"tally2", "G7"}, {"home", "C"},
    },
}
