-- Tests for src/utils.lua and the test loader itself.
--   lua tests/unit/utils_test.lua   (from the repo root)

---@diagnostic disable-next-line: undefined-global -- desktop Lua
package.path = "tests/unit/?.lua;" .. package.path
---@diagnostic disable-next-line: undefined-global -- desktop Lua
local T = require("support")

-- the loader's += translation
T.eq(T.translate("    self.x += 3"), "    self.x = self.x + (3)", "translate +=")
T.eq(T.translate("a.b -= c * 2   -- note"), "a.b = a.b - (c * 2) -- note", "translate -= with comment")
T.eq(T.translate("x *= y"), "x = x * (y)", "translate *=")
T.eq(T.translate("if a >= b then"), "if a >= b then", "leaves comparisons alone")
T.eq(T.translate("local y = a - b"), "local y = a - b", "leaves plain assignment alone")
T.eq(T.translate("if a then n += 1 end"), "if a then n = n + (1) end", "translate inline += in an if")
T.eq(T.translate("if a then t.x *= 3 else t.x -= 2 end"), "if a then t.x = t.x * (3) else t.x = t.x - (2) end", "translate inline if/else")
T.eq(T.translate("for i = 1, 3 do s += i end"), "for i = 1, 3 do s = s + (i) end", "translate inline += in a loop")

T.load("utils.lua")

T.eq(DEBUG, false, "DEBUG is off in committed code")

-- clamp
T.eq(clamp(5, 0, 10), 5, "clamp inside")
T.eq(clamp(-3, 0, 10), 0, "clamp below")
T.eq(clamp(42, 0, 10), 10, "clamp above")

-- angleTo uses screen coordinates: y grows downward
T.near(angleTo(0, 0, 10, 0), 0, 1e-9, "right is 0")
T.near(angleTo(0, 0, 0, 10), 90, 1e-9, "down is 90")
T.near(angleTo(0, 0, -10, 0), 180, 1e-9, "left is 180")
T.near(angleTo(0, 0, 0, -10), 270, 1e-9, "up is 270")
T.near(angleTo(0, 0, 10, -10), 315, 1e-9, "up-right is 315")
T.near(angleTo(0, 0, -10, -10), 225, 1e-9, "up-left is 225")
T.near(angleTo(5, 5, 5, 5), 0, 1e-9, "same point doesn't blow up")
for _, case in ipairs({{3, 4}, {-7, 2}, {0.5, -9}, {-1, -1}}) do
    local a = angleTo(0, 0, case[1], case[2])
    T.check(a >= 0 and a < 360, "angleTo in [0,360) for " .. case[1] .. "," .. case[2])
end

-- ballisticAngle: simulate the arc the way Projectile moves (vy += g, then
-- move) and check it passes close to the target
local function closestApproach(angle, v, g, tx, ty)
    local x, y = 0, 0
    local vx, vy = v * math.cos(math.rad(angle)), v * math.sin(math.rad(angle))
    local best = math.huge
    for _ = 1, 400 do
        vy = vy + g
        x, y = x + vx, y + vy
        best = math.min(best, math.sqrt((x - tx) ^ 2 + (y - ty) ^ 2))
    end
    return best
end
-- helicopters hover about 130-190 px above the gun, up to ~150 px to the side
for _, case in ipairs({{120, -150}, {-90, -130}, {200, -60}, {60, -180}, {150, 0}, {-150, -170}}) do
    local tx, ty = case[1], case[2]
    local a = ballisticAngle(0, 0, tx, ty, 12, 0.32)
    T.check(closestApproach(a, 12, 0.32, tx, ty) < 12,
        ("grenade arc reaches (%d,%d): angle %.0f, misses by %.1f"):format(tx, ty, a, closestApproach(a, 12, 0.32, tx, ty)))
end
T.eq(ballisticAngle(0, 0, 0, -100, 10, 0.3), 270, "straight overhead: straight up")
T.eq(ballisticAngle(0, 0, 5000, 0, 10, 0.3), 315, "out of reach: 45 degrees toward it")
T.eq(ballisticAngle(0, 0, -5000, 0, 10, 0.3), 225, "out of reach to the left")

-- Assets caches by path and fails loudly on a missing file
local a = Assets.image("images/guns/machinegun")
T.check(a ~= nil, "loads an existing image")
T.check(Assets.image("images/guns/machinegun") == a, "second load returns the cached image")
T.check(Assets.imagetable("images/player") ~= nil, "loads an existing imagetable")
T.errors(function() Assets.image("images/nope") end, "missing image")
T.errors(function() Assets.imagetable("images/nope") end, "missing imagetable")

T.done()
