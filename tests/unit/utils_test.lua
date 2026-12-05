-- Tests for src/utils.lua and the test loader itself.
--   lua tests/unit/utils_test.lua   (from the repo root)

package.path = "tests/unit/?.lua;" .. package.path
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

-- Assets caches by path and fails loudly on a missing file
local a = Assets.image("images/guns/machinegun")
T.check(a ~= nil, "loads an existing image")
T.check(Assets.image("images/guns/machinegun") == a, "second load returns the cached image")
T.check(Assets.imagetable("images/player") ~= nil, "loads an existing imagetable")
T.errors(function() Assets.image("images/nope") end, "missing image")
T.errors(function() Assets.imagetable("images/nope") end, "missing imagetable")

T.done()
