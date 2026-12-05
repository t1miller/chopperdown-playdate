-- Tests for src/save.lua (high score and settings).
--   lua tests/unit/save_test.lua   (from the repo root)

---@diagnostic disable-next-line: undefined-global -- desktop Lua
package.path = "tests/unit/?.lua;" .. package.path
---@diagnostic disable-next-line: undefined-global -- desktop Lua
local T = require("support")

-- first launch: nothing saved yet
T.datastore = nil
T.load("save.lua")
T.eq(Save.get("bestScore"), 0, "default best score")
T.eq(Save.get("audio"), "music", "music only by default (sound effects off)")
T.eq(Save.get("band"), 0, "no creatures in the cave yet")
T.eq(T.datastoreWrites, 0, "reading defaults doesn't write")

T.eq(Save.submitScore(0), false, "0 is not a new best")
T.eq(Save.submitScore(4), true, "4 beats 0")
T.eq(Save.get("bestScore"), 4, "best is 4")
T.eq(T.datastore.bestScore, 4, "best was written to the datastore")
T.eq(Save.submitScore(3), false, "3 doesn't beat 4")
T.eq(Save.submitScore(4), false, "a tie isn't a new best")
T.eq(Save.get("bestScore"), 4, "best still 4")

local writes = T.datastoreWrites
Save.set("audio", "music")
T.eq(T.datastoreWrites, writes, "setting an unchanged value doesn't write")
Save.set("audio", "all")
T.eq(T.datastoreWrites, writes + 1, "changing a value writes once")

-- next launch reads what was saved, and fills in settings added later
T.datastore = {bestScore = 9}
T.load("save.lua")
T.eq(Save.get("bestScore"), 9, "loads saved best")
T.eq(Save.get("audio"), "music", "missing setting gets its default")

-- the old sound on/off setting becomes the audio option, then goes
T.datastore = {soundOn = true}
T.load("save.lua")
T.eq(Save.get("audio"), "all", "sound was on: music and effects")
T.eq(T.datastore.soundOn, nil, "old setting removed")
T.datastore = {soundOn = false}
T.load("save.lua")
T.eq(Save.get("audio"), "music", "sound was off: music only")


-- an older version's save: legacy keys are deleted (and written back once)
T.datastore = {highScore = 12, soundEnabled = true, bestScore = 500, stats = {kills = 3}}
local before = T.datastoreWrites
T.load("save.lua")
T.eq(T.datastore.highScore, nil, "legacy highScore removed")
T.eq(T.datastore.soundEnabled, nil, "legacy soundEnabled removed")
T.eq(Save.get("bestScore"), 500, "current data kept")
T.eq(Save.get("stats").kills, 3, "stats kept")
T.eq(T.datastoreWrites, before + 1, "cleaned save written back once")
before = T.datastoreWrites
T.load("save.lua")
T.eq(T.datastoreWrites, before, "a clean save isn't rewritten")

T.done()
