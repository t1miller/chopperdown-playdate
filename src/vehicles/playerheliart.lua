-- The helicopter you fly once you've hotwired a wreck (vehicles/hotwire),
-- drawn in code so it looks like yours and not a shrunken enemy: a white
-- rescue chopper with a striped tail, a big open side door you sit in, a
-- bubble windscreen, skids, a tail rotor and a long main rotor blurring
-- round. Faces right (flip it for left). Frames: four turns of the rotors
-- at each of three tilts (nose down flying forward, level, nose up braking).

local gfx <const> = playdate.graphics

PlayerHeliArt = {}

local W <const>, H <const> = 104, 62
PlayerHeliArt.W, PlayerHeliArt.H = W, H
-- the floor of the door, where you sit (fractions of the size), level
PlayerHeliArt.DOOR_X, PlayerHeliArt.DOOR_Y = 52 / W, 46 / H
PlayerHeliArt.TILTS = {8, 0, -8}   -- degrees (clockwise): nose down, level, nose up

-- one frame, level, rotors at turn 1..4
local function body(turn)
    local img = gfx.image.new(W, H, gfx.kColorClear)
    local black, white = gfx.kColorBlack, gfx.kColorWhite
    gfx.pushContext(img)
        -- the tail boom: tapering, black and white stripes, a fin at the end
        gfx.setColor(white)
        gfx.fillPolygon(4, 22, 34, 24, 34, 34, 8, 30)
        gfx.setColor(black)
        gfx.drawPolygon(4, 22, 34, 24, 34, 34, 8, 30)
        for x = 10, 30, 8 do gfx.fillPolygon(x, 23, x + 4, 23, x + 4, 33, x, 31) end
        gfx.fillPolygon(2, 10, 8, 10, 10, 24, 4, 26)        -- the fin
        -- the tail rotor, spinning
        local tr = ({{-6, 0}, {-4, -4}, {0, -6}, {4, -4}})[turn]
        gfx.setColor(black)
        gfx.drawLine(6 + tr[1], 16 + tr[2], 6 - tr[1], 16 - tr[2])
        gfx.drawCircleAtPoint(6, 16, 6)
        -- the cabin: a rounded body, the nose down to the right
        gfx.setColor(white)
        gfx.fillRoundRect(30, 14, 58, 34, 12)
        gfx.fillEllipseInRect(70, 18, 30, 28)              -- the nose
        gfx.setColor(black)
        gfx.drawRoundRect(30, 14, 58, 34, 12)
        gfx.drawArc(85, 32, 15, 0, 180)
        gfx.drawArc(85, 32, 14, 300, 360)
        -- the bubble windscreen
        gfx.setColor(white)
        gfx.fillEllipseInRect(76, 18, 22, 18)
        gfx.setColor(black)
        ditherBlack(0.25, gfx.image.kDitherTypeBayer4x4)
        gfx.fillEllipseInRect(76, 18, 22, 18)
        gfx.setColor(black)
        gfx.drawEllipseInRect(76, 18, 22, 18)
        gfx.setColor(white)
        gfx.drawArc(87, 27, 7, 300, 350)                   -- a glint
        gfx.setColor(black)
        -- the open side door, dark inside (you sit in it)
        ditherBlack(0.7, gfx.image.kDitherTypeBayer4x4)
        gfx.fillRect(40, 15, 26, 31)
        gfx.setColor(black)
        gfx.drawRect(40, 15, 26, 31)
        gfx.fillRect(40, 44, 26, 3)                         -- the door sill
        -- a red-cross-style rescue mark on the tail end of the cabin
        gfx.fillRect(32, 28, 7, 2)
        gfx.fillRect(34, 26, 2, 6)
        -- the engine hump and the rotor mast
        gfx.setColor(white)
        gfx.fillRoundRect(42, 8, 30, 8, 3)
        gfx.setColor(black)
        gfx.drawRoundRect(42, 8, 30, 8, 3)
        for x = 46, 66, 4 do gfx.drawLine(x, 10, x, 13) end   -- intake grille
        gfx.fillRect(55, 3, 4, 6)
        -- the main rotor: a long blade foreshortening as it turns, with a blur
        gfx.setColor(black)
        ditherBlack(0.85, gfx.image.kDitherTypeBayer4x4)
        gfx.fillEllipseInRect(4, 1, 98, 5)
        gfx.setColor(black)
        local half = ({48, 30, 10, 30})[turn]
        gfx.fillRect(57 - half, 2, half * 2, 3)
        gfx.fillRect(53, 1, 8, 5)                           -- the hub
        -- skids on struts
        gfx.setLineWidth(2)
        gfx.drawLine(42, 47, 38, 57)
        gfx.drawLine(76, 46, 80, 57)
        gfx.drawLine(26, 58, 92, 58)
        gfx.drawLine(92, 58, 96, 55)
        gfx.setLineWidth(1)
    gfx.popContext()
    return img
end

-- with a white edge, so it stands out on any background
local function edged(img)
    local out = gfx.image.new(W, H, gfx.kColorClear)
    gfx.pushContext(out)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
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

local frames = nil

-- frames[tilt][turn] (tilt 1..3 as TILTS)
function PlayerHeliArt.frames()
    if frames then return frames end
    frames = {}
    for t, angle in ipairs(PlayerHeliArt.TILTS) do
        frames[t] = {}
        for turn = 1, 4 do
            local img = edged(body(turn))
            if angle ~= 0 then
                local turned = gfx.image.new(W, H, gfx.kColorClear)
                gfx.pushContext(turned)
                    img:drawRotated(W / 2, H / 2, angle)
                gfx.popContext()
                img = turned
            end
            frames[t][turn] = img
        end
    end
    return frames
end
