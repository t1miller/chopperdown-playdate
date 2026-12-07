-- Scotland the Brave (traditional Scottish pipe march, 19th century):
-- the dotted 4/4 pipe tune in A, "Hark when the night is falling".

import 'music/tunes'

Tunes.define{
    key = "scotland the brave",
    title = "Scotland the Brave",
    bpm = 100, beat = 4, beats = 4,
    bars = {
        a = "A4:4 A4:3 B4:1 C#5:3 A4:1 C#5:3 E5:1",
        b = "A5:4 A5:3 G#5:1 A5:4 E5:3 C#5:1",
        c = "C#5:4 C#5:3 B4:1 C#5:3 E5:1 A4:3 C#5:1",
        d = "B4:3 C#5:1 B4:3 A4:1 F#4:4 E4:4",
        f = "B4:3 A4:1 G#4:3 B4:1 A4:8",
        g = "C#6:4 C#6:3 B5:1 A5:3 C#6:1 B5:3 A5:1",
        h = "F#5:4 A5:3 F#5:1 E5:3 C#5:1 A4:4",
        i = "C#5:4 E5:3 E5:1 F#5:3 E5:1 C#5:3 A4:1",
        j = "B4:3 C#5:1 B4:3 A4:1 B4:8",
    },
    form = {
        {"a", "A"}, {"b", "A"}, {"c", "A"}, {"d", "E7"},
        {"a", "A"}, {"b", "A"}, {"c", "A", "E"}, {"f", "E", "A"},
        {"g", "A"}, {"h", "D", "A"}, {"i", "A", "F#m"}, {"j", "E7"},
        {"g", "A"}, {"h", "D", "A"}, {"i", "A", "E"}, {"f", "E", "A"},
    },
}
