-- Tests for src/save.lua (high score and settings).
--   lua tests/unit/save_test.lua   (from the repo root)

package.path = "tests/unit/?.lua;" .. package.path
local T = require("support")

-- first launch: nothing saved yet
T.datastore = nil
T.load("save.lua")
T.eq(Save.get("highScore"), 0, "default high score")
T.eq(Save.get("soundEnabled"), true, "sound on by default")
T.eq(T.datastoreWrites, 0, "reading defaults doesn't write")

T.eq(Save.submitScore(0), false, "0 is not a new best")
T.eq(Save.submitScore(4), true, "4 beats 0")
T.eq(Save.get("highScore"), 4, "best is 4")
T.eq(T.datastore.highScore, 4, "best was written to the datastore")
T.eq(Save.submitScore(3), false, "3 doesn't beat 4")
T.eq(Save.submitScore(4), false, "a tie isn't a new best")
T.eq(Save.get("highScore"), 4, "best still 4")

local writes = T.datastoreWrites
Save.set("soundEnabled", true)
T.eq(T.datastoreWrites, writes, "setting an unchanged value doesn't write")
Save.set("soundEnabled", false)
T.eq(T.datastoreWrites, writes + 1, "changing a value writes once")

-- next launch reads what was saved, and fills in settings added later
T.datastore = {highScore = 9}
T.load("save.lua")
T.eq(Save.get("highScore"), 9, "loads saved best")
T.eq(Save.get("soundEnabled"), true, "missing setting gets its default")

T.done()
