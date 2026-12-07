---@diagnostic disable: need-check-nil -- tests reach into game objects directly; a nil there fails the test with a traceback
-- The performance logger (perf.lua): every frame timed by part, slow
-- frames caught with what took the time, the log saved to perflog.json,
-- and the graph on screen.

local gfx <const> = playdate.graphics

-- a sprite that eats `ms` of every frame's update, to make slow frames
class("SlowThing").extends(gfx.sprite)

function SlowThing:init(ms)
    SlowThing.super.init(self)
    self.ms = ms
    self:setSize(1, 1)
    self:add()
end

function SlowThing:update()
    local start = playdate.getElapsedTime()
    while (playdate.getElapsedTime() - start) * 1000 < self.ms do end
end

SimTest.add("perf: every frame is timed, part by part", function()
    local game = H.freshGame()
    H.pinHelicopter(game)
    Perf.reset()
    SimTest.waitFrames(30)
    local s = Perf.summary()
    SimTest.expect(s.frames >= 29, "frames timed: " .. s.frames)
    local names = {}
    for _, p in ipairs(s.parts) do names[p.name] = true end
    for _, name in ipairs({"gun", "player", "helicopters", "enemies+aim", "sky", "camera", "band", "hud",
            "sprites+draw", "timers"}) do
        SimTest.expect(names[name], "timed: " .. name)
    end
    SimTest.expect(s.avgWorkMS > 0, ("average %.2f ms"):format(s.avgWorkMS))
end)

SimTest.add("perf: a slow frame is caught with what took the time, and saved", function()
    local game = H.freshGame()
    H.pinHelicopter(game)
    Perf.reset()
    Debug.perfDeep = true   -- (which kinds took the time: off in normal play)
    local slow = {}
    for i = 1, 60 do slow[i] = SlowThing(0.75) end   -- 45 ms between them, the most of any kind
    SimTest.waitFrames(3)
    for _, s in ipairs(slow) do s:remove() end
    SimTest.waitFrames(2)
    local log = Perf.log()
    SimTest.expect(log.slowFrames >= 2, "slow frames caught: " .. log.slowFrames)
    Perf.printSlow(log.slow[1])   -- (the live line formats without an error)
    Perf.printSummary()
    SimTest.expect(log.overBudget >= 2, "over the 33 ms budget")
    local e = log.slow[1]
    SimTest.expect(e.workMS > 40, ("its time: %.1f ms"):format(e.workMS))
    SimTest.expect(e.sections["sprites+draw"] > 40, "put down to the sprites' updates")
    SimTest.expect(e.kinds:find("SlowThing", 1, true) ~= nil, "the kinds of sprite about: " .. e.kinds)
    SimTest.expect(e.classes and e.classes:find("SlowThing:update", 1, true) ~= nil,
        "and which kinds took the time: " .. tostring(e.classes))
    SimTest.expectEq(e.level, game.levelName, "where it happened")
    SimTest.expect(e.wave ~= nil and e.sprites > 0 and e.memKB > 0, "wave, sprites, memory")
    Perf.save()
    local saved = playdate.datastore.read("perflog")
    SimTest.expect(saved ~= nil and saved.slowFrames == log.slowFrames, "saved to perflog.json")
    SimTest.expect(saved.summary and #saved.summary.parts > 0, "with a summary")
    -- the graph
    Debug.perfGraph = true
    SimTest.waitFrames(5)
    SimTest.screenshot("perf_graph")
    Debug.perfGraph = false
    -- and it can be switched off
    Debug.perfLogging = false
    local frames = Perf.summary().frames
    SimTest.waitFrames(5)
    SimTest.expectEq(Perf.summary().frames, frames, "off: nothing timed")
    Debug.perfLogging = true
    Debug.perfDeep = false
end)
