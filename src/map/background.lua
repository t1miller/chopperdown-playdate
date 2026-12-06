-- Parallax backgrounds behind the level (the sky tile is see-through) and
-- the jungle canopy. Drawn once into images when the level loads.

import 'rng'
import 'levels/levels'

local gfx <const> = playdate.graphics
local floor <const>, sin <const> = math.floor, math.sin

-- (defined up here: the cave's drawing functions hang off it)
class("Background").extends(gfx.sprite)

local WIDTH <const> = 640      -- the background repeats every 640 px
local PARALLAX <const> = 0.35  -- moves at about a third of the camera's speed

-- The creatures' cave: where it sits in every background (x across the
-- background image, on screen at all camera positions) and its floor.
local CAVE_X <const> = 320
local CAVE_FLOOR <const> = {jungle = 150, snow = 150, reef = 150}   -- (above most of the foreground)

-- a seeded generator so a background looks the same every time
-- (Rng: 32-bit safe, unlike a multiply-based one on the Playdate)
local function seeded(seed)
    local rng = Rng.new(seed)
    return function(a, b) return rng:random(a, b) end
end

-- A band of tree crowns along a ragged line, back to front: each crown is
-- filled white first so the ones in front cover the outlines behind them,
-- then shaded with a light dither and outlined. Kept pale so the level's
-- plants and the action stand out against it.
local function treeline(r, baseY, minR, maxR, shade)
    local x = -20
    while x < WIDTH + 20 do
        local rad = r(minR, maxR)
        local y = baseY - r(0, maxR)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(x, y, rad)
        gfx.fillRect(x - rad, y, rad * 2, DISPLAY_HEIGHT - y)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(shade, gfx.image.kDitherTypeBayer8x8)
        gfx.fillCircleAtPoint(x, y, rad)
        gfx.fillRect(x - rad, y, rad * 2, DISPLAY_HEIGHT - y)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawArc(x, y, rad, 270, 90)                -- the crown's top edge
        x += r(rad // 2, rad)
    end
end

-- a few tall jungle trees: a thin trunk and a flat-topped crown
local function tallTrees(r, groundY, count)
    for _ = 1, count do
        local tx, top = r(20, WIDTH - 20), r(40, 80)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(0.35, gfx.image.kDitherTypeBayer4x4)
        gfx.fillRect(tx - 1, top, 3, groundY - top)
        local w = r(26, 40)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillEllipseInRect(tx - w // 2, top - 9, w, 14)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(0.15, gfx.image.kDitherTypeBayer8x8)
        gfx.fillEllipseInRect(tx - w // 2, top - 9, w, 14)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawEllipseInRect(tx - w // 2, top - 9, w, 14)
    end
end


-- the cave mouth: a dark arch with a rocky rim
local function caveMouth(floorY)
    local x = CAVE_X
    gfx.setColor(gfx.kColorBlack)
    gfx.fillEllipseInRect(x - 13, floorY - 30, 26, 24)
    gfx.fillRect(x - 13, floorY - 18, 26, 18)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawLine(x - 15, floorY - 14, x - 14, floorY - 22)    -- light on the rim
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(x - 30, floorY, x + 30, floorY)               -- the path in
end

-- The cave mountain's outline (x from the cave mouth, y up from its floor
-- is negative), from its left foot over both peaks to its right foot. The
-- band climbs it (map/band): a rope goes over a peak, they climb up, then
-- down a crack under the peak into the cave.
local CAVE_OUTLINE <const> = {{-81, 0}, {-75, -30}, {-45, -60}, {-18, -88}, {6, -76}, {26, -84}, {55, -52},
    {85, -26}, {89, 0}}
local CAVE_HOOKS <const> = {4, 6}   -- the peaks a rope is thrown over, coming from the left and from the right
local CAVE_SHADE <const> = {jungle = 0.3, snow = 0.18, reef = 0.35}
-- boulders on the reef's sea mount (x, y, r), where the others have crags
local BOULDERS <const> = {{-44, -18, 16}, {-8, -30, 20}, {30, -22, 18}, {14, -58, 11}, {-30, -52, 12}, {58, -10, 14}}

-- The craggy mountain with the cave in its side, its cave mouth's floor at
-- (x, floorY), down to `bottom`. Also drawn into the band's cutaway, so
-- the two match.
function Background.drawCaveRock(kind, x, floorY, bottom)
    local pts = {x - 100, bottom}
    for i = 2, #CAVE_OUTLINE - 1 do
        pts[#pts + 1], pts[#pts + 2] = x + CAVE_OUTLINE[i][1], floorY + CAVE_OUTLINE[i][2]
    end
    pts[#pts + 1], pts[#pts + 2] = x + 105, bottom
    local p = playdate.geometry.polygon.new(table.unpack(pts))
    p:close()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillPolygon(p)
    gfx.setColor(gfx.kColorBlack)   -- (dithers draw in the current color)
    ditherBlack(CAVE_SHADE[kind] or CAVE_SHADE.jungle, gfx.image.kDitherTypeBayer8x8)
    gfx.fillPolygon(p)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPolygon(p)
    if kind == "reef" then
        for _, b in ipairs(BOULDERS) do gfx.drawArc(x + b[1], floorY + b[2], b[3], 280, 80) end
    else
        -- crags
        gfx.drawLine(x - 18, floorY - 88, x - 28, floorY - 58)
        gfx.drawLine(x + 26, floorY - 84, x + 33, floorY - 56)
        gfx.drawLine(x - 45, floorY - 60, x - 40, floorY - 40)
        gfx.drawLine(x + 55, floorY - 52, x + 48, floorY - 34)
    end
end

-- the outline the band climbs, the peaks they throw a rope over (indexes
-- into it, from the left and from the right), relative to the cave mouth
function Background.caveOutline()
    return CAVE_OUTLINE, CAVE_HOOKS
end

local function caveMountain(kind, floorY)
    Background.drawCaveRock(kind, CAVE_X, floorY, DISPLAY_HEIGHT)
    caveMouth(floorY)
end

local function jungleImage()
    local img = gfx.image.new(WIDTH, DISPLAY_HEIGHT, gfx.kColorWhite)
    local r = seeded(7)
    gfx.pushContext(img)
        tallTrees(r, 160, 5)
        treeline(r, 150, 14, 24, 0.08)   -- far forest, barely shaded
        treeline(r, 178, 16, 28, 0.16)   -- nearer, a little darker
        caveMountain("jungle", CAVE_FLOOR.jungle)
    gfx.popContext()
    return img
end

-- a mountain range: outlined peaks with snowcaps, shaded below
local function mountains(r, baseY, minH, maxH, shade)
    local x = -40
    while x < WIDTH + 40 do
        local h, w = r(minH, maxH), r(50, 90)
        local peakX, peakY = x + w // 2, baseY - h
        gfx.setColor(gfx.kColorWhite)
        gfx.fillTriangle(x, baseY, x + w, baseY, peakX, peakY)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(shade, gfx.image.kDitherTypeBayer8x8)
        gfx.fillTriangle(x + w // 6, baseY, x + w, baseY, peakX, peakY + h // 3)   -- the shady side
        gfx.fillRect(x, baseY, w, DISPLAY_HEIGHT - baseY)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawLine(x, baseY, peakX, peakY)
        gfx.drawLine(peakX, peakY, x + w, baseY)
        -- a jagged snowline
        local sx = h // 3
        gfx.drawLine(peakX - sx * w // (2 * h), peakY + sx, peakX - 3, peakY + sx - 4)
        gfx.drawLine(peakX - 3, peakY + sx - 4, peakX + 2, peakY + sx + 2)
        gfx.drawLine(peakX + 2, peakY + sx + 2, peakX + sx * w // (2 * h), peakY + sx)
        x += r(w // 2, w)
    end
end

-- a row of little pines along a line
local function pines(r, baseY, shade)
    ditherBlack(shade, gfx.image.kDitherTypeBayer8x8)
    local x = 0
    while x < WIDTH do
        local h = r(10, 22)
        gfx.fillTriangle(x - h // 3, baseY, x + h // 3, baseY, x, baseY - h)
        x += r(6, 16)
    end
    gfx.fillRect(0, baseY, WIDTH, DISPLAY_HEIGHT - baseY)
end

local function snowImage()
    local img = gfx.image.new(WIDTH, DISPLAY_HEIGHT, gfx.kColorWhite)
    local r = seeded(11)
    gfx.pushContext(img)
        mountains(r, 150, 50, 100, 0.12)
        mountains(r, 175, 30, 60, 0.2)
        caveMountain("snow", CAVE_FLOOR.snow)
        pines(r, 196, 0.25)
    gfx.popContext()
    return img
end

-- the reef's water surface: a rippling line and a dark band under it, for
-- background x from x1 to x2, drawn with background x = 0 at `left`
function Background.drawSurface(left, x1, x2)
    local surface = Levels.REEF_SURFACE_Y
    gfx.setColor(gfx.kColorBlack)
    local py = nil
    for sx = x1 - x1 % 4, x2 + 4, 4 do
        local y = surface + math.floor(sin(sx / 9) * 2 + 0.5)
        if py then gfx.drawLine(left + sx - 4, py, left + sx, y) end
        py = y
    end
    ditherBlack(0.4)
    gfx.fillRect(left + x1, surface + 3, x2 - x1, 2)
end

local function reefImage()
    local img = gfx.image.new(WIDTH, DISPLAY_HEIGHT, gfx.kColorWhite)
    local r = seeded(23)
    local surface = Levels.REEF_SURFACE_Y
    gfx.pushContext(img)
        -- the water: light dither, darker with depth
        for y = surface, DISPLAY_HEIGHT, 20 do
            ditherBlack(0.08 + (y - surface) / DISPLAY_HEIGHT * 0.22, gfx.image.kDitherTypeBayer8x8)
            gfx.fillRect(0, y, WIDTH, 20)
        end
        -- shafts of light slanting down from the surface
        gfx.setColor(gfx.kColorWhite)
        for _ = 1, 7 do
            local x = r(0, WIDTH)
            local w = r(8, 20)
            gfx.fillPolygon(x, surface, x + w, surface, x + w + 50, DISPLAY_HEIGHT, x + 50, DISPLAY_HEIGHT)
        end
        -- distant reef: lumpy outcrops along the bottom
        local x = -10
        while x < WIDTH + 10 do
            local rad = r(10, 26)
            gfx.setColor(gfx.kColorWhite)
            gfx.fillCircleAtPoint(x, 200 - r(0, 20), rad)
            ditherBlack(0.28, gfx.image.kDitherTypeBayer8x8)
            gfx.fillCircleAtPoint(x, 200 - r(0, 20), rad)
            x += r(14, 30)
        end
        ditherBlack(0.28, gfx.image.kDitherTypeBayer8x8)
        gfx.fillRect(0, 200, WIDTH, DISPLAY_HEIGHT - 200)
        -- the surface: open sky above
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(0, 0, WIDTH, surface)
        -- a sea mount with the cave in it, its top out of the water
        caveMountain("reef", CAVE_FLOOR.reef)
        -- the surface: a rippling line (across the sea mount too)
        Background.drawSurface(0, 0, WIDTH)
    gfx.popContext()
    return img
end

local BUILDERS <const> = {jungle = jungleImage, snow = snowImage, reef = reefImage}
local cache = {}

-- How far the background has scrolled (same for every level), and where
-- the cave is: creatures walking to it are drawn in background space.
function Background.scroll()
    local camX = -gfx.getDrawOffset()
    return floor(camX * PARALLAX) % WIDTH
end

-- the cave's x across the background image, and its floor for a level
function Background.cave(kind)
    return CAVE_X, CAVE_FLOOR[kind] or CAVE_FLOOR.jungle
end

-- The background for a level: screen-fixed, scrolled sideways at a slower
-- rate than the camera for depth.
function Background:init(kind)
    Background.super.init(self)
    cache[kind] = cache[kind] or BUILDERS[kind]()
    self.image = cache[kind]
    self.shownX = nil
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    self:setSize(DISPLAY_WIDTH, DISPLAY_HEIGHT)
    self:moveTo(0, 0)
    self:setZIndex(Z.BACKGROUND)
    self:add()
end

function Background:update()
    local x = Background.scroll()
    if x ~= self.shownX then
        self.shownX = x
        self:markDirty()
    end
end

function Background:draw()
    local x = self.shownX or 0
    self.image:draw(-x, 0)
    if WIDTH - x < DISPLAY_WIDTH then self.image:draw(WIDTH - x, 0) end
end

-- ----------------------------------------------------------- canopy

-- Vines and leaves hanging from the top of the jungle, behind the action
-- (world-space, so they scroll with the level).
local function canopyImage(width)
    local h = 110
    local img = gfx.image.new(width, h, gfx.kColorClear)
    local r = seeded(42)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        -- leafy fringe along the top edge
        ditherBlack(0.4, gfx.image.kDitherTypeBayer4x4)
        local x = 0
        while x < width do
            local rad = r(6, 13)
            gfx.fillCircleAtPoint(x, r(0, 6), rad)
            x += r(5, 11)
        end
        -- hanging vines with leaves
        gfx.setColor(gfx.kColorBlack)
        x = r(5, 25)
        while x < width do
            local length = r(25, h - 10)
            local sway = r(2, 5)
            local px, py = x, 8
            for y = 8, length, 3 do
                local vx = x + floor(sin(y / 9 + x) * sway)
                gfx.drawLine(px, py, vx, y)
                if y % 12 == 0 then
                    local side = (y // 12) % 2 == 0 and 1 or -1
                    gfx.fillEllipseInRect(vx + side * 2 - 2, y - 1, 4, 3)   -- a leaf
                end
                px, py = vx, y
            end
            x += r(28, 70)
        end
    gfx.popContext()
    return img
end

class("Canopy").extends(gfx.sprite)

function Canopy:init(width)
    Canopy.super.init(self, canopyImage(width))
    self:setCenter(0, 0)
    self:moveTo(0, 0)
    self:setZIndex(Z.CANOPY)
    self:add()
end
