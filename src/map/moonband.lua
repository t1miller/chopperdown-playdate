-- The moon folk: the moon's band. Aliens, a robot, a lost astronaut and the
-- moon's own creatures, each playing its part of the song (member i plays
-- Song.PARTS[i]'s part, on the moon's nearest thing to it):
--
--    1 a tall alien waving its hands at a theremin (leads them in: the
--      pan flute's part is a pure sine, just like a theremin)
--    2 little green twins blowing one space bagpipe between them
--    3 the moon rabbit pounding rice cakes in a mortar, the drum
--    4 a robot cranking a music box
--    5 a long-lost astronaut on the ukulele
--    6 a fat blob alien on a tuba (the bass)
--    7 a three-eyed alien with a laser harp
--    8 the cow that jumped over the moon, with a cowbell
--    9 a keytar alien on the harmony
--   10 a crater crab tapping crystal chimes
--   11 a moon moth on the flute (the whole tune)
--
-- Their cave: a lava tube, lit by glowing geodes, a wheel of cheese in the
-- corner, a planted flag, old footprints, and a satellite dish for a stage.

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

-- an antenna with a bobble, from (x, y) leaning dx
local function antenna(x, y, dx, h)
    line(x, y, x + dx, y - h)
    blob(x + dx - 2, y - h - 3, 4, 4, 0)
end

-- ---------------------------------------------------------------- the band

-- 1: a tall, thin alien, hands hovering over a theremin's aerials
Creatures.add("tallalien", function(stride, bob)
    legs(10, 24, stride, 2, 0.2, 4)
    box(9, 12, 6, 13, 0.2)                                -- thin body
    poly(0.2, 12, 13, 10, 4, 15, 4)                       -- long neck
    blob(7, -1 + bob, 12, 9, 0)                           -- big oval head
    antenna(10, 0 + bob, -2, 4)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillEllipseInRect(9, 2 + bob, 4, 3)               -- big black eyes
    gfx.fillEllipseInRect(14, 2 + bob, 4, 3)
    -- the theremin: a box on a stand, an upright aerial and a loop
    box(19, 18, 8, 4, 0.5)
    line(23, 22, 23, 31)
    line(26, 18, 26, 6)
    gfx.drawEllipseInRect(17, 14, 4, 4)
    -- the hands, waving near it (not touching: that's how it's played)
    line(14, 14, 21 + bob * 2, 9 - bob)
    line(14, 16, 18, 15 + bob)
end, 28, 32)

-- 2: little green twins, side by side, sharing one space bagpipe
Creatures.add("greentwins", function(stride, bob)
    for i, x in ipairs({2, 13}) do
        local s = i == 1 and stride or -stride
        legs(x + 2, 26, s, 2, 0.4, 4)
        blob(x, 14 + bob * (i - 1), 10, 13, 0.4)          -- body
        blob(x, 7 + bob * (i - 1), 10, 9, 0.4)            -- head
        antenna(x + 5, 7 + bob * (i - 1), i == 1 and -2 or 2, 4)
        eye(x + 6, 10 + bob * (i - 1))
    end
    -- the bagpipe's bag between them, a pipe to each
    blob(9, 17, 9, 7, 0)
    line(10, 18, 8, 12 + bob)
    line(17, 18, 19, 12)
    line(14, 17, 14, 8)                                   -- the drone
end, 26, 32)

-- 3: the moon rabbit, pounding rice cakes in a mortar
Creatures.add("moonrabbit", function(stride, bob)
    legs(7, 25, stride, 3, 0, 5)
    blob(4, 14, 12, 13, 0)                                -- body
    blob(7, 6, 10, 9, 0)                                  -- head
    poly(0, 8, 7, 7, -1, 10, 6)                           -- long ears
    poly(0, 12, 6, 13, -2, 15, 6)
    eye(14, 9)
    gfx.drawPixel(16, 12)                                 -- nose
    -- the mortar, and the mallet: raised, then down on the beat
    poly(0.3, 18, 22, 27, 22, 25, 31, 20, 31)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillEllipseInRect(19, 20, 7, 3)                   -- the rice cake
    gfx.setColor(gfx.kColorBlack)
    gfx.drawEllipseInRect(19, 20, 7, 3)
    if bob == 1 then
        line(14, 17, 22, 18, 2)                           -- the mallet down
        box(20, 15, 5, 5, 0.5)
    else
        line(14, 17, 18, 8, 2)                            -- up
        box(16, 4, 5, 5, 0.5)
    end
end)

-- 4: a boxy robot cranking a music box
Creatures.add("robot", function(stride, bob)
    legs(8, 24, stride, 4, 0.3, 6)
    box(5, 11 + bob, 16, 14, 0.3)                         -- body
    for i = 0, 2 do gfx.fillRect(8 + i * 4, 15 + bob, 2, 2) end   -- lights
    box(8, 2 + bob, 11, 9, 0)                             -- head
    box(10, 4 + bob, 3, 3, 1)                             -- eyes
    box(15, 4 + bob, 3, 3, 1)
    antenna(13, 2 + bob, 1, 3)
    -- the music box, its crank turning
    box(19, 16, 8, 7, 0)
    line(27, 19, 27 + bob, 15 + bob * 6)
    line(20, 20, 26, 20)
end)

-- 5: a lost astronaut, helmet visor down, on the ukulele
Creatures.add("astronaut", function(stride, bob)
    legs(8, 22, stride, 5, 0, 4)
    box(6, 11 + bob, 14, 13, 0)                           -- suit
    box(3, 12 + bob, 4, 10, 0.4)                          -- backpack
    blob(7, 1 + bob, 13, 12, 0)                           -- helmet
    gfx.setColor(gfx.kColorBlack)
    gfx.fillEllipseInRect(11, 4 + bob, 8, 6)              -- the visor
    gfx.setColor(gfx.kColorWhite)
    gfx.drawLine(13, 5 + bob, 15, 5 + bob)                -- a glint
    -- ukulele: a little guitar
    blob(12, 17 + bob, 8, 7, 0.4)
    gfx.fillRect(15, 19 + bob, 2, 2)
    line(19, 19 + bob, 26, 14 + bob, 2)
end)

-- 6: a fat blob alien, all wobble, on a tuba
Creatures.add("blobalien", function(stride, bob)
    blob(1 - stride, 8 + bob, 24, 23 - bob, 0.3)          -- one big wobbling blob
    antenna(9, 9 + bob, -3, 5)
    antenna(15, 9 + bob, 3, 5)
    eye(10, 14 + bob)
    eye(15, 14 + bob)
    -- the tuba: coiled, its bell up
    gfx.setColor(gfx.kColorBlack)
    gfx.drawCircleAtPoint(19, 22, 5)
    blob(20, 6, 10, 6, 0)                                 -- the bell
    line(22, 12, 22, 18, 2)
    line(15, 20, 13, 18 + bob)                            -- mouthpiece
end, 32, 32)

-- 7: a three-eyed alien plucking a laser harp (beams for strings)
Creatures.add("threeeyes", function(stride, bob)
    legs(9, 23, stride, 3, 0.2, 5)
    blob(6, 11 + bob, 14, 14, 0.2)                        -- body
    blob(7, 1 + bob, 13, 11, 0)                           -- head
    eye(9, 6 + bob)
    eye(13, 4 + bob)
    eye(17, 6 + bob)
    -- the laser harp: a frame and beams of light
    poly(1, 21, 2, 23, 2, 23, 31, 21, 31)
    for y = 6, 26, 5 do
        gfx.setColor(gfx.kColorBlack)
        gfx.drawLine(23, y, 28, y + 2 - bob)
    end
    line(18, 15 + bob, 25, 12 + bob * 4)                  -- plucking
end)

-- 8: the cow that jumped over the moon, ringing a cowbell
Creatures.add("mooncow", function(stride, bob)
    for i, x in ipairs({4, 8, 18, 22}) do
        local s = (i % 2 == 0) and stride or -stride
        box(x + s, 23, 3, 8, 0)
    end
    blob(2, 12, 26, 13, 0)                                -- body
    blob(6, 14, 7, 6, 0.8)                                -- patches
    blob(17, 13, 6, 5, 0.8)
    line(3, 15, 0, 20)                                    -- tail
    blob(23, 4 + bob, 9, 10, 0)                           -- head
    poly(0, 24, 5 + bob, 22, 1 + bob, 26, 4 + bob)        -- horns
    poly(0, 30, 5 + bob, 32, 1 + bob, 29, 4 + bob)
    eye(29, 7 + bob)
    -- the cowbell round its neck, swinging
    poly(0.6, 23 + bob * 2, 14, 27 + bob * 2, 14, 28 + bob * 2, 19, 22 + bob * 2, 19)
end, 34, 32)

-- 9: a keytar alien, the keyboard slung like a guitar
Creatures.add("keytaralien", function(stride, bob)
    legs(9, 23, stride, 3, 0.45, 5)
    blob(6, 11 + bob, 14, 14, 0.45)                       -- body
    blob(7, 2 + bob, 12, 10, 0.45)                        -- head
    antenna(10, 3 + bob, -3, 3)
    antenna(16, 3 + bob, 3, 3)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(10, 6 + bob, 3, 3)                       -- wide eyes
    gfx.fillRect(15, 6 + bob, 3, 3)
    -- the keytar across the body: keys, and a neck up to the right
    box(6, 17 + bob, 16, 5, 0)
    for x = 8, 20, 2 do line(x, 17 + bob, x, 20 + bob) end
    line(22, 18 + bob, 28, 12 + bob, 2)
end)

-- 10: a crater crab tapping crystal chimes with its claws
Creatures.add("crystalcrab", function(stride, bob)
    for i, x in ipairs({6, 9, 15, 18}) do
        local s = (i % 2 == 0) and stride or -stride
        line(x, 26, x - 2 + s, 31)
    end
    blob(4, 19, 18, 9, 0.35)                              -- shell
    line(10, 19, 9, 14)                                   -- eyes on stalks
    line(15, 19, 16, 14)
    blob(7, 11, 4, 4, 0)
    blob(14, 11, 4, 4, 0)
    -- the crystal chimes: shards of different lengths
    for i, h in ipairs({12, 9, 7, 5}) do
        poly(0, 20 + i * 2, 30 - h, 21 + i * 2, 30, 19 + i * 2, 30)
    end
    poly(0.6, 18, 18 - bob * 2, 24, 15 - bob * 2, 22, 20)   -- a claw tapping
end)

-- 11: a moon moth on the flute, its wings pale and spotted
Creatures.add("moonmoth", function(stride, bob)
    line(11 - stride, 22, 10 - stride, 31)                -- thin legs
    line(15 + stride, 22, 16 + stride, 31)
    -- the wings, fanning on the beat
    blob(0, 2 - bob, 13, 16, 0)
    blob(1, 15, 11, 9, 0)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawCircleAtPoint(6, 9 - bob, 2)                  -- eyespots
    gfx.drawCircleAtPoint(6, 19, 1)
    blob(9, 9 + bob, 8, 16, 0.3)                          -- furry body
    blob(11, 4 + bob, 7, 7, 0.1)                          -- head
    line(14, 4 + bob, 12, -1 + bob)                       -- feathery antennae
    line(16, 4 + bob, 19, 0 + bob)
    eye(16, 7 + bob)
    -- the flute, held sideways
    line(16, 10 + bob, 27, 12 + bob, 2)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawPixel(21, 11 + bob)
    gfx.drawPixel(24, 11 + bob)
end)

-- ---------------------------------------------------------------- the cave

-- their light instead of a campfire: a cluster of glowing geodes
local function geodes(x, y, flicker)
    for i, g in ipairs({{-12, -10, 8}, {-3, -16, 10}, {7, -11, 8}}) do
        local gx, gy, r = x + g[1], y + g[2], g[3]
        blob(gx - r // 2, gy - r // 2, r, r, 0.6)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(gx, gy, r // 2 - 2)
        gfx.setColor(gfx.kColorBlack)
        -- crystals inside, twinkling
        for k = 0, 2 do
            if (k + i + flicker) % 2 == 0 then gfx.drawLine(gx - 2 + k * 2, gy - 1, gx - 1 + k * 2, gy + 2) end
        end
    end
end

-- cx, cy: cave-mouth coordinates to the cutaway image's
local function moonCave(cx, cy)
    -- the lava tube's ribbed walls
    gfx.setColor(gfx.kColorBlack)
    for x = -60, 60, 20 do gfx.drawArc(cx(x), cy(-20), 30, 330, 30) end
    -- the satellite dish, upturned, at the back for a stage
    gfx.drawArc(cx(0), cy(-40), 26, 120, 240)
    line(cx(0), cy(-40), cx(0), cy(-24))
    -- a wheel of cheese in the corner, a wedge cut out
    poly(0, cx(56), cy(6), cx(56), cy(-4), cx(74), cy(-4), cx(74), cy(6))
    for _, h in ipairs({{60, 0}, {66, -2}, {70, 3}}) do
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(cx(h[1]), cy(h[2]), 1)
    end
    -- the flag, planted on the left, stiff (no wind)
    line(cx(-66), cy(6), cx(-66), cy(-24))
    box(cx(-65), cy(-24), 12, 8, 0)
    line(cx(-63), cy(-20), cx(-55), cy(-20))
    -- old bootprints across the floor
    for i = 0, 4 do
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(cx(-48 + i * 22), cy(5 + (i % 2)), 4, 2)
    end
end

Bands.LIST.moon = {
    title = "THE MOON FOLK",
    members = {"tallalien", "greentwins", "moonrabbit", "robot", "astronaut", "blobalien", "threeeyes", "mooncow",
        "keytaralien", "crystalcrab", "moonmoth"},
    cave = moonCave,
    fire = geodes,
}
