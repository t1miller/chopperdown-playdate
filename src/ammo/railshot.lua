import 'effects'

local gfx <const> = playdate.graphics
local cos <const>, sin <const>, rad <const> = math.cos, math.sin, math.rad

local RANGE <const> = 460
local FLASH_FRAMES <const> = 6
-- things a rail shot damages, and things that stop it
local TARGETS <const> = {helicopter = true, soldier = true, jeep = true, gunner = true, bosspart = true}
local BLOCKERS <const> = {wall = true, boss = true}

-- The rail gun's beam: a bright flash along the path the shot took,
-- thick at first, then thin, then gone. Its bounds hug the line.
class("RailFlash").extends(gfx.sprite)

function RailFlash:init(x1, y1, x2, y2)
    RailFlash.super.init(self)
    local left, top = math.min(x1, x2) - 3, math.min(y1, y2) - 3
    self.x1, self.y1, self.x2, self.y2 = x1 - left, y1 - top, x2 - left, y2 - top
    self.frame = 0
    self:setCenter(0, 0)
    self:setBounds(left, top, math.abs(x2 - x1) + 7, math.abs(y2 - y1) + 7)
    self:setZIndex(Z.EFFECT)
    self:add()
end

function RailFlash:update()
    self.frame += 1
    if self.frame > FLASH_FRAMES then self:remove() else self:markDirty() end
end

function RailFlash:draw()
    local f = self.frame
    if f <= 2 then
        -- white-hot core with a dark edge so it shows on a white sky
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(5)
        gfx.drawLine(self.x1, self.y1, self.x2, self.y2)
        gfx.setColor(gfx.kColorWhite)
        gfx.setLineWidth(3)
        gfx.drawLine(self.x1, self.y1, self.x2, self.y2)
    else
        -- fading: a thinning, dithered trace
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(f <= 4 and 2 or 1)
        gfx.setDitherPattern(1 - (f - 2) / (FLASH_FRAMES - 1), gfx.image.kDitherTypeBayer4x4)
        gfx.drawLine(self.x1, self.y1, self.x2, self.y2)
    end
    gfx.setLineWidth(1)
end

-- Fires an instant rail shot from (x, y): it hits the first target along
-- the line (a helicopter it can't damage any more is passed through),
-- stopped by walls and armour. Returns what it hit, if anything.
function RailShot(x, y, angle, ammo, damageScale)
    local x2, y2 = x + RANGE * cos(rad(angle)), y + RANGE * sin(rad(angle))
    local hits = gfx.sprite.querySpriteInfoAlongLine(x, y, x2, y2) --[[@as SpriteLineHit[] ]]
    table.sort(hits, function(a, b) return a.ti1 < b.ti1 end)
    local endX, endY, hitSprite = x2, y2, nil
    for _, info in ipairs(hits) do
        local s = info.sprite
        local tag = s.tag
        if BLOCKERS[tag] then
            endX, endY = info.entryPoint.x, info.entryPoint.y
            Effects.impact(endX, endY)
            break
        elseif TARGETS[tag] and (s --[[@as Hittable]]):hit({ammo = ammo, damageScale = damageScale}) then
            endX, endY = info.entryPoint.x, info.entryPoint.y
            Effects.impact(endX, endY)
            hitSprite = s
            break
        end
    end
    RailFlash(x, y, endX, endY)
    return hitSprite
end
