-- Hey Diddle Diddle (traditional nursery rhyme, 18th century): the cat
-- and the fiddle, the cow jumping over the moon. F major, 6/8.

import 'music/tunes'

Tunes.define{
    key = "hey diddle diddle",
    title = "Hey Diddle Diddle",
    bpm = 100, beat = 6, beats = 2,
    bars = {
        a = "C5:4 A4:2 A4:4 C5:2",       -- Hey diddle diddle, the
        b = "Bb4:4 G4:2 G4:4 Bb4:2",     -- cat and the fiddle, the
        c = "A4:4 F4:2 C5:4 C5:2",       -- fiddle, the cow
        d = "F5:4 D5:2 C5:4 A4:2",       -- jumped over the
        e = "G4:4 E4:2 F4:6",            -- moon
        f = "C5:2 C5:2 C5:2 D5:4 C5:2",  -- the little dog laughed to
        g = "A4:2 Bb4:2 G4:2 C5:6",      -- see such sport
        h = "C5:2 C5:2 A4:2 F5:4 D5:2",  -- and the dish ran a-
        i = "C5:4 A4:2 G4:4 E4:2",       -- way with the
        j = "F4:12",                     -- spoon
    },
    form = {
        {"a", "F"}, {"b", "C7"}, {"c", "F"}, {"d", "Bb", "F"}, {"e", "C7", "F"},
        {"f", "F", "Bb"}, {"g", "C7"}, {"h", "F", "Bb"}, {"i", "F", "C7"}, {"j", "F"},
        {"a", "F"}, {"b", "C7"}, {"c", "F"}, {"d", "Bb", "F"}, {"e", "C7", "F"},
        {"f", "F", "Bb"}, {"g", "C7"}, {"h", "F", "Bb"}, {"i", "F", "C7"}, {"j", "F"},
    },
}
