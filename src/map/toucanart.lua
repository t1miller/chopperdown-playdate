-- The toucans, drawn in code (Settings "toucanLook" new; classic is the
-- original sheet, images/map/toucan). The same 24 frames of 64 x 47 as the
-- sheet, so map/toucan's animations work with either:
--    1-4   flying (wings up, level, down, level)
--    7-9   squawking (the beak opening wider)
--   13-18  looking up (tilting up, then back)
--   19-24  looking down
-- A black bird, a white bib, a white ring round the eye, and the big
-- banana of a beak: pale, a dark band at its base, a black tip.

local gfx <const> = playdate.graphics
local cos <const>, sin <const>, rad <const> = math.cos, math.sin, math.rad

ToucanArt = {}

local W <const>, H <const> = 64, 47

-- (x, y) turned by angle (degrees) round (cx, cy)
local function turn(x, y, cx, cy, angle)
    local a = rad(angle)
    local dx, dy = x - cx, y - cy
    return cx + dx * cos(a) - dy * sin(a), cy + dx * sin(a) + dy * cos(a)
end

local function polygon(points, cx, cy, angle)
    local flat = {}
    for _, p in ipairs(points) do
        local x, y = turn(p[1], p[2], cx, cy, angle)
        flat[#flat + 1], flat[#flat + 2] = x, y
    end
    local poly = playdate.geometry.polygon.new(table.unpack(flat))
    poly:close()
    return poly
end

-- the beak from its base at (bx, by), tilted by angle, open by `open` px
local function beak(bx, by, angle, open)
    -- the lower mandible first, dropped when it's open
    local lower = polygon({{bx, by + 1}, {bx + 18, by + 3 + open}, {bx + 20, by + 4 + open}, {bx, by + 6}},
        bx, by + 3, angle + open * 2)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillPolygon(lower)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPolygon(lower)
    -- the big upper one: curved, a band at the base, a black tip
    local upper = polygon({{bx, by - 4}, {bx + 8, by - 5}, {bx + 16, by - 3}, {bx + 22, by + 1}, {bx + 21, by + 3},
        {bx, by + 2}}, bx, by, angle)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillPolygon(upper)
    local band = polygon({{bx, by - 4}, {bx + 6, by - 5}, {bx + 6, by + 2}, {bx, by + 2}}, bx, by, angle)
    gfx.setColor(gfx.kColorBlack)
    ditherBlack(0.5, gfx.image.kDitherTypeBayer4x4)
    gfx.fillPolygon(band)
    local tip = polygon({{bx + 17, by - 3}, {bx + 22, by + 1}, {bx + 21, by + 3}, {bx + 17, by + 2}}, bx, by, angle)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillPolygon(tip)
    gfx.drawPolygon(upper)
    -- the ridge along the top
    local x1, y1 = turn(bx + 3, by - 2, bx, by, angle)
    local x2, y2 = turn(bx + 14, by - 2, bx, by, angle)
    gfx.drawLine(x1, y1, x2, y2)
end

local function eye(x, y)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(x, y, 3)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawCircleAtPoint(x, y, 3)
    gfx.fillRect(x, y - 1, 2, 2)
end

-- sitting on a branch, the head tilted by angle, the beak open by `open`
local function perched(angle, open)
    -- tail hanging down behind
    gfx.setColor(gfx.kColorBlack)
    gfx.fillPolygon(18, 30, 24, 32, 21, 46, 15, 46)
    -- body, upright
    gfx.fillEllipseInRect(15, 14, 18, 26)
    -- the white bib on the chest, a dark band under it
    gfx.setColor(gfx.kColorWhite)
    gfx.fillEllipseInRect(24, 14, 9, 11)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(25, 25, 32, 24)
    -- the folded wing, edged white so it shows on the black
    gfx.setColor(gfx.kColorWhite)
    gfx.drawArc(20, 26, 8, 200, 330)
    -- head (tilting with the beak)
    local hx, hy = turn(28, 12, 24, 24, angle * 0.4)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillCircleAtPoint(hx, hy, 7)
    eye(hx + 2, hy - 1)
    beak(hx + 5, hy + 1, angle, open)
    -- feet gripping the branch
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(22, 39, 21, 44)
    gfx.drawLine(27, 39, 28, 44)
    gfx.drawLine(19, 44, 30, 44)
end

-- flying right, wings at `wing` (-1 up, 0 level, 1 down)
local function flying(wing)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillPolygon(4, 20, 14, 22, 14, 27, 2, 28)          -- tail out behind
    gfx.fillEllipseInRect(12, 18, 24, 12)                  -- body, level
    gfx.setColor(gfx.kColorWhite)
    gfx.fillEllipseInRect(29, 22, 8, 7)                    -- bib
    gfx.setColor(gfx.kColorBlack)
    gfx.fillCircleAtPoint(36, 21, 6)                       -- head
    eye(38, 20)
    beak(41, 22, 0, 0)
    -- the wing: a black fan of feathers, edged white so it shows on the body
    local fan
    if wing < 0 then
        fan = {{19, 22}, {31, 22}, {27, 6}, {20, 1}, {14, 4}}
    elseif wing > 0 then
        fan = {{19, 24}, {31, 24}, {27, 40}, {20, 45}, {14, 42}}
    else
        fan = {{16, 21}, {32, 21}, {22, 16}, {8, 15}, {10, 19}}
    end
    local flat = {}
    for _, p in ipairs(fan) do flat[#flat + 1], flat[#flat + 2] = p[1], p[2] end
    gfx.setColor(gfx.kColorBlack)
    gfx.fillPolygon(table.unpack(flat))
    gfx.setColor(gfx.kColorWhite)
    for i = 3, #fan - 1 do   -- feather lines from the shoulder out to the edge
        gfx.drawLine(25, (fan[1][2] + fan[2][2]) // 2, (fan[i][1] + fan[i + 1][1]) // 2, (fan[i][2] + fan[i + 1][2]) // 2)
    end
end

local tables = {}

function ToucanArt.imagetable()
    if tables.new then return tables.new end
    local t = gfx.imagetable.new(24)
    local function frame(i, draw, ...)
        local img = gfx.image.new(W, H, gfx.kColorClear)
        gfx.pushContext(img)
            draw(...)
        gfx.popContext()
        t:setImage(i, img)
    end
    local wings = {-1, 0, 1, 0}
    for i = 1, 4 do frame(i, flying, wings[i]) end
    for i = 5, 6 do frame(i, perched, 0, 0) end
    local opens = {0, 2, 4}
    for i = 7, 9 do frame(i, perched, 0, opens[i - 6]) end
    for i = 10, 12 do frame(i, perched, 0, 0) end
    local tilts = {-8, -16, -24, -24, -16, -8}
    for i = 13, 18 do frame(i, perched, tilts[i - 12], 0) end
    for i = 19, 24 do frame(i, perched, -tilts[i - 18], 0) end
    tables.new = t
    return t
end
