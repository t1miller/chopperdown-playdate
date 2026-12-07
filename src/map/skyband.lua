-- The winged ones: Cloud Isles' band. Creatures of the air, the legends'
-- griffin and phoenix among them, each playing its part of the song
-- (member i plays Song.PARTS[i]'s instrument):
--
--    1 the wind spirit, cheeks puffed, on the pan pipes (leads them in)
--    2 a cloud sheep, squeezing a bagpipe made of its own wool
--    3 a thunderbird beating a tabor (lightning on the beat)
--    4 an owl cranking a hurdy-gurdy
--    5 a harpy on the lute
--    6 a roc, a giant bird, on the crumhorn
--    7 a pegasus with a harp
--    8 a bat shaking a tambourine
--    9 the griffin on the shawm (from the legends)
--   10 a hummingbird hovering at a psaltery
--   11 the phoenix on the recorder (from the legends)
--
-- Their cave: a hollow inside a floating island, roots hanging through its
-- roof, nests and feathers, wisps of cloud, lit by a star in a lantern.

import 'map/creatures'
import 'map/bands'

local gfx <const> = playdate.graphics
local D <const> = Creatures.draw
local blob <const>, box <const>, poly <const>, line <const>, eye <const> = D.blob, D.box, D.poly, D.line, D.eye

local function legs(x, hipY, stride, w, amount, gap)
    gap = gap or 5
    box(x - stride, hipY, w, 31 - hipY, amount)
    box(x + gap + stride, hipY, w, 31 - hipY, amount)
end

-- thin bird legs, toes spread
local function birdLegs(x1, x2, hipY, stride)
    line(x1, hipY, x1 - stride, 31)
    line(x2, hipY, x2 + stride, 31)
    line(x1 - stride - 2, 31, x1 - stride + 2, 31)
    line(x2 + stride - 2, 31, x2 + stride + 2, 31)
end

-- a puff of cloud: overlapping white blobs, outlined
local function cloud(x, y, w, h)
    local puffs = {{0, h // 3, w // 2, h * 2 // 3}, {w // 4, 0, w // 2, h * 2 // 3}, {w // 2, h // 4, w // 2, h * 3 // 4}}
    gfx.setColor(gfx.kColorBlack)
    for _, p in ipairs(puffs) do gfx.fillEllipseInRect(x + p[1] - 1, y + p[2] - 1, p[3] + 2, p[4] + 2) end
    gfx.setColor(gfx.kColorWhite)
    for _, p in ipairs(puffs) do gfx.fillEllipseInRect(x + p[1], y + p[2], p[3], p[4]) end
end

-- a feathered wing folded at the shoulder (x, y), tip down and back
local function wing(x, y, amount)
    poly(amount, x, y, x - 9, y + 4, x - 11, y + 12, x - 5, y + 9, x + 1, y + 7)
    line(x - 2, y + 3, x - 8, y + 8)
end

-- ---------------------------------------------------------------- the band

-- 1: the wind spirit, a cloud with a face, cheeks puffed, on the pan pipes
Creatures.add("windspirit", function(stride, bob)
    line(9 - stride, 24, 8 - stride, 31)                  -- little wisps for legs
    line(16 + stride, 24, 17 + stride, 31)
    cloud(2, 6 + bob, 22, 20)
    eye(10, 12 + bob)
    eye(15, 12 + bob)
    blob(16, 15 + bob, 5, 5, 0)                           -- a puffed cheek
    -- the pan pipes at its lips, a gust coming off them
    for i = 0, 3 do box(20 + i, 13 + bob, 2, 9 - i * 2, 0) end
    line(25, 11 + bob, 27, 10)
end)

-- 2: a cloud sheep, its bagpipe a bag of its own wool
Creatures.add("cloudsheep", function(stride, bob)
    legs(8, 24, stride, 3, 0.7, 7)
    cloud(2, 10 + bob, 20, 15)                            -- woolly body
    blob(16, 5 + bob, 8, 9, 0.6)                          -- dark face
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(20, 8 + bob, 2, 2)                       -- eye
    poly(0.6, 16, 6 + bob, 13, 9 + bob, 16, 10 + bob)     -- ear
    -- the bagpipe: a woolly bag, drones over the shoulder, the chanter down
    cloud(11, 15 + bob, 10, 8)
    line(13, 16 + bob, 10, 4 + bob)
    line(16, 16 + bob, 14, 6 + bob)
    line(23, 12 + bob, 25, 20 + bob)
end)

-- 3: a thunderbird, lightning in its wings, beating a tabor
Creatures.add("thunderbird", function(stride, bob)
    birdLegs(11, 15, 22, stride)
    poly(0.5, 12, 12, 1, 6, 4, 11, 0, 14, 6, 17, 2, 20, 12, 21)   -- jagged spread wing
    blob(7, 10 + bob, 14, 13, 0.5)                        -- body
    blob(13, 3 + bob, 9, 8, 0.2)                          -- head
    poly(1, 21, 5 + bob, 25, 7 + bob, 21, 9 + bob)        -- hooked beak
    eye(17, 5 + bob)
    -- the tabor at its hip, and a stick coming down
    box(18, 16, 8, 6, 0)
    line(18, 16, 26, 22)
    line(26, 16, 18, 22)
    line(16, 14 + bob, 24, 9 + bob * 4, 2)
    if bob == 1 then                                       -- a crack of lightning on the beat
        line(25, 0, 22, 5)
        line(22, 5, 26, 6)
        line(26, 6, 23, 12)
    end
end)

-- 4: an owl, round and feathery, cranking a hurdy-gurdy
Creatures.add("owl", function(stride, bob)
    birdLegs(11, 16, 26, stride)
    blob(5, 7 + bob, 17, 21, 0.3)                         -- round body
    for y = 16, 24, 4 do line(9, y + bob, 18, y + bob) end   -- chest bars
    poly(0.3, 6, 9 + bob, 5, 3 + bob, 10, 8 + bob)        -- ear tufts
    poly(0.3, 21, 9 + bob, 22, 3 + bob, 17, 8 + bob)
    blob(7, 7 + bob, 7, 7, 0)                             -- big eyes
    blob(13, 7 + bob, 7, 7, 0)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(10, 10 + bob, 2, 2)
    gfx.fillRect(16, 10 + bob, 2, 2)
    poly(1, 13, 13 + bob, 15, 13 + bob, 14, 16 + bob)     -- beak
    -- hurdy-gurdy across the belly, the crank turning
    blob(14, 19, 13, 7, 0)
    box(18, 18, 6, 2, 0.5)
    line(14, 22, 11, 22 + bob * 3)
end)

-- 5: a harpy, wild hair and wings, strumming a lute
Creatures.add("harpy", function(stride, bob)
    birdLegs(10, 15, 22, stride)
    wing(9, 10 + bob, 0.4)
    blob(7, 10 + bob, 12, 14, 0.4)                        -- feathered body
    poly(0.75, 10, 3 + bob, 18, 1 + bob, 16, 12 + bob, 9, 12 + bob)   -- wild hair
    blob(12, 2 + bob, 8, 8, 0)                            -- face
    eye(17, 4 + bob)
    -- lute: a pear-shaped body and a bent-back neck
    blob(12, 15 + bob, 9, 8, 0.3)
    gfx.fillRect(15, 18 + bob, 2, 2)
    line(20, 17 + bob, 27, 12 + bob, 2)
end)

-- 6: a roc, a giant of a bird, on the crumhorn
Creatures.add("roc", function(stride, bob)
    birdLegs(12, 19, 28, stride)
    wing(14, 14 + bob, 0.55)
    blob(5, 12 + bob, 20, 20, 0.55)                       -- huge body
    poly(0.2, 18, 15 + bob, 20, 6 + bob, 25, 6 + bob, 24, 16 + bob)   -- neck
    blob(19, 1 + bob, 10, 9, 0.2)                         -- head
    poly(1, 28, 4 + bob, 33, 7 + bob, 28, 9 + bob)        -- hooked beak
    eye(24, 3 + bob)
    -- crumhorn: down from the beak, then hooked up at the end
    line(31, 9 + bob, 31, 22 + bob, 2)
    line(31, 22 + bob, 33, 23 + bob, 2)
    line(33, 23 + bob, 33, 19 + bob, 2)
end, 34, 34)

-- 7: a pegasus, wings up, with a harp
Creatures.add("pegasus", function(stride, bob)
    poly(0.2, 3, 15, 0, 22, 2, 25, 5, 18)                 -- tail
    for i, x in ipairs({4, 8, 16, 20}) do
        local s = (i % 2 == 0) and stride or -stride
        box(x + s, 22, 3, 9, 0)
    end
    blob(2, 13, 22, 11, 0)                                -- white horse body
    poly(0, 10, 13, 6, 2 - bob, 13, 6, 16, 1 - bob, 17, 13)   -- the wings, raised
    line(10, 13, 9, 5 - bob)
    poly(0, 18, 14, 20, 5 + bob, 26, 3 + bob, 27, 8 + bob, 22, 9 + bob, 22, 15)   -- neck and head
    poly(0.6, 19, 6 + bob, 21, 3 + bob, 21, 12 + bob)     -- mane
    eye(24, 5 + bob)
    -- harp: a triangle frame with strings, resting on the knee
    poly(0, 26, 10, 33, 17, 26, 24)
    for x = 28, 31 do
        if x % 2 == 0 then line(x, 13 + (x - 28), x, 21 - (x - 28)) end
    end
end, 34, 32)

-- 8: a bat, wings out, shaking a tambourine
Creatures.add("bat", function(stride, bob)
    line(11 - stride, 24, 10 - stride, 31)                -- spindly legs
    line(15 + stride, 24, 16 + stride, 31)
    poly(0.7, 12, 12 + bob, 0, 6 - bob, 2, 12, 0, 16, 4, 15, 6, 20, 12, 18)   -- the wing out
    blob(8, 10 + bob, 11, 15, 0.7)                        -- body
    blob(10, 3 + bob, 9, 8, 0.7)                          -- head
    poly(0.7, 11, 4 + bob, 10, -1 + bob, 14, 3 + bob)     -- big ears
    poly(0.7, 15, 4 + bob, 18, -1 + bob, 18, 4 + bob)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(15, 6 + bob, 2, 2)                       -- eye
    gfx.drawPixel(16, 9 + bob)                            -- fang
    line(17, 14 + bob, 21, 10 - bob, 2)                   -- arm up
    -- tambourine, shaking
    blob(20, 5 - bob * 2, 8, 8, 0)
    gfx.fillRect(22, 6 - bob * 2, 1, 1)
    gfx.fillRect(25, 7 - bob * 2, 1, 1)
    gfx.fillRect(23, 11 - bob * 2, 1, 1)
end)

-- 10: a hummingbird hovering at a psaltery on a stand
Creatures.add("hummingbird", function(stride, bob)
    -- the psaltery on its stand
    line(19, 22, 17, 31)
    line(23, 22, 25, 31)
    poly(0, 14, 16, 27, 16, 25, 22, 14, 22)
    for y = 18, 21, 2 do line(15, y, 25, y) end
    -- the bird, hovering over it, wings a blur
    local y = 4 + bob * 2 + math.abs(stride)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawEllipseInRect(3, y - 2, 10, 6)
    gfx.drawEllipseInRect(5, y + 3, 9, 5)
    blob(6, y + 2, 10, 7, 0.3)                            -- body
    poly(0.3, 6, y + 6, 1, y + 10, 4, y + 6)              -- tail
    blob(13, y, 6, 6, 0)                                  -- head
    eye(16, y + 2)
    line(19, y + 3, 24, y + 9)                            -- the long bill, plucking
end)

-- ---------------------------------------------------------------- the cave

-- a nest of twigs with an egg or two in it
local function nest(x, y, eggs)
    for i = 0, eggs - 1 do blob(x + 3 + i * 6, y - 6, 6, 8, 0) end
    D.shade(0.6)
    gfx.fillEllipseInRect(x, y - 3, 6 + eggs * 6, 6)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawEllipseInRect(x, y - 3, 6 + eggs * 6, 6)
    for i = 0, eggs + 1 do line(x + 1 + i * 4, y - 2, x + 4 + i * 4, y + 1) end
end

-- a feather, lying at an angle
local function feather(x, y, dx, dy)
    line(x, y, x + dx, y + dy)
    for i = 1, 3 do
        local fx, fy = x + dx * i // 4, y + dy * i // 4
        line(fx, fy, fx - 2, fy - 2)
        line(fx, fy, fx + 2, fy - 2)
    end
end

-- their light instead of a campfire: a star caught in a lantern
local function starLantern(x, y, flicker)
    line(x, y - 30, x, y - 22)                            -- hung from the roof
    box(x - 6, y - 22, 12, 14, 0)
    local r = 4 + flicker
    gfx.setColor(gfx.kColorBlack)
    for i = 0, 4 do
        local a1 = math.rad(i * 72 - 90)
        local a2 = math.rad(i * 72 + 54)
        gfx.drawLine(x + math.cos(a1) * r, y - 15 + math.sin(a1) * r, x + math.cos(a2) * r, y - 15 + math.sin(a2) * r)
    end
    -- its glow spilling down
    line(x - 10, y - 8, x - 14, y - 2)
    line(x + 10, y - 8, x + 14, y - 2)
end

-- cx, cy: cave-mouth coordinates to the cutaway image's
local function skyCave(cx, cy)
    -- roots hanging through the roof
    for _, r in ipairs({{-40, -50, -38, -36}, {-16, -68, -12, -52}, {18, -64, 20, -46}, {44, -48, 42, -34}}) do
        line(cx(r[1]), cy(r[2]), cx(r[3]), cy(r[4]), 2)
        line(cx(r[3]), cy(r[4]), cx(r[3] - 3), cy(r[4] + 5))
    end
    -- wisps of cloud drifting in it
    cloud(cx(-64), cy(-26), 16, 8)
    cloud(cx(50), cy(-40), 18, 9)
    -- nests on the floor at either side
    nest(cx(-30), cy(6), 2)
    nest(cx(52), cy(6), 3)
    feather(cx(16), cy(4), 10, -3)
    feather(cx(-58), cy(2), 8, 2)
end

Bands.LIST.sky = {
    title = "THE WINGED ONES",
    members = {"windspirit", "cloudsheep", "thunderbird", "owl", "harpy", "roc", "pegasus", "bat", "griffin",
        "hummingbird", "phoenix"},
    cave = skyCave,
    fire = starLantern,
}
