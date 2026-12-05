-- Shared setup for unit tests that run with plain Lua 5.4 (no Simulator).
--
--   * load(path) runs a file from src/, translating Playdate's compound
--     assignment operators (a += b) into standard Lua first
--   * a small fake `playdate` API: a controllable clock, an in-memory
--     datastore, and image loading that only checks the file exists
--   * class(), table.shallowcopy() like Playdate's CoreLibs
--   * check helpers that count failures and set the exit code

local T = {}

-- Run from the repo root (tests/run_unit_tests.sh does this).
local SRC = "src/"

-- ---------------------------------------------------------------- loader

-- "  self.x += 3 -- note" -> "  self.x = self.x + (3) -- note"
local function translateLine(line)
    local indent, target, op, rest = line:match("^(%s*)([%w_%.%[%]\"']+)%s*([%+%-%*/%%])=%s*(.*)$")
    if not indent or op == "=" then
        return line
    end
    local expr, comment = rest:match("^(.-)%s*(%-%-.*)$")
    expr = expr or rest
    return ("%s%s = %s %s (%s)%s"):format(indent, target, target, op, expr, comment and (" " .. comment) or "")
end

function T.translate(source)
    local out = {}
    for line in (source .. "\n"):gmatch("(.-)\n") do
        out[#out + 1] = translateLine(line)
    end
    return table.concat(out, "\n")
end

function T.load(path)
    local file = assert(io.open(SRC .. path, "r"), "missing source file: " .. SRC .. path)
    local source = file:read("a")
    file:close()
    local chunk, err = load(T.translate(source), "@" .. SRC .. path)
    assert(chunk, err)
    chunk()
end

function T.fileExists(path)
    local f = io.open(path, "r")
    if f then f:close() return true end
    return false
end

-- --------------------------------------------------------- fake Playdate

-- `import` is resolved by pdc at build time; tests load files explicitly.
function import() end

-- Playdate-style classes: class("Name").extends(Parent) defines global Name.
function class(name)
    return {
        extends = function(parent)
            parent = parent or Object   -- like Playdate: no parent means Object
            local cls = {}
            cls.__index = cls
            cls.super = parent
            cls.className = name
            setmetatable(cls, {
                __index = parent,
                __call = function(c, ...)
                    local obj = setmetatable({}, c)
                    if obj.init then obj:init(...) end
                    return obj
                end,
            })
            _G[name] = cls
            return cls
        end,
    }
end
Object = {init = function() end}

function table.shallowcopy(source)
    local copy = {}
    for k, v in pairs(source) do copy[k] = v end
    return copy
end

T.clockMS = 0
T.datastore = nil
T.datastoreWrites = 0

local fakeImage = {
    getSize = function() return 10, 10 end,
}
fakeImage.__index = fakeImage

-- image loading only verifies that the PNG exists in src/
local function imagePathExists(path, isTable)
    if isTable then
        -- imagetables are named <path>-table-<w>-<h>.png
        local dir, base = path:match("^(.-)([^/]+)$")
        local p = io.popen('ls "' .. SRC .. dir .. '" 2>/dev/null')
        local listing = p:read("a")
        p:close()
        local escaped = base:gsub("%p", "%%%0")
        return listing:match("\n?" .. escaped .. "%-table%-%d+%-%d+%.png") ~= nil
    end
    return T.fileExists(SRC .. path .. ".png")
end

playdate = {
    getCurrentTimeMilliseconds = function() return T.clockMS end,
    datastore = {
        read = function() return T.datastore end,
        write = function(data)
            T.datastoreWrites = T.datastoreWrites + 1
            T.datastore = data
        end,
    },
    display = {getSize = function() return 400, 240 end},
    geometry = {point = {new = function(x, y) return {x = x, y = y} end}},
    easingFunctions = setmetatable({}, {__index = function() return function() end end}),
    graphics = {
        kColorBlack = 0, kColorWhite = 1,
        image = {
            new = function(path)
                if imagePathExists(path, false) then return setmetatable({}, fakeImage) end
                return nil
            end,
        },
        imagetable = {
            new = function(path)
                if imagePathExists(path, true) then return setmetatable({}, fakeImage) end
                return nil
            end,
        },
    },
}

-- ---------------------------------------------------------------- checks

T.checks, T.failures = 0, 0

function T.check(condition, name)
    T.checks = T.checks + 1
    if not condition then
        T.failures = T.failures + 1
        print("FAIL " .. name)
    end
end

function T.eq(actual, expected, name)
    T.checks = T.checks + 1
    if actual ~= expected then
        T.failures = T.failures + 1
        print(("FAIL %s: got %s, expected %s"):format(name, tostring(actual), tostring(expected)))
    end
end

function T.near(actual, expected, tolerance, name)
    T.check(math.abs(actual - expected) <= tolerance,
        ("%s: got %s, expected %s ± %s"):format(name, tostring(actual), tostring(expected), tostring(tolerance)))
end

-- expects fn to raise an error
function T.errors(fn, name)
    T.check(not pcall(fn), name .. " (expected an error)")
end

function T.done()
    print(("%d checks, %d failures"):format(T.checks, T.failures))
    os.exit(T.failures == 0 and 0 or 1)
end

return T
