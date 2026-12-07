import 'crank'
import 'settings'
import 'ammo/tug'
local gfx <const> = playdate.graphics
local cos <const>, sin <const>, rad <const> = math.cos, math.sin, math.rad
local min <const>, max <const>, abs <const> = math.min, math.max, math.abs
local REEL_DEGREES <const> = 30   -- each 30 degrees of crank pulls the fall 1 frame further

local HARPOON_IMAGE <const> = Assets.image("images/guns/harpoon")   -- Settings "harpoonLook" new
local MAX_SAG <const> = 10        -- px the line droops while it pays out
local SLACK_SAG <const> = 4       -- ...and once it's hooked, between pulls
local TICK_EVERY <const> = 4      -- px between the twists drawn on the line

-- Rope drawn from the harpoon gun to the spear. Its bounds are kept to the
-- line's bounding box so only that area is redrawn each frame.
--
-- Classic: a thin straight line. New (Settings "harpoonLook"): a twisted
-- line with a white rim that droops while it pays out, pulls taut when the
-- harpoon hooks, and shudders while a hooked helicopter pulls.
class("SpearRope").extends(gfx.sprite)

function SpearRope:init()
    SpearRope.super.init(self)
    self:setCenter(0, 0)
    self:setZIndex(Z.PROJECTILE)
    self.classic = Settings.get("harpoonLook") == "classic"
    self:add()
end

-- sag: px it droops in the middle; shake: px it's jerked sideways
function SpearRope:connect(x1, y1, x2, y2, sag, shake)
    if self.classic then
        local left, top = min(x1, x2), min(y1, y2)
        self.x1, self.y1 = x1 - left, y1 - top
        self.x2, self.y2 = x2 - left, y2 - top
        self:setBounds(left, top, abs(x2 - x1) + 1, abs(y2 - y1) + 1)
        self:markDirty()
        return
    end
    -- a quadratic curve through a point pulled down (and sideways) from the middle
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    local nx, ny = 0, 0
    if len > 0 then nx, ny = -dy / len, dx / len end
    local cx = (x1 + x2) / 2 + nx * (shake or 0) * 2
    local cy = (y1 + y2) / 2 + 2 * (sag or 0) + ny * (shake or 0) * 2
    local n = math.max(3, math.min(40, math.floor(len / 5)))
    local pts = {}
    local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
    for i = 0, n do
        local t = i / n
        local u = 1 - t
        local px = u * u * x1 + 2 * u * t * cx + t * t * x2
        local py = u * u * y1 + 2 * u * t * cy + t * t * y2
        pts[#pts + 1], pts[#pts + 2] = px, py
        left, top = min(left, px), min(top, py)
        right, bottom = max(right, px), max(bottom, py)
    end
    left, top = math.floor(left) - 2, math.floor(top) - 2
    for i = 1, #pts, 2 do
        pts[i], pts[i + 1] = pts[i] - left, pts[i + 1] - top
    end
    self.points = pts
    self:setBounds(left, top, math.ceil(right) - left + 3, math.ceil(bottom) - top + 3)
    self:markDirty()
end

function SpearRope:draw()
    if self.classic then
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(1)
        gfx.drawLine(self.x1, self.y1, self.x2, self.y2)
        return
    end
    local p = self.points
    if not p then return end
    -- a white rim first, so the line shows on dark scenery too
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(3)
    for i = 1, #p - 3, 2 do gfx.drawLine(p[i], p[i + 1], p[i + 2], p[i + 3]) end
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(1)
    local walked = 0
    for i = 1, #p - 3, 2 do
        local x1, y1, x2, y2 = p[i], p[i + 1], p[i + 2], p[i + 3]
        gfx.drawLine(x1, y1, x2, y2)
        -- twists across the line, so it reads as rope
        local sx, sy = x2 - x1, y2 - y1
        local seg = math.sqrt(sx * sx + sy * sy)
        if seg > 0 then
            local ux, uy = sx / seg, sy / seg
            local d = TICK_EVERY - walked % TICK_EVERY
            while d <= seg do
                local tx, ty = x1 + ux * d, y1 + uy * d
                gfx.drawLine(tx - ux - uy, ty - uy + ux, tx + ux + uy, ty + uy - ux)
                d += TICK_EVERY
            end
            walked += seg
        end
    end
end

-- ------------------------------------------------------------ aimer

local AIM_RANGE <const> = 200
local RETICLE <const> = 8          -- half the lock-on box
local DOT_EVERY <const> = 5
-- what a harpoon hooks or skewers
local TARGETS <const> = {helicopter = true, soldier = true, jeep = true, gunner = true, bosspart = true}

-- The harpoon's aimer (Settings "harpoonAim" lock-on): a dotted line out
-- from the muzzle that stops at the first thing the harpoon would hit, with
-- a lock-on box around it. Nothing in the way: a small ring where the line
-- runs out. A wall in the way ends the line. Shown while the gun's loaded.
class("HarpoonAim").extends(gfx.sprite)

function HarpoonAim:init()
    HarpoonAim.super.init(self)
    self:setCenter(0, 0)
    self:setZIndex(Z.EFFECT)
    self:setVisible(false)
    self:add()
    ---@type table? the sprite it's locked on to
    self.target = nil
end

-- what the line from (x, y) runs into first: the sprite (nil for a wall or
-- nothing) and how far along the line, 0..1
local function firstHit(x, y, ex, ey)
    local best, bestT = nil, 1
    for _, hit in ipairs(gfx.sprite.querySpriteInfoAlongLine(x, y, ex, ey)) do
        local info = hit --[[@as {sprite: any, ti1: number}]]
        local s = info.sprite
        if info.ti1 < bestT then
            if s.tag == "wall" or s.tag == "boss" then
                best, bestT = nil, info.ti1
            elseif TARGETS[s.tag] and not s.exploded and s.phase ~= "crash" and s.state ~= "dead" then
                best, bestT = s, info.ti1
            end
        end
    end
    return best, bestT
end

function HarpoonAim:aim(x, y, angle)
    local a = rad(angle)
    local ex, ey = x + AIM_RANGE * cos(a), y + AIM_RANGE * sin(a)
    local target, t = firstHit(x, y, ex, ey)
    local hx, hy = x + (ex - x) * t, y + (ey - y) * t
    self.target = target
    local pad = RETICLE + 2
    local left, top = math.floor(min(x, hx)) - pad, math.floor(min(y, hy)) - pad
    self.x1, self.y1, self.x2, self.y2 = x - left, y - top, hx - left, hy - top
    self:setBounds(left, top, math.ceil(max(x, hx)) - left + pad, math.ceil(max(y, hy)) - top + pad)
    self:setVisible(true)
    self:markDirty()
end

function HarpoonAim:hide()
    self:setVisible(false)
    self.target = nil
end

local function bracket(x, y, r, len)
    for _, c in ipairs({{-1, -1}, {1, -1}, {-1, 1}, {1, 1}}) do
        local cx, cy = x + c[1] * r, y + c[2] * r
        gfx.drawLine(cx, cy, cx - c[1] * len, cy)
        gfx.drawLine(cx, cy, cx, cy - c[2] * len)
    end
end

function HarpoonAim:draw()
    local x1, y1, x2, y2 = self.x1, self.y1, self.x2, self.y2
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    -- dots: black with a white rim, so they show on any scenery
    if len > 0 then
        local ux, uy = dx / len, dy / len
        local stop = self.target and len - RETICLE or len
        for d = DOT_EVERY, stop, DOT_EVERY do
            local px, py = math.floor(x1 + ux * d), math.floor(y1 + uy * d)
            gfx.setColor(gfx.kColorWhite)
            gfx.fillRect(px - 1, py - 1, 4, 4)
            gfx.setColor(gfx.kColorBlack)
            gfx.fillRect(px, py, 2, 2)
        end
    end
    local cx, cy = math.floor(x2), math.floor(y2)
    if self.target then
        -- locked on: corner brackets and a centre mark
        gfx.setLineWidth(3)
        gfx.setColor(gfx.kColorWhite)
        bracket(cx, cy, RETICLE, 4)
        gfx.setLineWidth(1)
        gfx.setColor(gfx.kColorBlack)
        bracket(cx, cy, RETICLE, 4)
        gfx.fillRect(cx - 1, cy - 1, 3, 3)
    else
        gfx.setColor(gfx.kColorWhite)
        gfx.drawCircleAtPoint(cx, cy, 4)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(cx, cy, 3)
    end
end

-- A harpoon on a rope. If it hits the helicopter it hooks on and drags it
-- out of the sky; the rope stays attached until the helicopter explodes.
class("Spear").extends(gfx.sprite)

function Spear:init(gun, x, y, angle, ammo)
    Spear.super.init(self)

    self.gun = gun
    self.ammo = ammo
    self.dx = ammo.speed * cos(rad(angle))
    self.dy = ammo.speed * sin(rad(angle))

    local image = Settings.get("harpoonLook") == "new" and HARPOON_IMAGE or ammo.image
    self:setImage(image)
    self:setZIndex(Z.PROJECTILE)
    self:setRotation(angle)
    self:setCollideRect(0, 0, self.width, self.height)
    -- (x, y) is the muzzle: the spear starts with its tail there
    local half = image:getSize() / 2   -- self.width is the rotated box
    self:moveTo(x + half * cos(rad(angle)), y + half * sin(rad(angle)))
    self:add()

    self.rope = SpearRope()
end

function Spear:update()
    local heli = self.hookedHelicopter
    if heli then
        if heli.exploded then
            self:destroy()
            return
        end
        self:moveTo(heli.x + self.hookX, heli.y + self.hookY)
        if self.tug then
            -- still fighting on the line (tug-of-war)
            local result = self.tug:update()
            if result == "snapped" then
                self.tug = nil
                self:destroy()
                return
            elseif result ~= "tugging" then
                self.tug = nil
            end
        elseif heli.reel and Crank.change ~= 0 then
            -- crank to reel it in faster
            heli:reel(math.abs(Crank.change) / REEL_DEGREES)
        end
    else
        local _, _, collisions, count = self:moveWithCollisions(self.x + self.dx, self.y + self.dy)
        for i = 1, count do
            local other = collisions[i].other
            if other.tag == "soldier" or other.tag == "bosspart" or other.tag == "jeep" or other.tag == "gunner" then
                other:hit({ammo = {damage = 100}})   -- skewered, no hooking
            elseif other.tag == "boss" then
                self:destroy()   -- glances off the armour
                return
            elseif other.tag == "helicopter" and Tug.enabled() and other.hook and not other.hooked
                    and other.phase ~= "crash" and not other.exploded then
                -- hooked but still flying: a tug-of-war on the line
                self.hookedHelicopter = other
                self.hookX, self.hookY = self.x - other.x, self.y - other.y
                self:clearCollideRect()
                self.tug = Tug(self, other)
                break
            elseif other.tag == "helicopter" and other:takeDown("harpoon") then
                self.hookedHelicopter = other
                self.hookX, self.hookY = self.x - other.x, self.y - other.y
                self:clearCollideRect()
                break
            elseif other.tag == "wall" then
                self:destroy()
                return
            end
        end
        if isOutOfWorld(self.x, self.y) then
            self:destroy()
            return
        end
    end

    -- the line droops as it pays out, and goes taut once hooked
    local mx, my = self.gun:muzzle()
    local sag, shake = 0, 0
    if not heli then
        local dx, dy = self.x - mx, self.y - my
        sag = min(MAX_SAG, math.sqrt(dx * dx + dy * dy) * 0.06)
    elseif self.tug and self.tug.pulling then
        shake = (self.tug.phaseLeft // 2) % 2 == 0 and 1 or -1   -- straining
    elseif self.tug then
        sag = SLACK_SAG
    end
    self.rope:connect(mx, my, self.x, self.y, sag, shake)
end

function Spear:destroy()
    if self.tug then
        self.tug:finish()
        self.tug.heli:unhook(true)
        self.tug = nil
    end
    self.rope:remove()
    self:remove()
end

function Spear:collisionResponse()
    return gfx.sprite.kCollisionTypeOverlap
end
