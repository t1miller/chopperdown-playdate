-- Loads the game the way the Playdate does: start at src/main.lua and run
-- each `import` in order, each file only once. Catches a file that uses a
-- global (like GUN_NAMES) at load time before the file defining it has been
-- imported. pdc only checks syntax, so this would otherwise crash at launch.
--   lua tests/unit/load_order_test.lua   (from the repo root)

---@diagnostic disable-next-line: undefined-global -- desktop Lua
package.path = "tests/unit/?.lua;" .. package.path
---@diagnostic disable-next-line: undefined-global -- desktop Lua
local T = require("support")

-- A stand-in for any Playdate API: every field exists and every call
-- returns another stand-in. Only the few values used in arithmetic at load
-- time are real numbers.
local function stub()
    return setmetatable({}, {
        __index = function(t, k)
            local v = stub()
            rawset(t, k, v)
            return v
        end,
        __call = function() return stub() end,
    })
end

playdate = stub()
playdate.display.getSize = function() return 400, 240 end
playdate.datastore.read = function() return nil end
playdate.argv = {}
kTextAlignment = stub()
json = stub()

-- pdc resolves an import relative to the importing file, then to src/
local loaded, order = {}, {}
local currentDir = ""

local function resolve(name)
    name = name:gsub("%.lua$", "")
    for _, candidate in ipairs({currentDir .. name, name}) do
        if T.fileExists("src/" .. candidate .. ".lua") then
            return candidate .. ".lua"
        end
    end
end

function import(name)
    if name:match("^CoreLibs/") then return end
    local path = resolve(name)
    if not path then
        error("import '" .. name .. "' not found (from " .. currentDir .. ")", 2)
    end
    if loaded[path] then return end
    loaded[path] = true
    local savedDir = currentDir
    currentDir = path:match("^(.*/)") or ""
    T.load(path)
    currentDir = savedDir
    order[#order + 1] = path
end

-- follow main.lua's imports in order (its startup code needs the real device)
local ok, err = pcall(function()
    ---@diagnostic disable-next-line: undefined-global -- desktop Lua
    for line in io.lines("src/main.lua") do
        local name = line:match("^import%s+['\"](.-)['\"]")
        if name then import(name) end
    end
end)
loaded["main.lua"] = true
T.check(ok, "the game loads in import order: " .. tostring(err))

-- every source file is reachable from main.lua (no dead files)
---@diagnostic disable-next-line: undefined-global -- desktop Lua
local p = io.popen('cd src && find . -name "*.lua" | sed "s|^./||"')
for path in p:lines() do
    T.check(loaded[path], "imported somewhere: " .. path)
end
p:close()

for _, name in ipairs({"Game", "Player", "Helicopter", "MiniGun", "AnimatedGun", "Bullet", "Projectile",
        "Spear", "Crate", "Map", "Toucan", "Explosion", "Hud", "GameOverScreen", "Inventory", "Difficulty", "Sfx", "Save", "Paratrooper", "Boss", "Jeep", "Wreck", "Sky", "Director", "Progress", "Crank"}) do
    T.check(_G[name] ~= nil, "defined after loading: " .. name)
end

T.done()
