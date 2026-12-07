-- Crates drawn in code (Settings "crateLook" new; classic is the old PNGs in
-- images/crates): each item's parachute (falling) and landed crate.
--
-- CrateArt.parachute(item)  93 x 129: a canopy, its lines, and the 30 x 30
--                           crate hanging at the bottom (at 33, 99, where
--                           the old images had it)
-- CrateArt.crate(item)      30 x 30: the crate on the ground
-- item: a GUN_NAMES / PERK_NAMES value, "SIREN", or a map weapon's name.
-- Anything else gets a plain crate with a "?".
--
-- Three families, told apart at a glance:
--   weapons    a wooden crate (dark planked frame, iron corners) with the
--              gun stencilled black on a pale panel; a striped canopy
--   power-ups  a dark rounded case with a carrying handle and a bold white
--              symbol; a plain white canopy
--   map guns   gold: a light-dithered crate, a double rim, a star at each
--              corner; a gold canopy with a big star (GUN_TYPE[item].mapWeapon)
-- Every image has a 1 px white edge so it reads on any background. Drawn
-- once, then cached.

local gfx <const> = playdate.graphics
local cos <const>, sin <const>, rad <const> = math.cos, math.sin, math.rad

CrateArt = {}

local black <const>, white <const>, clear <const> = gfx.kColorBlack, gfx.kColorWhite, gfx.kColorClear

local SIZE <const> = 30
local CHUTE_W <const>, CHUTE_H <const> = 93, 129
local BOX_X <const>, BOX_Y <const> = 33, 99      -- the crate in the parachute image

local cache = {}

-- ------------------------------------------------------------- helpers

local function setWhiteDither(coverage)
    gfx.setColor(white)
    gfx.setDitherPattern(1 - coverage, gfx.image.kDitherTypeBayer4x4)
end

-- a copy of img with a 1 px ring of `color` round everything drawn on it
local function ringed(img, color)
    local w, h = img:getSize()
    local out = gfx.image.new(w, h, clear)
    gfx.pushContext(out)
        gfx.setImageDrawMode(color == black and gfx.kDrawModeFillBlack or gfx.kDrawModeFillWhite)
        for dy = -1, 1 do
            for dx = -1, 1 do
                if dx ~= 0 or dy ~= 0 then img:draw(dx, dy) end
            end
        end
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
        img:draw(0, 0)
    gfx.popContext()
    return out
end

-- a polygon given as {x, y} points round (10, 10), turned by angle degrees
local function turned(points, angle)
    local a = rad(angle)
    local c, s = cos(a), sin(a)
    local flat = {}
    for _, p in ipairs(points) do
        local dx, dy = p[1] - 10, p[2] - 10
        flat[#flat + 1] = 10 + dx * c - dy * s
        flat[#flat + 1] = 10 + dx * s + dy * c
    end
    local poly = playdate.geometry.polygon.new(table.unpack(flat))
    poly:close()
    return poly
end

local function line(x1, y1, x2, y2, width)
    gfx.setLineWidth(width or 1)
    gfx.drawLine(x1, y1, x2, y2)
    gfx.setLineWidth(1)
end

-- ---------------------------------------------------------------- icons
-- Each draws in a 20 x 20 box at (0, 0): black for the shape, white for
-- the details inside it (so a power-up's case can draw it inverted).

local ICON = {}

ICON.ABOMB = function()   -- a fat bomb falling nose down, a trefoil on it
    gfx.setColor(black)
    gfx.fillRect(5, 0, 10, 5)
    gfx.setColor(white)
    gfx.fillRect(6, 1, 3, 3)
    gfx.fillRect(11, 1, 3, 3)
    gfx.setColor(black)
    gfx.fillPolygon(7, 4, 13, 4, 16, 8, 4, 8)
    gfx.fillEllipseInRect(2, 6, 16, 14)
    gfx.setColor(white)
    for _, a in ipairs({330, 90, 210}) do
        gfx.fillEllipseInRect(4, 7, 12, 12, a, a + 60)
    end
    gfx.setColor(black)
    gfx.fillCircleAtPoint(10, 13, 2)
    gfx.setColor(white)
    gfx.fillRect(10, 12, 1, 1)
end

ICON.GRENADE = function()   -- a pineapple: segments, cap, lever and pin
    gfx.setColor(black)
    gfx.fillEllipseInRect(3, 6, 13, 14)
    gfx.fillRect(6, 3, 7, 4)
    gfx.fillPolygon(11, 2, 15, 2, 18, 11, 16, 11)
    gfx.setLineWidth(2)
    gfx.drawCircleAtPoint(4, 3, 2)
    gfx.setLineWidth(1)
    gfx.setColor(white)
    gfx.drawLine(4, 11, 14, 11)
    gfx.drawLine(4, 15, 14, 15)
    gfx.drawLine(9, 7, 9, 19)
end

ICON.RPG = function()   -- a rocket-propelled grenade, flying up and right
    gfx.setColor(black)
    local tilt = -38
    gfx.fillPolygon(turned({{-3, 4}, {3, 8}, {3, 12}, {-3, 16}}, tilt))
    gfx.fillPolygon(turned({{2, 8}, {13, 8}, {13, 12}, {2, 12}}, tilt))
    gfx.fillPolygon(turned({{11, 5}, {16, 5}, {23, 9.5}, {23, 10.5}, {16, 15}, {11, 15}}, tilt))
    gfx.setColor(white)
    gfx.fillPolygon(turned({{12.5, 6.5}, {14, 6.5}, {14, 13.5}, {12.5, 13.5}}, tilt))
end

ICON.RAIL = function()   -- a rail gun: two long rails, a coil, a spark between
    gfx.setColor(black)
    gfx.fillPolygon(0, 8, 5, 7, 5, 14, 0, 15)
    gfx.fillRect(4, 6, 8, 8)
    gfx.fillPolygon(6, 13, 10, 13, 9, 19, 5, 19)
    gfx.fillRect(5, 3, 6, 2)
    gfx.fillRect(7, 4, 2, 2)
    gfx.fillRect(11, 5, 9, 3)
    gfx.fillRect(11, 12, 9, 3)
    gfx.fillRect(12, 4, 3, 12)
    gfx.fillRect(16, 9, 1, 2)
    gfx.fillRect(18, 9, 2, 2)
    gfx.setColor(white)
    gfx.fillRect(6, 8, 4, 1)
    gfx.fillRect(13, 8, 1, 4)
end

ICON.SPEAR = function()   -- a barbed harpoon and the coil of its rope
    gfx.setColor(black)
    local tilt = -42
    gfx.fillPolygon(turned({{-1, 9}, {15, 9}, {15, 11}, {-1, 11}}, tilt))
    gfx.fillPolygon(turned({{24, 10}, {13, 4}, {16, 10}, {13, 16}}, tilt))
    gfx.setLineWidth(2)
    gfx.drawCircleAtPoint(4, 16, 3)
    gfx.setLineWidth(1)
end

ICON.SHOTGUN = function()   -- a pump gun, its blast spreading
    gfx.setColor(black)
    gfx.fillPolygon(0, 10, 6, 8, 6, 13, 1, 16, 0, 15)
    gfx.fillRect(5, 7, 5, 6)
    gfx.fillRect(9, 7, 7, 2)
    gfx.fillRect(9, 10, 6, 2)
    gfx.fillRect(10, 9, 5, 4)
    gfx.drawLine(7, 13, 7, 14)
    gfx.drawLine(7, 14, 9, 14)
    gfx.setColor(white)
    gfx.drawLine(11, 11, 13, 11)
    gfx.setColor(black)
    gfx.drawLine(17, 5, 19, 3)
    gfx.drawLine(17, 8, 20, 8)
    gfx.drawLine(17, 11, 19, 13)
end

local function uzi(x, y)
    -- (x, y): the top of the body at its back, facing right
    gfx.fillRect(x, y, 13, 4)              -- body
    gfx.fillRect(x + 13, y + 1, 3, 2)      -- barrel
    gfx.fillRect(x + 10, y - 1, 1, 1)      -- front sight
    gfx.fillRect(x + 4, y + 4, 3, 3)       -- grip
    gfx.fillRect(x + 4, y + 7, 2, 2)       -- the magazine out of it
end

ICON.UZI = function()   -- a pair of them
    gfx.setColor(black)
    uzi(0, 1)
    uzi(4, 11)
end

ICON.SIREN = function()   -- an air-raid horn on its post, wailing, a crank
    gfx.setColor(black)
    gfx.fillRect(1, 5, 5, 7)                   -- the motor
    gfx.fillPolygon(5, 6, 12, 1, 12, 16, 5, 11) -- the horn
    gfx.fillRect(12, 0, 2, 17)
    gfx.setColor(white)
    gfx.drawLine(7, 8, 10, 6)
    gfx.setColor(black)
    gfx.fillRect(2, 12, 2, 6)                  -- post and foot
    gfx.fillRect(0, 18, 7, 2)
    gfx.drawLine(3, 5, 3, 2)                   -- the crank
    gfx.fillRect(3, 1, 4, 2)
    gfx.drawArc(14, 8, 3, 45, 135)             -- the wail
    gfx.drawArc(14, 8, 6, 45, 135)
end

ICON.ADD_HEALTH = function()   -- a heart
    gfx.setColor(black)
    gfx.fillCircleAtPoint(6, 7, 5)
    gfx.fillCircleAtPoint(13, 7, 5)
    gfx.fillPolygon(1, 8, 18, 8, 10, 18, 9, 18)
    gfx.setColor(white)
    gfx.fillRect(4, 5, 2, 2)
end

ICON.INVINCIBLE = function()   -- a shield, a rim inside
    gfx.setColor(black)
    gfx.fillPolygon(2, 2, 10, 0, 17, 2, 17, 10, 14, 15, 10, 19, 9, 19, 5, 15, 2, 10)
    gfx.setColor(white)
    gfx.drawPolygon(4, 4, 10, 2, 15, 4, 15, 10, 12, 14, 9.5, 16, 7, 14, 4, 10)
    gfx.fillPolygon(10, 2, 15, 4, 15, 10, 12, 14, 10, 16)
end

ICON.INFINITE_AMMO = function()   -- infinity
    gfx.setColor(black)
    gfx.setLineWidth(2)
    local px, py
    for i = 0, 40 do
        local t = i / 40 * 2 * math.pi
        local d = 1 + sin(t) ^ 2
        local x, y = 10 + 9 * cos(t) / d, 10 + 15 * sin(t) * cos(t) / d
        if px then gfx.drawLine(px, py, x, y) end
        px, py = x, y
    end
    gfx.setLineWidth(1)
end

ICON.X3_DAMAGE = function()   -- "x3"
    gfx.setColor(black)
    gfx.fillPolygon(0, 10, 2, 10, 8, 17, 6, 17)
    gfx.fillPolygon(6, 10, 8, 10, 2, 17, 0, 17)
    gfx.fillRect(10, 2, 9, 3)
    gfx.fillRect(12, 9, 7, 3)
    gfx.fillRect(10, 16, 9, 3)
    gfx.fillRect(16, 2, 3, 17)
end

ICON.TIME_SLOW = function()   -- an hourglass, the sand running down
    gfx.setColor(black)
    gfx.fillRect(3, 0, 14, 3)
    gfx.fillRect(3, 17, 14, 3)
    gfx.fillPolygon(4, 3, 16, 3, 16, 4, 11, 10, 16, 16, 16, 17, 4, 17, 4, 16, 9, 10, 4, 4)
    gfx.setColor(white)
    gfx.fillPolygon(6, 4, 14, 4, 10, 9)
    gfx.fillPolygon(10, 11, 14, 16, 6, 16)
    gfx.setColor(black)
    gfx.fillPolygon(8, 6, 12, 6, 10, 8)
    gfx.fillPolygon(10, 13, 13, 16, 7, 16)
    gfx.drawLine(10, 8, 10, 13)
end

-- map weapons

ICON.BOOMERANG = function()   -- a boomerang, a whoosh behind it
    gfx.setColor(black)
    gfx.fillPolygon(2, 5, 5, 2, 10, 3, 19, 7, 18, 10, 9, 7, 7, 9, 10, 18, 7, 19, 3, 10)
    gfx.drawArc(18, 18, 6, 280, 350)
    gfx.drawArc(18, 18, 3, 280, 350)
end

ICON.FROST = function()   -- a snowflake
    gfx.setColor(black)
    for i = 0, 5 do
        local a = rad(i * 60 + 90)
        local tx, ty = 10 + 9 * cos(a), 10 + 9 * sin(a)
        line(10, 10, tx, ty, 2)
        local bx, by = 10 + 5.5 * cos(a), 10 + 5.5 * sin(a)
        for _, side in ipairs({-1, 1}) do
            local b = a + side * rad(50)
            line(bx, by, bx + 3.5 * cos(b), by + 3.5 * sin(b), 1)
        end
    end
    gfx.fillCircleAtPoint(10, 10, 2)
end

ICON.TORPEDO = function()   -- a torpedo, bubbles off its propeller
    gfx.setColor(black)
    gfx.fillRect(4, 8, 11, 7)
    gfx.fillEllipseInRect(11, 8, 9, 7)
    gfx.fillPolygon(4, 8, 1, 10, 1, 13, 4, 15)
    gfx.fillPolygon(1, 6, 4, 6, 5, 9, 2, 9)
    gfx.fillPolygon(2, 14, 5, 14, 4, 17, 1, 17)
    gfx.fillRect(0, 9, 1, 5)
    gfx.setColor(white)
    gfx.fillRect(13, 9, 1, 5)
    gfx.fillRect(6, 10, 5, 1)
    gfx.setColor(black)
    gfx.drawCircleAtPoint(4, 2, 2)
    gfx.drawCircleAtPoint(9, 3, 1)
end

ICON.FLAMER = function()   -- a flame, a white heart in it
    gfx.setColor(black)
    gfx.fillCircleAtPoint(10, 13, 7)
    gfx.fillPolygon(3, 13, 3, 6, 7, 9, 9, 0, 13, 7, 16, 3, 17, 13)
    gfx.setColor(white)
    gfx.fillCircleAtPoint(10, 15, 3)
    gfx.fillPolygon(7, 15, 8, 10, 10, 12, 11, 7, 13, 15)
end

ICON.MORTAR = function()   -- a moonshine jug, XXX on it
    gfx.setColor(black)
    gfx.fillRoundRect(2, 8, 16, 12, 4)
    gfx.fillEllipseInRect(2, 4, 16, 10)
    gfx.fillRect(7, 1, 6, 5)
    gfx.setColor(white)
    gfx.fillRect(8, 0, 4, 1)
    gfx.setColor(black)
    gfx.setLineWidth(2)
    gfx.drawArc(14, 5, 4, 0, 110)
    gfx.setLineWidth(1)
    gfx.setColor(white)
    for i = 0, 2 do
        local x = 4 + i * 4
        gfx.drawLine(x, 12, x + 2, 15)
        gfx.drawLine(x + 2, 12, x, 15)
    end
end

ICON.STORM = function()   -- a lightning bolt
    gfx.setColor(black)
    gfx.fillPolygon(10, 0, 17, 0, 12, 7, 17, 7, 5, 20, 8, 11, 3, 11)
end

ICON.TRACTOR = function()   -- a flying saucer, its beam below
    gfx.setColor(black)
    gfx.fillEllipseInRect(6, 0, 8, 8)
    gfx.fillEllipseInRect(0, 5, 20, 7)
    gfx.setColor(white)
    gfx.fillRect(8, 2, 2, 2)
    for x = 3, 16, 4 do gfx.fillRect(x, 8, 2, 1) end
    gfx.setColor(black)
    for y = 13, 19, 2 do
        local half = 2 + (y - 12) * 0.6
        gfx.drawLine(10 - half, y, 10 + half, y)
    end
end

ICON.UNKNOWN = function()   -- "?"
    gfx.setColor(black)
    gfx.setLineWidth(3)
    gfx.drawArc(10, 6, 5, 270, 150)
    gfx.setLineWidth(1)
    gfx.fillRect(9, 9, 3, 4)
    gfx.fillRect(9, 15, 3, 3)
end

local POWER_UPS <const> = {ADD_HEALTH = true, INVINCIBLE = true, INFINITE_AMMO = true, X3_DAMAGE = true,
    TIME_SLOW = true}
local MAP_GUNS <const> = {BOOMERANG = true, FROST = true, TORPEDO = true, FLAMER = true, MORTAR = true,
    STORM = true, TRACTOR = true}

-- "weapon", "power" or "gold"
local function familyOf(item)
    if POWER_UPS[item] then return "power" end
    local gun = GUN_TYPE and GUN_TYPE[item]
    if MAP_GUNS[item] or (gun and gun.mapWeapon) then return "gold" end
    return "weapon"
end

CrateArt.familyOf = familyOf

-- the icon on its own: 22 x 22, the 20 x 20 drawing at (1, 1)
local function iconImage(item)
    local key = "i" .. item
    if cache[key] then return cache[key] end
    local img = gfx.image.new(22, 22, clear)
    gfx.pushContext(img)
        gfx.setDrawOffset(1, 1)
        ;(ICON[item] or ICON.UNKNOWN)()
    gfx.popContext()
    cache[key] = img
    return img
end

-- ------------------------------------------------------------ the crates

local function woodCrate(item)
    -- a dark plank frame, iron corners with a rivet, a pale panel
    gfx.setColor(black)
    gfx.fillRect(1, 1, 28, 28)
    gfx.setColor(white)
    gfx.fillRect(2, 2, 26, 26)
    gfx.setColor(black)
    ditherBlack(0.5)
    gfx.fillRect(2, 2, 26, 26)
    gfx.setColor(black)
    for _, y in ipairs({9, 20}) do               -- plank seams down the sides
        gfx.drawLine(2, y, 3, y)
        gfx.drawLine(26, y, 27, y)
    end
    for _, x in ipairs({9, 20}) do               -- and across top and bottom
        gfx.drawLine(x, 2, x, 3)
        gfx.drawLine(x, 26, x, 27)
    end
    gfx.drawRect(4, 4, 22, 22)
    gfx.setColor(white)
    gfx.fillRect(5, 5, 20, 20)
    gfx.setColor(black)
    for _, c in ipairs({{1, 1}, {24, 1}, {1, 24}, {24, 24}}) do
        gfx.fillRect(c[1], c[2], 5, 5)
        gfx.setColor(white)
        gfx.fillRect(c[1] + 2, c[2] + 2, 1, 1)
        gfx.setColor(black)
    end
    iconImage(item):draw(4, 4)
end

local function powerCase(item)
    -- a dark rounded case, a handle on top, a pale bevel, the symbol in white
    gfx.setColor(black)
    gfx.fillRoundRect(9, 1, 12, 6, 2)
    gfx.setColor(clear)
    gfx.fillRect(11, 3, 8, 2)
    gfx.setColor(black)
    gfx.fillRoundRect(1, 4, 28, 25, 5)
    setWhiteDither(0.5)
    gfx.drawRoundRect(2, 5, 26, 23, 4)
    gfx.setColor(white)
    gfx.fillRect(7, 5, 2, 1)
    gfx.fillRect(21, 5, 2, 1)
    gfx.setImageDrawMode(gfx.kDrawModeInverted)
    iconImage(item):draw(4, 5)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

-- a four-pointed sparkle at (x, y), arms `r` long
local function sparkle(x, y, r)
    gfx.setColor(black)
    gfx.fillRect(x - 1, y - 1, 3, 3)
    gfx.drawLine(x - r, y, x + r, y)
    gfx.drawLine(x, y - r, x, y + r)
    gfx.setColor(white)
    gfx.fillRect(x, y, 1, 1)
end

local function goldCrate(item)
    -- gold: a light frame, a ribbon across one corner, stars at the others
    gfx.setColor(black)
    gfx.fillRect(1, 1, 28, 28)
    gfx.setColor(white)
    gfx.fillRect(2, 2, 26, 26)
    gfx.setColor(black)
    ditherBlack(0.25)
    gfx.fillRect(2, 2, 26, 26)
    gfx.setColor(black)
    gfx.drawRect(4, 4, 22, 22)
    gfx.setColor(white)
    gfx.fillRect(5, 5, 20, 20)
    iconImage(item):draw(4, 4)
    -- the ribbon over the top left corner
    gfx.setColor(white)
    gfx.fillPolygon(1, 9, 9, 1, 15, 1, 1, 15)
    gfx.setColor(black)
    gfx.fillPolygon(1, 10, 10, 1, 14, 1, 1, 14)
    gfx.setColor(white)
    for k = 0, 3 do gfx.fillRect(2 + k * 2, 11 - k * 2, 1, 1) end
    local stars = gfx.image.new(SIZE, SIZE, clear)
    gfx.pushContext(stars)
        sparkle(26, 3, 3)
        sparkle(3, 26, 3)
        sparkle(26, 26, 3)
    gfx.popContext()
    ringed(stars, white):draw(0, 0)
end

function CrateArt.crate(item)
    local key = "c" .. item
    if cache[key] then return cache[key] end
    local family = familyOf(item)
    local img = gfx.image.new(SIZE, SIZE, clear)
    gfx.pushContext(img)
        if family == "power" then
            powerCase(item)
        elseif family == "gold" then
            goldCrate(item)
        else
            woodCrate(item)
        end
    gfx.popContext()
    img = ringed(img, white)
    cache[key] = img
    return img
end

-- ----------------------------------------------------------- the chutes

local CX <const>, BASE <const>, RX <const>, RY <const> = 46, 38, 43, 36  -- the dome
local SEAMS <const> = {43, 26, 9}               -- each seam's distance out from the middle
local HOOK_L <const>, HOOK_R <const> = BOX_X + 2, BOX_X + SIZE - 3

local function dome(r)
    gfx.fillEllipseInRect(CX - r, BASE - RY, 2 * r, 2 * RY)
end

-- a 5-pointed star round (x, y)
local function star(x, y, r)
    local pts = {}
    for i = 0, 9 do
        local a = rad(i * 36 - 90)
        local d = i % 2 == 0 and r or r * 0.45
        pts[#pts + 1] = x + d * cos(a)
        pts[#pts + 1] = y + d * sin(a)
    end
    gfx.fillPolygon(table.unpack(pts))
end

-- the canopy cloth, unoutlined: striped (weapons), plain (power-ups) or gold
local function cloth(family)
    local img = gfx.image.new(CHUTE_W, CHUTE_H, clear)
    gfx.pushContext(img)
        gfx.setColor(white)
        dome(RX)
        if family == "weapon" then
            gfx.setColor(black)
            ditherBlack(0.5)
            dome(SEAMS[1])
            gfx.setColor(white)
            dome(SEAMS[2])
            gfx.setColor(black)
            ditherBlack(0.5)
            dome(SEAMS[3])
        elseif family == "gold" then
            gfx.setColor(black)
            ditherBlack(0.2)
            dome(RX)
        end
        -- only the top half, its hem scalloped between the seams
        gfx.setColor(clear)
        gfx.fillRect(0, BASE, CHUTE_W, CHUTE_H - BASE)
        local xs = {}
        for i = 1, #SEAMS do xs[#xs + 1] = CX - SEAMS[i] end
        for i = #SEAMS, 1, -1 do xs[#xs + 1] = CX + SEAMS[i] end
        for i = 1, #xs - 1 do
            gfx.fillEllipseInRect(xs[i] + 1, BASE - 3, xs[i + 1] - xs[i] - 1, 7)
        end
    gfx.popContext()
    return img
end

function CrateArt.parachute(item)
    local key = "p" .. item
    if cache[key] then return cache[key] end
    local family = familyOf(item)
    local img = ringed(cloth(family), black)
    gfx.pushContext(img)
        gfx.setColor(black)
        for i = 2, #SEAMS do
            local r = SEAMS[i]
            gfx.drawEllipseInRect(CX - r, BASE - RY, 2 * r, 2 * RY, 270, 90)
        end
        -- the shroud lines, each seam down to a corner of the box
        for _, r in ipairs(SEAMS) do
            gfx.drawLine(CX - r, BASE, HOOK_L, BOX_Y + 1)
            gfx.drawLine(CX + r, BASE, HOOK_R, BOX_Y + 1)
        end
        if family == "gold" then
            gfx.setColor(white)
            star(CX, 18, 14)
            gfx.setColor(black)
            star(CX, 18, 12)
            sparkle(CX - 24, 23, 3)
            sparkle(CX + 24, 23, 3)
            sparkle(6, 6, 4)
            sparkle(CHUTE_W - 7, 6, 4)
        elseif family == "power" then
            gfx.fillRect(CX - 4, BASE - RY - 2, 9, 3)   -- the vent cap
        end
    gfx.popContext()
    img = ringed(img, white)
    gfx.pushContext(img)
        CrateArt.crate(item):draw(BOX_X, BOX_Y)
    gfx.popContext()
    cache[key] = img
    return img
end
