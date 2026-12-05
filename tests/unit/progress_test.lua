-- Stats, unlocks, modifiers and the daily seed.
--   lua tests/unit/progress_test.lua   (from the repo root)

---@diagnostic disable-next-line: undefined-global -- desktop Lua
package.path = "tests/unit/?.lua;" .. package.path
---@diagnostic disable-next-line: undefined-global -- desktop Lua
local T = require("support")

T.load("progress.lua")

-- merging runs
local run = Progress.newRun()
run.kills, run.harpoonKills, run.wave, run.score = 6, 1, 2, 1200
local stats = Progress.merge(nil, run)
T.eq(stats.kills, 6, "kills counted")
T.eq(stats.bestWave, 2, "best wave")
T.eq(stats.bestScore, 1200, "best score")
T.eq(stats.runs, 1, "one run")
local run2 = Progress.newRun()
run2.kills, run2.harpoonKills, run2.wave, run2.score = 4, 2, 1, 800
stats = Progress.merge(stats, run2)
T.eq(stats.kills, 10, "kills add up")
T.eq(stats.harpoonKills, 3, "harpoon kills add up")
T.eq(stats.bestWave, 2, "best wave keeps the higher")
T.eq(stats.bestScore, 1200, "best score keeps the higher")
T.eq(stats.runs, 2, "two runs")

-- unlocks
local fresh = {}
T.eq(Progress.isUnlocked("MACHINE_GUN", fresh), true, "non-unlockables are always available")
T.eq(Progress.isUnlocked("standard", fresh), true, "standard modifier always available")
T.eq(Progress.isUnlocked("UZI", fresh), false, "uzis locked at first")
T.eq(Progress.isUnlocked("UZI", stats), true, "uzis after reaching wave 2")
T.eq(Progress.isUnlocked("SPEAR", stats), true, "harpoon after 3 harpoon kills")
T.eq(Progress.isUnlocked("RPG", stats), false, "rpg still locked")
local spear
for _, u in ipairs(Progress.UNLOCKS) do if u.id == "SPEAR" then spear = u end end
T.eq(Progress.progressText(spear, {harpoonKills = 2}), "2/3", "progress text")
T.eq(Progress.progressText(spear, {harpoonKills = 9}), "3/3", "progress text caps")

local news = Progress.newlyUnlocked({}, stats)
local ids = {}
for _, u in ipairs(news) do ids[#ids + 1] = u.id end
T.eq(table.concat(ids, ","), "UZI,SPEAR", "newly unlocked after these runs")
T.eq(#Progress.newlyUnlocked(stats, stats), 0, "nothing new without progress")

local nextOne = Progress.nextUnlock({kills = 20, bestWave = 1})
T.eq(nextOne.id, "SHOTGUN", "next unlock is the one closest to done (20/25 kills)")
local everything = {kills = 999, harpoonKills = 999, airborneKills = 999, bossKills = 9, soldiers = 99, bestWave = 99, bestScore = 1e9}
T.eq(Progress.nextUnlock(everything), nil, "nothing left once all are unlocked")

-- every unlock points at something real
local weapons = {}
for _, w in ipairs(Progress.WEAPONS) do weapons[w] = true end
for _, u in ipairs(Progress.UNLOCKS) do
    if u.type == "weapon" then T.check(weapons[u.id], u.id .. " is a starting weapon option") end
    if u.type == "modifier" then T.check(Progress.modifier(u.id).id == u.id, u.id .. " is a modifier") end
    T.check(u.goal and u.label and u.stat and u.need, u.id .. " fully described")
end
for _, m in ipairs(Progress.MODIFIERS) do
    T.check(m.id == "standard" or not Progress.isUnlocked(m.id, fresh), m.label .. " starts locked")
end

-- modifiers
T.eq(Progress.modifier("glass").damage, 3, "glass cannon damage")
T.eq(Progress.modifier("glass").maxHealth, 50, "glass cannon health")
T.eq(Progress.modifier("nocrates").crates, false, "no crates")
T.eq(Progress.modifier("nope").id, "standard", "unknown falls back to standard")

-- daily seed
T.eq(Progress.dailySeed(2026, 12, 4), 20261204, "daily seed")
T.check(Progress.dailySeed(2026, 12, 4) ~= Progress.dailySeed(2026, 12, 5), "changes every day")

T.done()
