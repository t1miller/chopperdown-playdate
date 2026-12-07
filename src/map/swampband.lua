-- The swamp jug band: the Bayou's band. Swamp folk, the legends' goblin
-- and troll among them, each playing its part of the song (member i plays
-- Song.PARTS[i]'s part, on the swamp's nearest thing to it):
--
--    1 a bullfrog blowing a jug (leads them in)
--    2 an alligator squeezing an accordion
--    3 a weedy swamp monster beating a bass drum
--    4 the goblin on the hurdy-gurdy (from the legends)
--    5 a possum picking a banjo
--    6 the troll on the crumhorn (from the legends)
--    7 a snapping turtle plucking a washtub bass
--    8 a crawdad scraping a washboard
--    9 a mosquito buzzing a kazoo
--   10 a tree frog on the fiddle
--   11 a will-o'-the-wisp on a tin whistle
--
-- Their cave: a mud cave under cypress roots, lit by jars of fireflies,
-- with a rocking chair, fishing nets, old jugs and an alligator skull.

import 'map/creatures'
import 'map/bands'

local gfx <const> = playdate.graphics
local D <const> = Creatures.draw
local blob <const>, box <const>, poly <const>, line <const>, eye <const> = D.blob, D.box, D.poly, D.line, D.eye

-- two legs from hipY down to the bottom row
local function legs(x, hipY, stride, w, amount, gap)
    gap = gap or 5
    box(x - stride, hipY, w, 31 - hipY, amount)
    box(x + gap + stride, hipY, w, 31 - hipY, amount)
end

-- a bulging frog's eye: white, a black pupil
local function bugEye(x, y, r)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(x, y, r)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawCircleAtPoint(x, y, r)
    gfx.fillRect(x, y - 1, 2, 2)
end

-- ---------------------------------------------------------------- the band

-- 1: a fat bullfrog, throat puffing, blowing across the top of a jug
Creatures.add("bullfrog", function(stride, bob)
    blob(1, 20, 11, 10, 0.3)                              -- back haunch
    box(2 + stride, 28, 9, 3, 0.3)                        -- its long foot
    blob(4, 11 + bob, 19, 18, 0.3)                        -- squat body
    blob(11, 18 + bob, 10, 9, 0)                          -- pale belly
    blob(13, 10 - bob, 9, 7 + bob, 0)                     -- throat sac, puffing
    bugEye(9, 10 + bob, 3)
    bugEye(16, 9 + bob, 3)
    line(12, 15 + bob, 22, 14 + bob)                      -- wide mouth
    -- the jug, held up to the mouth
    blob(20, 17, 9, 12, 0.15)
    box(23, 13, 4, 5, 0.15)
    line(20, 22, 18, 20 + bob, 2)                         -- arm
end, 30, 32)

-- 2: an alligator up on its hind legs, squeezing an accordion
Creatures.add("alligator", function(stride, bob)
    poly(0.35, 8, 22, 0, 29, 0, 31, 9, 27)                -- tail on the ground
    legs(8, 24, stride, 4, 0.35)
    blob(5, 10 + bob, 13, 17, 0.35)                       -- body
    for y = 14, 23, 3 do line(10, y + bob, 15, y + bob) end   -- belly scales
    -- the long snout, teeth showing
    poly(0.35, 9, 3 + bob, 15, 2 + bob, 31, 6 + bob, 31, 10 + bob, 12, 11 + bob)
    for x = 16, 29, 3 do line(x, 8 + bob, x + 1, 10 + bob) end
    blob(10, 1 + bob, 5, 4, 0)                            -- eye bump
    eye(12, 2 + bob)
    -- the accordion: two end boards and pleats, squeezing in and out
    local w = 9 - bob * 3
    box(16, 14, 3, 11, 0.6)
    box(19 + w, 14, 3, 11, 0.6)
    for x = 19, 18 + w, 2 do line(x, 15, x + 1, 24) end
    line(19, 14, 18 + w, 14)
    line(19, 24, 18 + w, 24)
end, 32, 32)

-- 3: a swamp monster hung with weed, beating a bass drum
Creatures.add("swampmonster", function(stride, bob)
    legs(7, 24, stride, 5, 0.4, 6)
    blob(2, 4 + bob, 18, 23, 0.4)                         -- hulking body and head in one
    for x = 4, 18, 3 do line(x, 6 + bob + x % 4, x - 1, 16 + bob + x % 5) end   -- hanging weed
    bugEye(9, 9 + bob, 2)
    bugEye(15, 9 + bob, 2)
    line(9, 15 + bob, 15, 15 + bob)                       -- a frown
    -- the bass drum on its strap, the mallet coming down on the beat
    blob(16, 12, 14, 16, 0)
    blob(19, 15, 8, 10, 0.15)
    line(17 + bob, 4 + bob * 6, 23, 20, 2)
end, 32, 32)

-- 5: a possum, bare tail curled, picking a banjo
Creatures.add("possum", function(stride, bob)
    line(9, 22, 3, 24)                                    -- bare tail...
    gfx.drawArc(3, 21, 3, 90, 270)                        -- ...curled at the end
    legs(9, 24, stride, 3, 0.25, 4)
    blob(6, 12 + bob, 12, 14, 0.25)                       -- body
    blob(11, 4 + bob, 9, 9, 0.1)                          -- head
    poly(0.1, 17, 7 + bob, 23, 10 + bob, 17, 12 + bob)    -- pointy snout
    gfx.fillRect(22, 9 + bob, 2, 2)                       -- pink nose
    blob(11, 2 + bob, 4, 4, 0.5)                          -- round ears
    eye(16, 7 + bob)
    -- banjo: a round drum and a long neck
    blob(11, 16 + bob, 9, 9, 0)
    gfx.drawCircleAtPoint(15, 20 + bob, 2)
    line(19, 18 + bob, 27, 12 + bob, 2)
end)

-- 7: a snapping turtle, shell on its back, plucking a washtub bass
Creatures.add("turtle", function(stride, bob)
    legs(9, 25, stride, 4, 0.3, 4)
    blob(2, 8 + bob, 13, 19, 0.45)                        -- the shell
    line(5, 13 + bob, 12, 13 + bob)                       -- its plates
    line(4, 19 + bob, 13, 19 + bob)
    line(8, 8 + bob, 8, 26 + bob)
    blob(10, 11 + bob, 7, 15, 0.1)                        -- belly
    blob(12, 3 + bob, 8, 8, 0.2)                          -- head
    poly(1, 19, 7 + bob, 21, 8 + bob, 19, 9 + bob)        -- hooked beak
    eye(16, 5 + bob)
    -- the washtub bass: a tub upside down, a broomstick and a string
    poly(0.2, 19, 25, 28, 25, 29, 31, 18, 31)
    line(26, 3, 26, 25, 2)                                -- the stick
    line(26, 3, 21, 25)                                   -- the string
    line(16, 18 + bob, 22, 16 + bob * 2, 2)               -- plucking arm
end, 30, 32)

-- 8: a crawdad, claws up, scraping a washboard
Creatures.add("crawdad", function(stride, bob)
    for i, x in ipairs({7, 10, 13, 16}) do
        local s = (i % 2 == 0) and stride or -stride
        line(x + s, 23, x + s, 31)                        -- spindly legs
    end
    blob(9, 14 + bob, 9, 11, 0.3)                         -- segmented body
    blob(8, 20 + bob, 11, 6, 0.3)
    poly(0.3, 9, 25, 4, 29, 13, 29)                       -- tail fan
    blob(10, 6 + bob, 9, 9, 0.3)                          -- head
    eye(15, 8 + bob)
    line(16, 7 + bob, 24, 0 + bob)                        -- antennae
    line(14, 6 + bob, 20, 0 + bob)
    -- the washboard, ridged, and the claws scraping it
    box(18, 12, 8, 14, 0)
    for y = 14, 24, 2 do line(19, y, 24, y) end
    poly(0.5, 14, 16 + bob * 3, 22, 13 + bob * 3, 22, 17 + bob * 3)   -- a claw on the ridges
    poly(0.5, 4, 10 + bob, 9, 7 + bob, 8, 13 + bob)       -- the other, raised
end)

-- 9: a mosquito on long dangly legs, buzzing a kazoo
Creatures.add("mosquito", function(stride, bob)
    -- wings, a blur of beating
    gfx.setColor(gfx.kColorBlack)
    gfx.drawEllipseInRect(1, 3 - bob * 2, 12, 7)
    gfx.drawEllipseInRect(4, 6 + bob, 10, 6)
    for i, x in ipairs({9, 12, 15}) do
        local s = (i % 2 == 0) and stride or -stride
        line(x, 18, x - 3 + s, 25)                        -- long knees...
        line(x - 3 + s, 25, x - 2 + s, 31)                -- ...and shins
    end
    blob(5, 12 + bob, 11, 6, 0.55)                        -- abdomen, striped
    line(8, 12 + bob, 8, 17 + bob)
    line(11, 12 + bob, 11, 17 + bob)
    blob(13, 10 + bob, 6, 7, 0.2)                         -- thorax
    blob(17, 7 + bob, 6, 6, 0)                            -- head
    eye(20, 8 + bob)
    -- the kazoo at its mouth (instead of a proboscis)
    box(22, 10 + bob, 6, 3, 0)
    gfx.fillRect(24, 9 + bob, 2, 1)
end)

-- 10: a tree frog with sticky toes, a fiddle under its chin
Creatures.add("treefrog", function(stride, bob)
    legs(9, 23, stride, 3, 0.2, 5)
    gfx.fillRect(7 - stride, 30, 4, 2)                    -- sticky toes
    gfx.fillRect(14 + stride, 30, 4, 2)
    blob(7, 11 + bob, 12, 14, 0.2)                        -- slim body
    blob(9, 15 + bob, 8, 9, 0)                            -- belly
    blob(8, 3 + bob, 12, 9, 0.2)                          -- head
    bugEye(10, 4 + bob, 3)
    bugEye(17, 4 + bob, 3)
    line(12, 9 + bob, 18, 9 + bob)                        -- smile
    -- the fiddle under its chin, the bow sawing
    poly(0.4, 16, 10 + bob, 22, 12 + bob, 21, 18 + bob, 15, 16 + bob)
    line(20, 12 + bob, 26, 9 + bob, 2)                    -- the neck
    line(13 + bob * 3, 22, 25, 14 + bob, 1)               -- the bow
end)

-- 11: a will-o'-the-wisp, a floating flame, piping a tin whistle
Creatures.add("wisp", function(stride, bob)
    local f = stride ~= 0 and stride or (bob * 2 - 1)     -- flicker
    local y = 4 + bob * 2 - math.abs(stride)              -- it floats, bobbing
    -- the glow round it
    D.shade(0.25)
    gfx.fillEllipseInRect(3, y, 20, 24)
    -- the flame: a teardrop, its tip flickering
    poly(0, 13 + f * 2, y, 19, y + 10, 20, y + 16, 13, y + 22, 6, y + 16, 7, y + 10)
    eye(10, y + 12)
    eye(15, y + 12)
    -- a tin whistle at its mouth
    line(14, y + 16, 24, y + 22, 2)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawPixel(19, y + 19)
    gfx.drawPixel(21, y + 20)
    -- wisps trailing below it
    line(11, y + 22, 10 - f, y + 26)
    line(15, y + 22, 16 + f, y + 27)
end)

-- ---------------------------------------------------------------- the cave

-- a jar of fireflies: glass, a lid, specks of light that blink
local function jar(x, y, flicker)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRoundRect(x, y, 8, 10, 2)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRoundRect(x, y, 8, 10, 2)
    gfx.fillRect(x + 1, y - 2, 6, 2)                     -- lid
    for i, p in ipairs({{2, 3}, {5, 5}, {3, 7}, {5, 2}}) do
        if (i + flicker) % 2 == 0 then gfx.fillRect(x + p[1], y + p[2], 1, 1) end
    end
end

-- their light instead of a campfire: three jars of fireflies
local function fireflyJars(x, y, flicker)
    jar(x - 13, y - 10, flicker)
    jar(x - 4, y - 13, flicker + 1)
    jar(x + 5, y - 10, flicker)
end

-- cx, cy: cave-mouth coordinates to the cutaway image's
local function swampCave(cx, cy)
    -- cypress roots hanging through the roof
    gfx.setColor(gfx.kColorBlack)
    for _, r in ipairs({{-44, -52, -40, -38}, {-14, -70, -10, -50}, {12, -66, 16, -48}, {40, -50, 44, -36}, {-30, -60, -32, -46}}) do
        gfx.setLineWidth(2)
        gfx.drawLine(cx(r[1]), cy(r[2]), cx(r[3]), cy(r[4]))
        gfx.setLineWidth(1)
        gfx.drawLine(cx(r[3]), cy(r[4]), cx(r[3] - 3), cy(r[4] + 5))   -- rootlets
        gfx.drawLine(cx(r[3]), cy(r[4]), cx(r[3] + 3), cy(r[4] + 4))
    end
    -- a fishing net hung on the right wall
    for i = 0, 4 do
        gfx.drawLine(cx(56 + i * 4), cy(-30), cx(52 + i * 4), cy(-12))
        gfx.drawLine(cx(52), cy(-28 + i * 4), cx(72), cy(-30 + i * 4))
    end
    -- the rocking chair at the left
    gfx.setLineWidth(2)
    gfx.drawLine(cx(-70), cy(-14), cx(-66), cy(4))        -- back
    gfx.drawLine(cx(-66), cy(-2), cx(-56), cy(-2))        -- seat
    gfx.drawLine(cx(-56), cy(-2), cx(-56), cy(4))         -- front leg
    gfx.setLineWidth(1)
    gfx.drawArc(cx(-62), cy(-12), 18, 150, 210)           -- the rocker
    -- old jugs by the right wall
    for _, j in ipairs({{70, -2}, {62, 0}}) do
        blob(cx(j[1]), cy(j[2]), 7, 9, 0.3)
        box(cx(j[1] + 2), cy(j[2] - 3), 3, 3, 0.3)
    end
    gfx.setColor(gfx.kColorWhite)
    for x = 70, 74, 2 do   -- XXX on the big one
        gfx.drawLine(cx(x), cy(2), cx(x + 1), cy(4))
        gfx.drawLine(cx(x + 1), cy(2), cx(x), cy(4))
    end
    -- an alligator skull by the jars
    poly(0, cx(14), cy(4), cx(30), cy(2), cx(30), cy(6), cx(14), cy(8))
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(cx(16), cy(4), 2, 2)
    for x = 20, 28, 3 do gfx.drawPixel(cx(x), cy(7)) end
end

Bands.LIST.swamp = {
    title = "THE SWAMP JUG BAND",
    members = {"bullfrog", "alligator", "swampmonster", "goblin", "possum", "troll", "turtle", "crawdad",
        "mosquito", "treefrog", "wisp"},
    cave = swampCave,
    fire = fireflyJars,
}
