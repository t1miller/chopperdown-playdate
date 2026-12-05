-- SimTest: a tiny test framework that runs inside the Playdate Simulator
-- (same design as the one in the Chess project).
--
-- Tests run one after another in a coroutine that is resumed once per
-- frame, so a test can wait for the game with SimTest.waitUntil /
-- SimTest.waitFrames.
--
-- Buttons are scripted: this file replaces playdate.buttonIsPressed and
-- buttonJustPressed, so it must be imported before any game code (the game
-- caches those functions in locals when it loads).
--
-- Results go to results.json in the Simulator's Disk/Data/<bundleID>/
-- folder. When an output directory is passed on the Simulator command line,
-- screenshots are saved there and the Simulator quits when the tests end.
-- tests/run_sim_tests.sh does all of this.

local gfx <const> = playdate.graphics
local now <const> = playdate.getCurrentTimeMilliseconds

SimTest = {
    tests = {},
    results = {},
    log = {},
    outDir = playdate.argv and playdate.argv[2] or nil,
    -- run only tests whose name contains this (SIM_TEST_FILTER in the runner)
    filter = playdate.argv and playdate.argv[3] ~= "" and playdate.argv[3] or nil,
    finished = false,
    game = nil,   -- the Game being driven; main.lua updates it each frame
    held = {},    -- buttons held down
    just = {},    -- buttons pressed this frame
}

-- ----------------------------------------------------------- fake buttons

playdate.buttonIsPressed = function(button) return SimTest.held[button] == true end
playdate.buttonJustPressed = function(button) return SimTest.just[button] == true end

-- Input handlers (the game-over screen, the debug panel) are kept in a Lua
-- stack instead of being registered with the system, so real button
-- presses in the test Simulator's window (say, keys meant for another
-- window) can't reach them. Tests call the handlers directly.
local handlerStack = {}
playdate.inputHandlers.push = function(handler) handlerStack[#handlerStack + 1] = handler end
playdate.inputHandlers.pop = function() handlerStack[#handlerStack] = nil end

function SimTest.hold(button)
    SimTest.held[button] = true
end

function SimTest.release(button)
    SimTest.held[button] = false
end

function SimTest.releaseAll()
    SimTest.held = {}
    SimTest.just = {}
end

-- press for one frame
function SimTest.tap(button)
    SimTest.just[button] = true
    SimTest.held[button] = true
    SimTest.waitFrames(1)
    SimTest.held[button] = false
end

-- hold a button for n frames, then let go
function SimTest.holdFor(button, frames)
    SimTest.just[button] = true
    SimTest.held[button] = true
    SimTest.waitFrames(frames)
    SimTest.held[button] = false
end

-- ------------------------------------------------------------------ tests

function SimTest.add(name, fn)
    if SimTest.filter and not name:find(SimTest.filter, 1, true) then return end
    table.insert(SimTest.tests, {name = name, fn = fn})
end

function SimTest.print(msg)
    table.insert(SimTest.log, tostring(msg))
    print(msg)
end

function SimTest.waitFrames(n)
    for _ = 1, n do
        coroutine.yield()
    end
end

-- waits up to `frames` frames (frame-based so a slow machine doesn't time out)
function SimTest.waitUntil(condition, frames, description)
    for _ = 1, frames do
        if condition() then return end
        coroutine.yield()
    end
    if not condition() then
        error("gave up after " .. frames .. " frames waiting for " .. (description or "condition"), 2)
    end
end

function SimTest.expect(condition, description)
    if not condition then
        error("expected " .. description, 2)
    end
end

function SimTest.expectEq(actual, expected, description)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(description, tostring(expected), tostring(actual)), 2)
    end
end

-- save the current screen as <outDir>/<name>.png (Simulator only)
function SimTest.screenshot(name)
    SimTest.waitFrames(1)   -- let the sprites draw the latest state
    if SimTest.outDir and playdate.simulator then
        playdate.simulator.writeToFile(gfx.getDisplayImage(), SimTest.outDir .. "/" .. name .. ".png")
    end
end

local function writeResults(fatalError)
    local passed, failed = 0, 0
    for _, r in ipairs(SimTest.results) do
        if r.passed then passed += 1 else failed += 1 end
    end
    playdate.datastore.write({
        passed = passed,
        failed = failed,
        total = #SimTest.tests,
        fatalError = fatalError,
        results = SimTest.results,
        log = SimTest.log,
    }, "results", true)
end

local function runAll()
    for _, test in ipairs(SimTest.tests) do
        SimTest.releaseAll()
        local start = now()
        -- xpcall keeps the traceback; yielding inside it is fine in Lua 5.4
        local ok, err = xpcall(test.fn, debug.traceback)
        table.insert(SimTest.results, {
            name = test.name,
            passed = ok,
            error = (not ok) and tostring(err) or nil,
            ms = now() - start,
        })
        SimTest.print((ok and "PASS " or "FAIL ") .. test.name .. ((not ok) and ("\n" .. tostring(err)) or ""))
    end
end

local runner = nil

-- call once per frame from playdate.update, after the game has updated
function SimTest.update()
    if SimTest.finished then
        return
    end
    SimTest.just = {}   -- a tap lasts exactly one frame
    if runner == nil then
        runner = coroutine.create(runAll)
    end
    local ok, err = coroutine.resume(runner)
    if not ok then
        SimTest.fail(debug.traceback(runner, tostring(err)))
        return
    end
    if coroutine.status(runner) == "dead" then
        SimTest.finish()
    end
end

function SimTest.finish(fatalError)
    if SimTest.finished then
        return
    end
    SimTest.finished = true
    writeResults(fatalError)
    if SimTest.outDir and playdate.simulator then
        playdate.simulator.exit()
    end
end

-- an error outside a test (e.g. in a sprite update) ends the run
function SimTest.fail(message)
    SimTest.print("FATAL " .. tostring(message))
    SimTest.finish(tostring(message))
end
