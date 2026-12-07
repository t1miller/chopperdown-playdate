-- The mythical creatures of the band, each holding its instrument. Drawn
-- in code, facing right, feet on the bottom row: white bodies with black
-- outlines and a little shading, so they read against the background.
--
-- Creatures.image(name, pose): pose 1 and 2 are walking steps, 3 and 4
-- standing and playing (the instrument bobs).

local gfx <const> = playdate.graphics

Creatures = {}
Creatures.W, Creatures.H = 28, 32
local SIZES = {centaur = {34, 32}}   -- other canvases, {w, h} (feet on the bottom row)

-- ---------------------------------------------------------------- helpers

local function shade(amount)
    if amount and amount > 0 then
        gfx.setColor(gfx.kColorBlack)   -- (the dither is drawn in the current color)
        ditherBlack(amount, gfx.image.kDitherTypeBayer4x4)
    end
end

-- a filled, outlined ellipse (shade: 0 white .. 1 black)
local function blob(x, y, w, h, amount)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillEllipseInRect(x, y, w, h)
    if amount and amount > 0 then
        shade(amount)
        gfx.fillEllipseInRect(x, y, w, h)
    end
    gfx.setColor(gfx.kColorBlack)
    gfx.drawEllipseInRect(x, y, w, h)
end

local function box(x, y, w, h, amount)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x, y, w, h)
    if amount and amount > 0 then
        shade(amount)
        gfx.fillRect(x, y, w, h)
    end
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x, y, w, h)
end

local function poly(amount, ...)
    local p = playdate.geometry.polygon.new(...)
    p:close()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillPolygon(p)
    if amount and amount > 0 then
        shade(amount)
        gfx.fillPolygon(p)
    end
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPolygon(p)
end

local function line(x1, y1, x2, y2, width)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(width or 1)
    gfx.drawLine(x1, y1, x2, y2)
    gfx.setLineWidth(1)
end

-- two legs from hipY down to the ground; stride swings them apart
local function legs(x, hipY, stride, w, amount, gap)
    gap = gap or 5
    box(x - stride, hipY, w, 31 - hipY, amount)
    box(x + gap + stride, hipY, w, 31 - hipY, amount)
end

local function eye(x, y)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(x, y, 2, 2)
end

-- ---------------------------------------------------------------- creatures

local DRAW = {}

-- a hunched, shaggy ape blowing a pan flute
DRAW.bigfoot = function(stride, bob)
    legs(9, 22, stride, 4, 0.6)
    blob(5, 9 + bob, 16, 17, 0.6)                         -- shaggy body
    blob(14, 2 + bob, 9, 9, 0.6)                          -- head, pushed forward
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(19, 5 + bob, 2, 2)                       -- eye
    -- pan flute: pipes getting shorter to the right, at the mouth
    for i = 0, 3 do
        box(22 + i * 1, 4 + bob, 2, 9 - i * 2, 0)
    end
    line(15, 13 + bob, 22, 11 + bob, 2)                   -- arm up to the flute
end

-- a small dragon on its hind legs, squeezing a bagpipe
DRAW.dragon = function(stride, bob)
    poly(0.35, 9, 20, 1, 29, 4, 30, 12, 24)               -- tail
    poly(0, 8, 12, 0, 2, 4, 11, 1, 8, 10, 10)             -- wing
    line(8, 12, 2, 4)
    legs(9, 22, stride, 4, 0.35)
    blob(7, 10 + bob, 12, 15, 0.35)                       -- body
    poly(0.35, 12, 3 + bob, 22, 4 + bob, 25, 7 + bob, 13, 9 + bob)   -- long snout
    line(13, 3 + bob, 11, 0 + bob)                        -- horn
    eye(17, 4 + bob)
    -- bagpipe: tartan bag under the arm, drones over the shoulder
    blob(14, 14 + bob, 9, 7, 0.5)
    line(16, 14 + bob, 13, 3 + bob)
    line(18, 14 + bob, 16, 5 + bob)
    line(22, 16 + bob, 24, 8 + bob)                       -- blowpipe to the mouth
end

-- a bull-headed giant beating a tabor drum
DRAW.minotaur = function(stride, bob)
    legs(9, 22, stride, 4, 0.5)
    box(8, 10 + bob, 11, 13, 0.15)                        -- chest
    box(7, 19 + bob, 13, 5, 0.6)                          -- kilt
    blob(11, 2 + bob, 10, 9, 0.55)                        -- bull head
    blob(17, 6 + bob, 6, 5, 0.2)                          -- snout
    line(12, 4 + bob, 9, 0 + bob, 2)                      -- horns
    line(19, 4 + bob, 22, 0 + bob, 2)
    eye(16, 5 + bob)
    -- tabor at the hip, stick raised (bob: the stick comes down)
    box(18, 15, 8, 6, 0)
    line(18, 15, 26, 21)
    line(26, 15, 18, 21)
    line(19, 12 + bob, 25, 7 + bob * 4, 2)
end

-- a little long-nosed goblin cranking a hurdy-gurdy
DRAW.goblin = function(stride, bob)
    legs(10, 25, stride, 3, 0.45, 4)
    blob(9, 17 + bob, 10, 10, 0.45)                       -- body
    poly(0.2, 10, 12 + bob, 3, 8 + bob, 10, 15 + bob)     -- ears
    poly(0.2, 18, 12 + bob, 25, 8 + bob, 18, 15 + bob)
    blob(9, 8 + bob, 11, 10, 0.2)                         -- big head
    poly(0.2, 18, 12 + bob, 24, 15 + bob, 18, 15 + bob)   -- long nose
    eye(15, 11 + bob)
    -- hurdy-gurdy: a fiddle-shaped box across the belly, with a crank
    blob(13, 19, 13, 7, 0)
    box(17, 18, 6, 2, 0.5)                                -- keys
    line(13, 22, 10, 22 + bob * 3)                        -- crank turning
end

-- a white unicorn up on its hind legs, strumming a lute
DRAW.unicorn = function(stride, bob)
    poly(0.5, 9, 14, 2, 18, 4, 24, 9, 19)                 -- tail
    legs(9, 22, stride, 3, 0)
    for x = 8, 15, 7 do gfx.fillRect(x - stride * (x < 10 and 1 or -1), 29, 4, 2) end   -- hooves
    blob(7, 10 + bob, 12, 15, 0)                          -- body
    poly(0, 12, 4 + bob, 20, 3 + bob, 24, 8 + bob, 20, 10 + bob, 13, 12 + bob)   -- head
    poly(0.6, 10, 5 + bob, 13, 2 + bob, 14, 12 + bob, 11, 13 + bob)              -- mane
    poly(0, 17, 3 + bob, 23, -1 + bob, 19, 4 + bob)       -- horn
    eye(18, 5 + bob)
    -- lute: a pear-shaped body and a bent-back neck
    blob(12, 15 + bob, 9, 8, 0.3)
    gfx.fillRect(15, 18 + bob, 2, 2)                      -- sound hole
    line(20, 17 + bob, 27, 12 + bob, 2)
end

-- a bulky troll with a curling crumhorn
DRAW.troll = function(stride, bob)
    legs(8, 23, stride, 5, 0.65, 6)
    blob(3, 8 + bob, 19, 19, 0.65)                        -- big body
    blob(14, 3 + bob, 8, 8, 0.65)                         -- small head
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(20, 9 + bob, 1, 2)                       -- tusk
    gfx.fillRect(18, 5 + bob, 2, 2)                       -- eye
    -- crumhorn: straight down from the mouth, then a hook up at the end
    line(22, 8 + bob, 22, 20 + bob, 2)
    line(22, 20 + bob, 25, 21 + bob, 2)
    line(25, 21 + bob, 26, 17 + bob, 2)
end

-- a centaur with a small harp
DRAW.centaur = function(stride, bob)
    poly(0.55, 3, 15, 0, 22, 2, 25, 5, 18)                -- tail
    for i, x in ipairs({4, 8, 16, 20}) do
        local s = (i % 2 == 0) and stride or -stride
        box(x + s, 22, 3, 9, 0.45)
    end
    blob(2, 13, 22, 11, 0.45)                             -- horse body
    box(17, 6 + bob, 6, 10, 0.1)                          -- torso
    blob(17, 0 + bob, 7, 7, 0)                            -- head
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(17, 0 + bob, 4, 3)                       -- hair
    eye(21, 3 + bob)
    -- harp: a triangle frame with strings
    poly(0, 25, 3 + bob, 32, 10 + bob, 25, 17 + bob)
    for x = 27, 30, 1 do
        if x % 2 == 1 then line(x, 5 + bob + (x - 27), x, 15 + bob - (x - 27)) end
    end
    line(22, 9 + bob, 26, 10 + bob, 2)                    -- arm
end

-- a one-eyed giant shaking a tambourine
DRAW.cyclops = function(stride, bob)
    legs(9, 22, stride, 4, 0.2)
    box(8, 11 + bob, 12, 13, 0.4)                         -- tunic
    blob(8, 0 + bob, 12, 12, 0)                           -- big head
    blob(13, 3, 6, 5, 0)                                  -- one big eye
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(16, 4, 2, 3)
    line(18, 14 + bob, 22, 10 - bob, 2)                   -- arm up
    -- tambourine, shaking
    blob(20, 5 - bob * 2, 8, 8, 0)
    gfx.fillRect(22, 6 - bob * 2, 1, 1)
    gfx.fillRect(25, 7 - bob * 2, 1, 1)
    gfx.fillRect(23, 11 - bob * 2, 1, 1)
end

-- a griffin: eagle head and wings on a lion's body, with a shawm
DRAW.griffin = function(stride, bob)
    poly(0.4, 7, 20, 0, 24, 2, 26, 9, 22)                 -- lion tail
    poly(0, 8, 11, 1, 4, 3, 15, 8, 17)                    -- wing
    line(3, 8, 7, 13)
    line(4, 12, 8, 15)
    legs(9, 22, stride, 4, 0.35)
    blob(6, 10 + bob, 13, 14, 0.35)                       -- body
    blob(13, 2 + bob, 9, 8, 0)                            -- white eagle head
    poly(1, 21, 4 + bob, 25, 6 + bob, 21, 8 + bob)        -- hooked beak
    eye(17, 4 + bob)
    -- shawm: a straight pipe flaring into a bell
    line(22, 8 + bob, 25, 18 + bob, 2)
    poly(0, 23, 18 + bob, 28, 18 + bob, 27, 21 + bob, 24, 21 + bob)
end

-- a mermaid hopping along on her tail, plucking a psaltery
DRAW.mermaid = function(stride, bob)
    local hop = stride ~= 0 and (stride > 0 and -2 or 0) or 0
    -- tail curling down to a fluke
    poly(0.5, 10, 17 + hop, 17, 17 + hop, 16, 25 + hop, 14, 28 + hop, 11, 26 + hop)
    poly(0.5, 13, 27 + hop, 8, 31, 19, 31)                -- fluke
    poly(0.65, 10, 3 + bob + hop, 15, 1 + bob + hop, 13, 18 + bob + hop, 8, 18 + bob + hop)   -- long hair
    box(11, 9 + bob + hop, 6, 9, 0)                       -- torso
    blob(12, 2 + bob + hop, 7, 7, 0)                      -- head
    eye(16, 4 + bob + hop)
    -- psaltery: a trapezoid box with strings
    poly(0, 16, 12 + hop, 25, 12 + hop, 23, 18 + hop, 16, 18 + hop)
    for y = 14, 16, 2 do line(17, y + hop, 23, y + hop) end
end

-- a phoenix with a fiery tail, piping on a recorder
DRAW.phoenix = function(stride, bob)
    -- flames off the tail, flickering with each step
    local f = stride ~= 0 and stride or (bob * 2 - 1)
    poly(0.5, 9, 15, 0, 6 + f, 4, 13, 1, 16 - f, 6, 20, 2, 24 + f, 10, 21)
    line(10, 22, 8, 31)                                   -- thin bird legs
    line(15, 22, 17, 31)
    line(8 + stride, 31, 11 + stride, 31)
    line(15 - stride, 31, 18 - stride, 31)
    blob(7, 10 + bob, 13, 13, 0.2)                        -- body
    blob(14, 3 + bob, 8, 8, 0)                            -- head
    poly(0.5, 15, 4 + bob, 13, -1 + bob, 17, 3 + bob, 18, -1 + bob, 19, 4 + bob)   -- crest
    poly(1, 21, 6 + bob, 24, 7 + bob, 21, 8 + bob)        -- beak
    eye(18, 5 + bob)
    -- recorder: straight down and forward from the beak
    line(22, 8 + bob, 25, 19 + bob, 2)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawPixel(23, 12 + bob)
    gfx.drawPixel(24, 15 + bob)
end

-- ---------------------------------------------------------------- images

local cache = {}

function Creatures.size(name)
    local size = SIZES[name]
    if size then return size[1], size[2] end
    return Creatures.W, Creatures.H
end

-- pose 1/2: walking; 3/4: standing and playing
function Creatures.image(name, pose)
    local key = name .. pose
    if cache[key] then return cache[key] end
    local w, h = Creatures.size(name)
    local img = gfx.image.new(w, h, gfx.kColorClear)
    local stride = pose == 1 and 1 or (pose == 2 and -1 or 0)
    local bob = pose == 4 and 1 or 0
    gfx.pushContext(img)
        DRAW[name](stride, bob, w, h)
    gfx.popContext()
    cache[key] = img
    return img
end

-- The drawing helpers, for the other bands' files (map/dragonband...).
-- Drawings put the feet on the canvas's bottom row (legs reach y 31 on
-- the standard 32 px canvas).
Creatures.draw = {shade = shade, blob = blob, box = box, poly = poly, line = line, legs = legs, eye = eye}

Creatures.NAMES = {}

-- Adds a creature: draw(stride, bob, w, h) draws it on a w x h canvas
-- (default 28 x 32), facing right.
function Creatures.add(name, draw, w, h)
    DRAW[name] = draw
    if w or h then SIZES[name] = {w or Creatures.W, h or Creatures.H} end
    Creatures.NAMES[#Creatures.NAMES + 1] = name
    table.sort(Creatures.NAMES)
end

for name in pairs(DRAW) do Creatures.NAMES[#Creatures.NAMES + 1] = name end
table.sort(Creatures.NAMES)
