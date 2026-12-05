import 'effects'

local gfx <const> = playdate.graphics
local floor <const>, rand <const> = math.floor, math.random

local LIFETIME_FRAMES <const> = 50
local GRAVITY <const> = 0.45
local MAIN_BLAST_SIZE <const> = 34
-- smaller blasts that go off across the hull after the first one
local FOLLOW_UPS <const> = {{frame = 4, size = 16}, {frame = 9, size = 13}}

local SHEETS <const> = {
    left = Assets.imagetable("images/helicopter-explosion-left"),
    right = Assets.imagetable("images/helicopter-explosion-right"),
}

-- The helicopter blowing apart: a fireball and shake, follow-up blasts,
-- and the hull broken into tiles that are thrown up and out, then fall.
class("Explosion").extends(gfx.sprite)

function Explosion:init(x, y, facingLeft)
    Explosion.super.init(self)

    local sheet = facingLeft and SHEETS.left or SHEETS.right
    local columns, rows = sheet:getSize()
    local tileW, tileH = sheet[1]:getSize()
    self.width_, self.height_ = columns * tileW, rows * tileH
    self.originX, self.originY = x, y
    local centerX, centerY = self.width_ / 2, self.height_ / 2

    self.pieces = {}
    for i = 1, #sheet do
        local offsetX = ((i - 1) % columns) * tileW
        local offsetY = floor((i - 1) / columns) * tileH
        local piece = gfx.sprite.new(sheet[i]) --[[@as DebrisPiece]]
        piece:setCenter(0, 0)
        piece:setZIndex(Z.EXPLOSION)
        piece:moveTo(x + offsetX, y + offsetY)
        piece:add()
        -- thrown away from the middle and upward, harder near the center
        local fromCenter = (offsetX + tileW / 2 - centerX) / centerX   -- -1 .. 1
        piece.vx = fromCenter * rand(2, 5) + (rand() - 0.5) * 2
        piece.vy = -rand(2, 7) + (offsetY - centerY) / centerY * 2
        self.pieces[i] = piece
    end

    Effects.blast(x + centerX, y + centerY, MAIN_BLAST_SIZE)
    self.frame = 0
    self:add()
end

function Explosion:update()
    self.frame += 1

    for _, blast in ipairs(FOLLOW_UPS) do
        if self.frame == blast.frame then
            Effects.blast(self.originX + rand(10, self.width_ - 10), self.originY + rand(10, self.height_ - 10), blast.size)
        end
    end

    local done = self.frame >= LIFETIME_FRAMES
    for _, piece in ipairs(self.pieces) do
        if done or isOutOfWorld(piece.x, piece.y) then
            piece:remove()
        else
            piece.vy += GRAVITY
            piece.vx *= 0.98   -- a little air drag
            piece:moveBy(piece.vx, piece.vy)
        end
    end
    if done then
        self:remove()
    end
end
