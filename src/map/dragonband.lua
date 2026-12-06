-- The dragons: Ember Crags' band. Dragons of every shape and size, the old
-- bagpiping dragon from the legends among them, each playing its part of
-- the song (member i plays Song.PARTS[i]'s instrument):
--
--    1 the elder, bearded, on the pan flute (leads them in)
--    2 Big Red, the legends' dragon, on the bagpipe
--    3 a short, stubby one beating a tabor
--    4 a fat one cranking a hurdy-gurdy
--    5 a skinny one on the lute
--    6 a two-headed one, a crumhorn in each mouth
--    7 a tall one with a giraffe's neck and a harp
--    8 a wyvern shaking a tambourine with a wingtip
--    9 a long noodle of a dragon on the shawm
--   10 a sea serpent cousin, coiled up, plucking a psaltery
--   11 a baby, eggshell still on its head, on the recorder
--
-- Their cave: dragon eggs in a nest, scorch marks up the walls, a hoard of
-- gold, a knight's sword stuck in the rock and his helmet (the bones are
-- outside, in the background: map/background).

import 'map/creatures'
import 'map/bands'

local gfx <const> = playdate.graphics
local D <const> = Creatures.draw
local blob <const>, box <const>, poly <const>, line <const>, eye <const> = D.blob, D.box, D.poly, D.line, D.eye

-- two legs from hipY down to the canvas's bottom row (`foot`)
local function legs(x, hipY, stride, w, amount, gap, foot)
    gap, foot = gap or 5, foot or 31
    box(x - stride, hipY, w, foot - hipY, amount)
    box(x + gap + stride, hipY, w, foot - hipY, amount)
end

-- a dragon's head, its top left at (x, y): a long snout, a horn and an eye
local function head(x, y, amount)
    line(x + 2, y + 1, x - 1, y - 3)                      -- horns
    line(x + 5, y + 1, x + 4, y - 3)
    blob(x, y, 9, 9, amount)                              -- skull
    poly(amount, x + 6, y + 2, x + 13, y + 3, x + 13, y + 7, x + 6, y + 8)   -- snout
    eye(x + 4, y + 3)
    gfx.drawPixel(x + 11, y + 4)                          -- nostril
end

-- a folded wing behind the shoulder at (x, y)
local function wing(x, y, amount)
    poly(amount, x, y, x - 7, y - 9, x - 7, y - 3, x - 3, y + 1)
    line(x, y, x - 5, y - 4)                              -- a rib
end

-- ---------------------------------------------------------------- the band

-- 1: the elder, stooped, with a long white beard, on the pan flute
Creatures.add("elderdragon", function(stride, bob)
    poly(0.35, 9, 21, 1, 30, 4, 31, 12, 25)               -- tail
    wing(9, 13, 0)
    legs(9, 23, stride, 4, 0.35)
    blob(6, 11 + bob, 13, 14, 0.35)                       -- body
    head(11, 4 + bob, 0.2)
    poly(0, 15, 11 + bob, 22, 11 + bob, 18, 20 + bob)     -- long white beard
    -- pan flute: pipes getting shorter to the right, at the mouth
    for i = 0, 3 do box(23 + i, 5 + bob, 2, 9 - i * 2, 0) end
    line(15, 15 + bob, 23, 12 + bob, 2)                   -- arm up to it
end)

-- 3: short and stubby, beating a tabor
Creatures.add("stubbydragon", function(stride, bob)
    poly(0.2, 7, 24, 0, 30, 3, 31, 9, 28)                 -- tail
    wing(9, 16, 0)
    legs(9, 27, stride, 5, 0.2, 4)
    blob(5, 15 + bob, 16, 14, 0.2)                        -- round body
    head(11, 8 + bob, 0.2)
    -- tabor at the hip, stick raised (bob: the stick comes down)
    box(19, 20, 8, 6, 0)
    line(19, 20, 27, 26)
    line(27, 20, 19, 26)
    line(17, 18 + bob, 24, 13 + bob * 4, 2)
end)

-- 4: fat, belly plates and all, cranking a hurdy-gurdy
Creatures.add("fatdragon", function(stride, bob)
    poly(0.3, 6, 22, 0, 29, 2, 31, 10, 27)                -- tail
    wing(9, 11, 0)
    legs(9, 27, stride, 5, 0.3, 9)
    blob(3, 8 + bob, 22, 21, 0.3)                         -- big body
    blob(9, 11 + bob, 13, 17, 0)                          -- belly
    for y = 15, 25, 4 do line(11, y + bob, 20, y + bob) end   -- belly plates
    head(15, 1 + bob, 0.2)
    -- hurdy-gurdy across the belly, the crank turning
    blob(18, 18, 14, 7, 0)
    box(22, 17, 6, 2, 0.5)
    line(18, 21, 15, 21 + bob * 3)
end, 34, 32)

-- 5: skinny, all elbows, strumming a lute
Creatures.add("skinnydragon", function(stride, bob)
    line(10, 21, 1, 29)                                   -- thin tail
    poly(1, 1, 29, 0, 26, 4, 28)                          -- its arrowhead tip
    wing(11, 11, 0)
    legs(10, 22, stride, 2, 0.2, 4)
    box(9, 9 + bob, 7, 14, 0.2)                           -- thin body
    head(10, 2 + bob, 0.1)
    -- lute: a pear-shaped body and a bent-back neck
    blob(13, 14 + bob, 9, 8, 0.3)
    gfx.fillRect(16, 17 + bob, 2, 2)                      -- sound hole
    line(21, 16 + bob, 27, 11 + bob, 2)
end)

-- 6: two heads, a crumhorn in each mouth
Creatures.add("twoheaddragon", function(stride, bob)
    poly(0.3, 8, 21, 0, 29, 3, 31, 11, 25)                -- tail
    wing(8, 13, 0)
    legs(9, 23, stride, 4, 0.3, 6)
    blob(5, 11 + bob, 16, 14, 0.3)                        -- body
    -- two necks forking up from the shoulders, a head on each
    poly(0.3, 8, 13 + bob, 8, 6 + bob, 11, 6 + bob, 12, 13 + bob)
    head(6, 3 + bob, 0.1)
    poly(0.3, 15, 14 + bob, 17, 11 + bob, 20, 11 + bob, 19, 15 + bob)
    head(15, 8 + bob, 0.1)
    -- crumhorns: straight down from each mouth, then hooked up
    for _, m in ipairs({{20, 9}, {29, 14}}) do
        local x, y = m[1], m[2] + bob
        line(x, y, x, y + 10, 2)
        line(x, y + 10, x + 2, y + 11, 2)
        line(x + 2, y + 11, x + 2, y + 8, 2)
    end
end, 32, 32)

-- 7: tall, with a giraffe's neck, and a harp to match
Creatures.add("talldragon", function(stride, bob)
    poly(0.2, 8, 31, 0, 39, 3, 41, 11, 35)                -- tail
    wing(9, 23, 0)
    legs(9, 33, stride, 4, 0.2, 5, 43)
    blob(6, 21 + bob, 13, 15, 0.2)                        -- body
    poly(0.2, 11, 23 + bob, 13, 8 + bob, 17, 8 + bob, 17, 23 + bob)   -- the long neck
    for y = 11, 20, 4 do line(14, y + bob, 17, y + bob) end           -- its stripes
    head(12, 3 + bob, 0.1)
    -- harp: a tall triangle frame with strings
    poly(0, 20, 14 + bob, 27, 22 + bob, 20, 34 + bob)
    for x = 22, 25 do
        if x % 2 == 0 then line(x, 17 + bob + (x - 22), x, 31 + bob - (x - 22)) end
    end
    line(16, 26 + bob, 21, 24 + bob, 2)                   -- arm
end, 28, 44)

-- 8: a wyvern, two legs and wings for arms, shaking a tambourine
Creatures.add("wyvern", function(stride, bob)
    poly(0.35, 8, 22, 0, 26, 1, 28, 9, 25)                -- tail
    poly(1, 0, 26, 0, 30, 3, 28)                          -- its barb
    legs(9, 23, stride, 4, 0.35)
    blob(6, 11 + bob, 13, 14, 0.35)                       -- body
    -- the wing raised, a wingtip holding the tambourine
    poly(0, 10, 13 + bob, 4, 2 - bob, 19, 4 - bob * 2, 16, 12 + bob)
    line(10, 13 + bob, 19, 4 - bob * 2)
    head(12, 5 + bob, 0.1)
    blob(19, 0 - bob * 2, 8, 8, 0)                        -- tambourine
    gfx.fillRect(21, 1 - bob * 2, 1, 1)
    gfx.fillRect(24, 2 - bob * 2, 1, 1)
    gfx.fillRect(22, 6 - bob * 2, 1, 1)
end)

-- 9: a long noodle of a dragon on four short legs, on the shawm
Creatures.add("noodledragon", function(stride, bob)
    -- the long body, in a wave
    poly(0.15, 0, 22, 6, 17, 14, 21, 22, 15, 26, 18, 22, 23, 14, 27, 6, 22, 1, 26)
    for i, x in ipairs({4, 10, 15, 20}) do
        local s = (i % 2 == 0) and stride or -stride
        box(x + s, 23, 2, 8, 0.15)
    end
    for x = 5, 21, 4 do line(x, 21, x + 1, 19) end        -- the ridge along its back
    poly(0.2, 22, 16 + bob, 23, 10 + bob, 26, 10 + bob, 26, 17 + bob)   -- neck
    head(21, 4 + bob, 0.1)
    -- shawm: a straight pipe flaring into a bell
    line(35, 10 + bob, 35, 19 + bob, 2)
    poly(0, 33, 19 + bob, 37, 19 + bob, 37, 22 + bob, 33, 22 + bob)
end, 38, 32)

-- 10: a sea serpent cousin, coiled up, plucking a psaltery
Creatures.add("seaserpent", function(stride, bob)
    -- coils, shifting as it slithers
    local s = stride
    blob(2 + s, 22, 14, 9, 0.3)
    blob(11 - s, 21, 13, 10, 0.3)
    blob(5, 14 + bob, 12, 10, 0.3)
    poly(0.3, 9, 15 + bob, 11, 7 + bob, 15, 7 + bob, 15, 16 + bob)   -- neck
    poly(0, 10, 9 + bob, 5, 6 + bob, 8, 13 + bob)         -- fin frill
    head(9, 3 + bob, 0.1)
    -- psaltery: a trapezoid box with strings
    poly(0, 16, 12 + bob, 26, 12 + bob, 24, 19 + bob, 16, 19 + bob)
    for y = 14, 17, 2 do line(17, y + bob, 24, y + bob) end
end, 28, 32)

-- 11: the baby, just hatched, eggshell for a hat, on the recorder
Creatures.add("babydragon", function(stride, bob)
    poly(0.15, 10, 26, 4, 30, 6, 31, 12, 28)              -- stub of a tail
    wing(11, 20, 0)
    legs(11, 28, stride, 3, 0.15, 4)
    blob(8, 19 + bob, 11, 11, 0.15)                       -- body
    blob(10, 11 + bob, 11, 10, 0)                         -- big head
    poly(0, 19, 14 + bob, 24, 15 + bob, 20, 18 + bob)     -- little snout
    eye(16, 14 + bob)
    -- the top half of its eggshell, a zigzag rim
    poly(0, 9, 13 + bob, 10, 7 + bob, 15, 5 + bob, 20, 7 + bob, 21, 13 + bob, 19, 11 + bob, 17, 13 + bob,
        15, 11 + bob, 13, 13 + bob, 11, 11 + bob)
    -- recorder, down from the snout
    line(23, 16 + bob, 26, 26 + bob, 2)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawPixel(24, 19 + bob)
    gfx.drawPixel(25, 22 + bob)
end)

-- ---------------------------------------------------------------- the cave

-- a dragon egg, speckled
local function egg(x, y, w, h)
    blob(x, y, w, h, 0)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPixel(x + 2, y + 3)
    gfx.drawPixel(x + w - 3, y + 2)
    gfx.drawPixel(x + w // 2, y + h - 3)
end

-- sooty streaks fanning up the rock from (x, y)
local function scorch(x, y, h, lean)
    D.shade(0.45)
    for i = -1, 1 do
        local tx = x + lean + i * 7
        gfx.fillTriangle(x - 5 + i * 3, y, x + 5 + i * 3, y, tx, y - h + math.abs(i) * 8)
    end
    gfx.setColor(gfx.kColorBlack)
end

-- cx, cy: cave-mouth coordinates to the cutaway image's
local function dragonCave(cx, cy)
    scorch(cx(-50), cy(-34), 22, 6)
    scorch(cx(54), cy(-30), 20, -6)
    scorch(cx(4), cy(-50), 18, 0)
    -- the knight's sword, run into the rock up the right wall
    line(cx(56), cy(-46), cx(44), cy(-34), 2)
    line(cx(42), cy(-38), cx(48), cy(-32), 2)            -- cross guard
    line(cx(44), cy(-34), cx(40), cy(-30), 3)            -- hilt
    -- the hoard of gold against the right wall, a crown on top
    poly(0, cx(56), cy(8), cx(62), cy(-4), cx(70), cy(-8), cx(78), cy(-2), cx(82), cy(8))
    for _, c in ipairs({{60, 2}, {66, -3}, {72, 1}, {68, 5}, {76, 3}}) do
        gfx.setColor(gfx.kColorBlack)
        gfx.drawEllipseInRect(cx(c[1]), cy(c[2]), 4, 3)
    end
    poly(0, cx(66), cy(-8), cx(66), cy(-14), cx(68), cy(-11), cx(70), cy(-15), cx(72), cy(-11), cx(74), cy(-14),
        cx(74), cy(-8))
    -- the nest, eggs in it, by the fire
    poly(0.6, cx(-30), cy(4), cx(-26), cy(8), cx(-10), cy(8), cx(-6), cy(4))
    egg(cx(-27), cy(-6), 7, 10)
    egg(cx(-20), cy(-8), 8, 12)
    egg(cx(-13), cy(-5), 7, 10)
    line(cx(-30), cy(4), cx(-6), cy(4))
    -- the knight's helmet, on its side on the floor at the left
    blob(cx(-74), cy(-2), 12, 10, 0.3)
    line(cx(-72), cy(2), cx(-64), cy(2))                 -- its visor slit
    -- bones by the fire
    line(cx(14), cy(6), cx(22), cy(4), 2)
    line(cx(-36), cy(6), cx(-30), cy(7), 2)
end

Bands.LIST.dragon = {
    title = "THE DRAGONS",
    members = {"elderdragon", "dragon", "stubbydragon", "fatdragon", "skinnydragon", "twoheaddragon",
        "talldragon", "wyvern", "noodledragon", "seaserpent", "babydragon"},
    cave = dragonCave,
}
