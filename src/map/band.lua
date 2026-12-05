-- The creatures' band. Every so often a mythical creature walks across the
-- background, playing its instrument, into the cave in the mountain. Bigfoot
-- comes first and lights a fire; the next one only shows up once the one
-- before is inside. Each adds a part of Hava Nagila (see music/song), and
-- when the last one is in, the cave opens up to show them all around the
-- fire, playing the whole tune together.
--
-- How many are in the cave is saved, so the band keeps gathering across
-- runs. Lives across level changes (the cave is in every background).

import 'music/music'
import 'map/creatures'
import 'map/background'

local gfx <const> = playdate.graphics
local floor <const>, rand <const>, ceil <const> = math.floor, math.random, math.ceil

local SPEED <const> = 0.5                                     -- px per frame, in background space
local FIRST_MIN <const>, FIRST_MAX <const> = 20 * 30, 40 * 30   -- frames before the first of a run
local GAP_MIN <const>, GAP_MAX <const> = 25 * 30, 45 * 30       -- frames between creatures
local ENTER_FRAMES <const> = 24                               -- fading into the dark
local ENCORE_DELAY <const> = 10 * 30                          -- a finished band plays again each run
local STEP_FRAMES <const> = 9                                 -- walk animation speed
local MEMBERS <const> = #Song.PARTS

local function songFrames(loops)
    return ceil(loops * Song.LENGTH / Song.STEPS_PER_SECOND * 30)
end

-- ---------------------------------------------------------------- fire

local function fireImage(frame)
    local img = gfx.image.new(24, 18, gfx.kColorClear)
    gfx.pushContext(img)
        -- glow on the cave floor
        -- (the dither pattern is in the current color: white dots here)
        gfx.setColor(gfx.kColorWhite)
        ditherBlack(0.45, gfx.image.kDitherTypeBayer4x4)
        gfx.fillEllipseInRect(1, 9, 22, 9)
        -- logs
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(5, 15, 14, 3)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawLine(5, 16, 18, 16)
        gfx.setColor(gfx.kColorWhite)
        -- flames
        local lean = frame == 1 and -1 or 1
        local p = playdate.geometry.polygon.new(7, 15, 9 + lean, 7, 11, 11, 12 + lean, 3, 14, 10, 15 + lean, 6, 17, 15)
        p:close()
        gfx.fillPolygon(p)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(11, 12, 2, 3)
    gfx.popContext()
    return img
end

-- ---------------------------------------------------------------- cutaway

local CUT_W <const>, CUT_H <const> = 176, 90
local FIRE_X <const>, FIRE_Y <const> = 88, 80

-- where each member stands around the fire: {x, feet y} on the cutaway
local SPOTS <const> = {
    {88, 58},                                              -- bigfoot, behind the fire
    {64, 58}, {112, 58}, {40, 56}, {136, 56}, {18, 54}, {158, 54},
    {44, 84}, {132, 84}, {20, 84}, {156, 84},
}

-- the big fire in the cutaway: crossed logs and outlined, flickering flames
local function drawCampfire(x, y, flicker)
    local lean = flicker == 0 and -2 or 2
    local p = playdate.geometry.polygon.new(x - 12, y - 4, x - 9 + lean, y - 18, x - 4, y - 12, x + lean, y - 30,
        x + 4, y - 14, x + 8 + lean, y - 22, x + 12, y - 4)
    p:close()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillPolygon(p)
    gfx.setColor(gfx.kColorBlack)
    ditherBlack(0.25, gfx.image.kDitherTypeBayer4x4)
    gfx.fillPolygon(p)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPolygon(p)
    local core = playdate.geometry.polygon.new(x - 5, y - 4, x - lean // 2, y - 16, x + 5, y - 4)
    core:close()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillPolygon(core)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawPolygon(core)
    gfx.setLineWidth(3)
    gfx.drawLine(x - 14, y + 2, x + 14, y - 4)   -- logs
    gfx.drawLine(x - 14, y - 4, x + 14, y + 2)
    gfx.setLineWidth(1)
end

local function drawCutaway(img, playing, tick)
    img:clear(gfx.kColorClear)
    gfx.pushContext(img)
        -- the cave's inside: dark rock, lit up around the fire
        local arch = playdate.geometry.polygon.new(4, CUT_H, 2, 50, 14, 20, 40, 6, 88, 1, 136, 6, 162, 20,
            174, 50, 172, CUT_H)
        arch:close()
        gfx.setColor(gfx.kColorBlack)
        gfx.fillPolygon(arch)
        -- firelight: a soft edge of white dots, then plain light where they stand
        gfx.setClipRect(0, 0, CUT_W, CUT_H)
        gfx.setColor(gfx.kColorWhite)
        ditherBlack(0.5, gfx.image.kDitherTypeBayer8x8)
        gfx.fillEllipseInRect(FIRE_X - 86, 10, 172, 120)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillEllipseInRect(FIRE_X - 78, 18, 156, 110)
        gfx.clearClipRect()
        gfx.setColor(gfx.kColorBlack)
        gfx.drawLine(4, CUT_H - 1, CUT_W - 4, CUT_H - 1)   -- the floor
        gfx.setLineWidth(2)
        gfx.drawPolygon(arch)
        gfx.setLineWidth(1)
        -- the band, back row first; the ones on the right face left
        local pose = playing and (3 + floor(tick / 2) % 2) or 3
        for i, spot in ipairs(SPOTS) do
            if spot[2] < 70 then
                local name = Song.PARTS[i].creature
                local creature = Creatures.image(name, (playing and i % 2 == 0) and (7 - pose) or pose)
                local w, h = creature:getSize()
                creature:draw(spot[1] - w // 2, spot[2] - h, spot[1] > FIRE_X and gfx.kImageFlippedX or gfx.kImageUnflipped)
            end
        end
        -- the fire
        drawCampfire(FIRE_X, FIRE_Y, tick % 2)
        for i, spot in ipairs(SPOTS) do
            if spot[2] >= 70 then
                local name = Song.PARTS[i].creature
                local creature = Creatures.image(name, (playing and i % 2 == 0) and (7 - pose) or pose)
                local w, h = creature:getSize()
                creature:draw(spot[1] - w // 2, spot[2] - h, spot[1] > FIRE_X and gfx.kImageFlippedX or gfx.kImageUnflipped)
            end
        end
    gfx.popContext()
end

-- ---------------------------------------------------------------- band

class("Band").extends()

-- a background-space sprite: positioned on screen from the scroll
local function bgSprite(z)
    local s = gfx.sprite.new()
    s:setIgnoresDrawOffset(true)
    s:setCenter(0.5, 1)
    s:setZIndex(z)
    s:setVisible(false)
    s:add()
    return s
end

function Band:init()
    Band.super.init(self)
    self.members = math.min(Save.get("band") or 0, MEMBERS)   -- in the cave
    self.walker = nil
    self.waitLeft = rand(FIRST_MIN, FIRST_MAX)
    self.finaleLeft = 0
    self.encoreLeft = self:isComplete() and ENCORE_DELAY or nil
    self.tick = 0
    self.fireFrames = {fireImage(1), fireImage(2)}
    self.walkerSprite = bgSprite(Z.BIGFOOT)
    self.fireSprite = bgSprite(Z.BIGFOOT - 1)
    self.cutawaySprite = bgSprite(Z.BIGFOOT - 1)
    self.cutawayImage = gfx.image.new(CUT_W, CUT_H, gfx.kColorClear)
    self.cutawayShown = nil
    Music.stop()
end

function Band:isComplete()
    return self.members >= MEMBERS
end

-- the creature walking in right now, if any (its part: Song.PARTS[index])
function Band:current()
    return self.walker
end

-- debug and tests: set how many are in the cave
function Band:setMembers(n)
    self.members = math.max(0, math.min(n, MEMBERS))
    Save.set("band", self.members)
    self.walker = nil
    self.waitLeft = rand(GAP_MIN, GAP_MAX)
    self.finaleLeft = 0
    self.encoreLeft = nil
    Music.stop()
end

-- starts the next creature's walk, from the side farther from the cave
function Band:appear()
    local index = self.members + 1
    local scroll = Background.scroll()
    local caveX = Background.cave(Level.current and Level.current.background)
    local w = Creatures.size(Song.PARTS[index].creature)
    local fromLeft = caveX - scroll > DISPLAY_WIDTH / 2
    self.walker = {
        index = index,
        name = Song.PARTS[index].creature,
        dir = fromLeft and 1 or -1,
        x = fromLeft and (scroll - w) or (scroll + DISPLAY_WIDTH + w),
        frame = 0,
        entering = nil,
    }
    Music.play(index, index)
end

function Band:enterCave()
    self.walker = nil
    self.members += 1
    Save.set("band", self.members)
    Music.stop()
    if self:isComplete() then
        self.finaleLeft = songFrames(2)
        Music.play(MEMBERS, nil, 2)
    else
        self.waitLeft = rand(GAP_MIN, GAP_MAX)
    end
end

function Band:update()
    self.tick += 1
    local walker = self.walker
    if self:isComplete() then
        if self.encoreLeft then
            self.encoreLeft -= 1
            if self.encoreLeft <= 0 then
                self.encoreLeft = nil
                self.finaleLeft = songFrames(1)
                Music.play(MEMBERS, nil, 1)
            end
        end
        if self.finaleLeft > 0 then
            self.finaleLeft -= 1
            if self.finaleLeft == 0 then Music.stop() end
        end
    elseif walker then
        local caveX = Background.cave(Level.current and Level.current.background)
        if walker.entering then
            walker.entering += 1
            if walker.entering >= ENTER_FRAMES then self:enterCave() end
        else
            walker.frame += 1
            walker.x += walker.dir * SPEED
            if (walker.x - caveX) * walker.dir >= 0 then
                walker.x = caveX
                walker.entering = 0
            end
        end
    else
        self.waitLeft -= 1
        if self.waitLeft <= 0 then self:appear() end
    end
    self:show()
end

-- places and draws the walker, the fire and the cutaway for this frame
function Band:show()
    local scroll = Background.scroll()
    local kind = Level.current and Level.current.background
    local caveX, floorY = Background.cave(kind)
    local screenCave = caveX - scroll

    local walker, ws = self.walker, self.walkerSprite
    if walker then
        local pose = floor(walker.frame / STEP_FRAMES) % 2 + 1
        local img = Creatures.image(walker.name, pose)
        if walker.entering then
            img = img:fadedImage(1 - walker.entering / ENTER_FRAMES, gfx.image.kDitherTypeBayer4x4)
        end
        ws:setImage(img, walker.dir < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped)
        ws:moveTo(floor(walker.x - scroll), floorY)
        ws:setVisible(true)
    else
        ws:setVisible(false)
    end

    local complete = self:isComplete()
    local fire = self.fireSprite
    fire:setVisible(self.members > 0 and not complete)
    if fire:isVisible() then
        fire:setImage(self.fireFrames[floor(self.tick / 5) % 2 + 1])
        fire:moveTo(screenCave, floorY + 1)
    end

    local cut = self.cutawaySprite
    cut:setVisible(complete)
    if complete then
        local playing = Music.isPlaying()
        local frame = floor(self.tick / 5)
        local key = (playing and "p" or "r") .. frame
        if key ~= self.cutawayShown then
            self.cutawayShown = key
            drawCutaway(self.cutawayImage, playing, frame)
            cut:setImage(self.cutawayImage)
            cut:markDirty()
        end
        cut:moveTo(screenCave, floorY + 6)
    end
end

function Band:destroy()
    Music.stop()
    self.walkerSprite:remove()
    self.fireSprite:remove()
    self.cutawaySprite:remove()
end

Band.MEMBERS = MEMBERS
Band.songFrames = songFrames
