local gfx <const> = playdate.graphics

-- Trails behind the new-look shots (Settings "weaponLook"): rocket and
-- a-bomb exhaust, the grenade's fizzing fuse.
--
-- A puff is a sprite stepping through pre-drawn frames (tools/weapon_art.py
-- puff-new): no drawing in Lua. A fixed ring of them is reused, oldest
-- first, so a trail never makes new sprites or piles them up.
Trail = {}

local POOL_SIZE <const> = 24

-- frames of images/guns/puff-new, how many game frames each shows, and how
-- fast it rises
local KINDS <const> = {
    exhaust = {first = 1, last = 8, hold = 2, rise = 0.25},   -- a hot flash, swelling grey, thinning out
    spark = {first = 9, last = 11, hold = 2, rise = 0},
}

local images = nil
local pool, nextIndex = {}, 1

class("TrailPuff").extends(gfx.sprite)

function TrailPuff:init()
    TrailPuff.super.init(self)
    self:setZIndex(Z.PROJECTILE - 1)   -- behind the shot
end

function TrailPuff:start(x, y, kind, frames)
    self.images = frames
    self.kind = kind
    self.frameIndex, self.age = kind.first, 0
    self.px, self.py = x, y
    self:setImage(frames[kind.first])
    self:moveTo(x, y)
    -- (taken off first: it may still be showing, or been cleared off with every other sprite)
    self:remove()
    self:add()
end

function TrailPuff:update()
    local kind = self.kind
    self.age += 1
    if self.age % kind.hold == 0 then
        self.frameIndex += 1
        if self.frameIndex > kind.last then
            self:remove()
            return
        end
        self:setImage(self.images[self.frameIndex])
    end
    if kind.rise > 0 then
        self.py -= kind.rise
        self:moveTo(self.px, self.py)
    end
end

-- a puff of `kind` ("exhaust" or "spark") at (x, y)
function Trail.puff(x, y, kind)
    local frames = images or Assets.imagetable("images/guns/puff-new")
    images = frames
    local p = pool[nextIndex]
    if not p then
        p = TrailPuff()
        pool[nextIndex] = p
    end
    nextIndex = nextIndex % POOL_SIZE + 1
    p:start(x, y, KINDS[kind], frames)
end
