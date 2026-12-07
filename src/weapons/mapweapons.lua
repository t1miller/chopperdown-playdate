-- The map weapons' shots and effects (GUN_TYPE entries with mapWeapon;
-- AnimatedGun:spawnShot hands them here). Numbers are in AMMO_TYPE.
--
--   Boomerang     out in an arc to the target, back to you; hits each pass
--   HomingTorpedo steers itself to the nearest enemy; double against boats
--   FlameJet      a cone of fire while you hold it; sets things burning
--   MortarJug     a lobbed jug that bursts into a burning FirePool
--   LightningBolt the storm caller: the target, and two more it jumps to
--   TractorBeam   drags a helicopter down until it hits the ground
-- (The frost cannon's ice ball is an ordinary Bullet with an image: it
-- freezes and chills in Helicopter:hit.)

import 'weapons/damage'
import 'gun/gunart'
import 'effects'

local gfx <const> = playdate.graphics
local querySprites <const> = gfx.sprite.querySpritesInRect
local cos <const>, sin <const>, rad <const>, deg <const> = math.cos, math.sin, math.rad, math.deg
local atan <const>, sqrt <const>, abs <const>, min <const>, max <const> = math.atan, math.sqrt, math.abs, math.min, math.max
local floor <const>, rand <const>, pi <const> = math.floor, math.random, math.pi

MapWeapons = {}

local BOOMERANG_SPINS_ALL <const>, TORPEDO_HEADINGS_ALL <const>, JUG_SPINS_ALL <const> = 8, 24, 8

-- copies of an image turned to `n` headings round the circle (rotating is
-- costly on the Playdate: done once, here)
local turnedCache = {}
local function turned(name, n)
    local key = name .. n
    if turnedCache[key] then return turnedCache[key] end
    local base = assert(GunArt.shot(name))
    local list = {}
    for i = 0, n - 1 do list[i + 1] = base:rotatedImage(i * 360 / n) end
    turnedCache[key] = list
    return list
end

-- every turned shot drawn now, at start-up (main.lua), not mid-fight
function MapWeapons.prepare()
    turned("BOOMERANG", BOOMERANG_SPINS_ALL)
    turned("TORPEDO", TORPEDO_HEADINGS_ALL)
    turned("MORTAR", JUG_SPINS_ALL)
end

local function headingIndex(angle, n)
    return floor(angle / (360 / n) + 0.5) % n + 1
end

local function playerPoint()
    local p = Player.current
    if not p then return nil end
    return p.position.x, p.position.y - 18
end

-- ---------------------------------------------------------------- boomerang

local BOOMERANG_SPINS <const> = 8
local CATCH_DISTANCE <const> = 16
local BOOMERANG_LIFE <const> = 200   -- frames: then it's back in your hand regardless

class("Boomerang").extends(gfx.sprite)

-- entry: the inventory's gun (its ammo: boomerangs in hand)
function Boomerang:init(entry, x, y, angle, ammo, targetDistance)
    Boomerang.super.init(self)
    self.entry, self.ammo = entry, ammo
    self.images = turned("BOOMERANG", BOOMERANG_SPINS)
    self:setImage(self.images[1])
    self:setZIndex(Z.PROJECTILE)
    self.startX, self.startY = x, y
    self.dirX, self.dirY = cos(rad(angle)), sin(rad(angle))
    self.reach = clamp(targetDistance or ammo.reach[2], ammo.reach[1], ammo.reach[2])
    self.outFrames = math.ceil(self.reach / ammo.speed * 1.3)
    self.age = 0
    self.returning = false
    self.hitOut, self.hitBack = {}, {}
    self:moveTo(x, y)
    self:add()
end

function Boomerang:update()
    self.age += 1
    self:setImage(self.images[self.age % BOOMERANG_SPINS + 1])
    local x, y
    if not self.returning then
        -- out along the aim, easing to a stop, bowing out to one side
        local p = self.age / self.outFrames
        local along = self.reach * sin(p * pi / 2)
        local bow = 34 * sin(p * pi)
        x = self.startX + self.dirX * along - self.dirY * bow
        y = self.startY + self.dirY * along + self.dirX * bow
        if p >= 1 then self.returning = true end
    else
        -- back to your hand, speeding up
        local px, py = playerPoint()
        if not px then self:catch() return end
        local dx, dy = px - self.x, py - self.y
        local d = sqrt(dx * dx + dy * dy)
        if d < CATCH_DISTANCE or self.age > BOOMERANG_LIFE then
            self:catch()
            return
        end
        local speed = min(self.ammo.speed + (self.age - self.outFrames) * 0.15, 12)
        x, y = self.x + dx / d * speed, self.y + dy / d * speed
    end
    self:moveTo(x, y)
    if self.age % 2 == 0 then
        -- hits each enemy once going out and once coming back
        local hit = self.returning and self.hitBack or self.hitOut
        local found = querySprites(x - 9, y - 9, 18, 18)
        for i = 1, #found do
            local s = found[i]
            if Damage.TARGETS[s.tag] and not hit[s] then
                hit[s] = true
                if Damage.hit(s, self.ammo.damage) then Effects.impact(x, y) end
            end
        end
    end
end

function Boomerang:catch()
    local e = self.entry
    e.ammo = min(e.ammo + 1, e.maxAmmo)
    self:remove()
end

-- ---------------------------------------------------------------- torpedo

local TORPEDO_HEADINGS <const> = 24
local TORPEDO_LIFE <const> = 240

class("HomingTorpedo").extends(gfx.sprite)

function HomingTorpedo:init(x, y, angle, ammo)
    HomingTorpedo.super.init(self)
    self.ammo = ammo
    self.heading = angle
    self.speed = ammo.startSpeed
    self.age = 0
    self.images = turned("TORPEDO", TORPEDO_HEADINGS)
    self.shown = nil
    self:setZIndex(Z.PROJECTILE)
    self:moveTo(x, y)
    self:show()
    self:add()
end

function HomingTorpedo:show()
    local i = headingIndex(self.heading, TORPEDO_HEADINGS)
    if i ~= self.shown then
        self.shown = i
        self:setImage(self.images[i])
    end
end

function HomingTorpedo:update()
    local ammo = self.ammo
    self.age += 1
    self.speed = min(self.speed + ammo.accel, ammo.maxSpeed)
    -- steer to the nearest enemy (looked for every few frames)
    if self.age % 4 == 1 then
        local near = Damage.near(self.x, self.y, 420)
        self.target = near[1]
    end
    local t = self.target
    if t and not t.exploded and self.age > 6 then
        local tx, ty = Damage.center(t)
        local want = deg(atan(ty - self.y, tx - self.x))
        local d = (want - self.heading + 540) % 360 - 180
        self.heading += clamp(d, -ammo.turn, ammo.turn)
    end
    local a = rad(self.heading)
    local x, y = self.x + cos(a) * self.speed, self.y + sin(a) * self.speed
    self:moveTo(x, y)
    self:show()
    if self.age % 3 == 0 then
        local bx, by = x - cos(a) * 12, y - sin(a) * 12
        if Level.current and Level.current.boats then Effects.bubble(bx, by, 1) else Effects.smoke(bx, by, 1, 3) end
    end
    local found = querySprites(x - 5, y - 5, 10, 10)
    for i = 1, #found do
        local s = found[i]
        if Damage.TARGETS[s.tag] then
            local amount = ammo.damage * ((s --[[@as any]]).isBoat and ammo.boatDamage or 1)
            Damage.hit(s, amount)
            self:burst(s)
            return
        elseif s.tag == "wall" or s.tag == "boss" then
            self:burst()
            return
        end
    end
    if self.age > TORPEDO_LIFE or isOutOfWorld(x, y) or y > DISPLAY_HEIGHT then self:remove() end
end

function HomingTorpedo:burst(direct)
    Effects.blast(self.x, self.y, self.ammo.blastSize)
    Sfx.smallBlast()
    local splash = self.ammo.splash
    Damage.area(self.x, self.y, splash.radius, splash.damage, direct)
    self:remove()
end

-- ---------------------------------------------------------------- flames

local FLAME_LIFE <const> = 4   -- frames it shows after the last tick

class("FlameJet").extends(gfx.sprite)

function FlameJet:init(gun)
    FlameJet.super.init(self)
    self.gun = gun
    self.life = 0
    self.targets = {}
    self:setZIndex(Z.PROJECTILE)
    self:setCenter(0, 0)
    self:add()
end

-- each tick of the trigger: refresh it and burn what's in the cone
function FlameJet:tick(x, y, angle, ammo)
    self.life = FLAME_LIFE
    self.ammo = ammo
    self:place()
    local list = Damage.near(x, y, ammo.range, self.targets)
    for _, s in ipairs(list) do
        local cx, cy = Damage.center(s)
        local diff = (deg(atan(cy - y, cx - x)) - angle + 540) % 360 - 180
        -- (the near edge of something big can be in the cone though its
        -- middle isn't: allow a little more close up)
        local slack = Damage.distance[s] < 40 and 20 or 0
        if abs(diff) <= ammo.cone + slack then
            Damage.hit(s, ammo.damage, {kind = "flame"})
            Damage.burn(s, ammo.burnFrames)
        end
    end
end

-- follows the muzzle
function FlameJet:place()
    local gun = self.gun
    local x, y = gun:muzzle()
    self.ox, self.oy, self.angle = x, y, gun.angle
    local r = (self.ammo and self.ammo.range or 100) + 8
    self:moveTo(x - r, y - r)
    self:setSize(r * 2, r * 2)
    self:markDirty()
end

function FlameJet:update()
    if self.life <= 0 then
        if self:isVisible() then self:setVisible(false) end
        return
    end
    self.life -= 1
    if not self:isVisible() then self:setVisible(true) end
    self:place()
end

function FlameJet:draw()
    local ammo = self.ammo
    if not ammo then return end
    local r = ammo.range + 8
    local a = rad(self.angle)
    local cx, cy = r, r   -- the muzzle, in the sprite
    local spread = rad(ammo.cone)
    local t = playdate.getCurrentTimeMilliseconds() // 60
    -- puffs of flame along the cone, bigger and thinner further out
    for i = 1, 7 do
        local f = (i + t % 3 / 3) / 7
        local dist = ammo.range * f
        local wob = sin(t * 1.7 + i * 2.1) * spread * 0.6
        local px, py = cx + cos(a + wob) * dist, cy + sin(a + wob) * dist
        local size = 3 + f * 13
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(px, py, size + 1)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(0.85 - f * 0.55, gfx.image.kDitherTypeBayer4x4)
        gfx.fillCircleAtPoint(px, py, size)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(px + rand(-1, 1), py + rand(-1, 1), size * 0.35)   -- the hot core
    end
    gfx.setColor(gfx.kColorBlack)
end

-- --------------------------------------------------------------- mortar

local JUG_SPINS <const> = 8

class("MortarJug").extends(gfx.sprite)

function MortarJug:init(x, y, angle, ammo)
    MortarJug.super.init(self)
    self.ammo = ammo
    self.vx, self.vy = ammo.speed * cos(rad(angle)), ammo.speed * sin(rad(angle))
    self.images = turned("MORTAR", JUG_SPINS)
    self.age = 0
    self:setImage(self.images[1])
    self:setZIndex(Z.PROJECTILE)
    self:moveTo(x, y)
    self:add()
end

function MortarJug:update()
    self.age += 1
    self.vy += self.ammo.gravity
    local x, y = self.x + self.vx, self.y + self.vy
    self:moveTo(x, y)
    if self.age % 3 == 0 then self:setImage(self.images[(self.age // 3) % JUG_SPINS + 1]) end
    if self.age % 4 == 0 then Effects.smoke(x, y, 1, 3) end   -- the lit rag
    local found = querySprites(x - 5, y - 6, 10, 12)
    for i = 1, #found do
        local s = found[i]
        if Damage.TARGETS[s.tag] then
            Damage.hit(s, self.ammo.damage)
            self:burst(s)
            return
        elseif s.tag == "wall" or s.tag == "boss" then
            self:burst()
            return
        end
    end
    if isOutOfWorld(x, max(y, 0)) or y > DISPLAY_HEIGHT then self:remove() end
end

function MortarJug:burst(direct)
    local ammo = self.ammo
    Effects.blast(self.x, self.y, ammo.blastSize)
    Sfx.smallBlast()
    Damage.area(self.x, self.y, ammo.splash.radius, ammo.splash.damage, direct)
    -- the moonshine spills and burns on the ground below
    local groundY = Map.current and Map.current:groundY(self.x) or DISPLAY_HEIGHT - 16
    FirePool(self.x, groundY, ammo)
    self:remove()
end

-- A puddle of burning moonshine: troops and jeeps crossing it burn.
class("FirePool").extends(gfx.sprite)

local POOL_H <const> = 16

function FirePool:init(x, groundY, ammo)
    FirePool.super.init(self)
    self.ammo = ammo
    self.life = ammo.poolFrames
    self.w = ammo.poolWidth
    self.groundY = groundY
    self:setSize(self.w, POOL_H)
    self:setCenter(0.5, 1)
    self:setZIndex(Z.PROJECTILE - 1)
    self:moveTo(x, groundY)
    self:add()
end

function FirePool:update()
    self.life -= 1
    if self.life <= 0 then
        self:remove()
        return
    end
    if self.life % 3 == 0 then self:markDirty() end   -- (flickers)
    if self.life % 10 == 0 then
        local found = querySprites(self.x - self.w / 2, self.groundY - 34, self.w, 34)
        for i = 1, #found do
            local s = found[i]
            local tag = s.tag
            if tag == "soldier" or tag == "jeep" or tag == "gunner" or tag == "prop" then
                Damage.hit(s, 4, {kind = "flame"})
                Damage.burn(s, self.ammo.burnFrames)
            end
        end
    end
end

function FirePool:draw()
    local w = self.w
    local fade = min(1, self.life / 30)
    -- the puddle
    gfx.setColor(gfx.kColorBlack)
    ditherBlack(0.5)
    gfx.fillEllipseInRect(0, POOL_H - 4, w, 4)
    -- tongues of flame along it
    local t = self.life
    for i = 0, 5 do
        local fx = 4 + i * (w - 8) / 5
        local h = (5 + ((t * 7 + i * 13) % 9)) * fade
        gfx.setColor(gfx.kColorWhite)
        gfx.fillTriangle(fx - 4, POOL_H - 2, fx + 4, POOL_H - 2, fx + (i % 2 == 0 and 1 or -1), POOL_H - 2 - h - 1)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(0.7)
        gfx.fillTriangle(fx - 3, POOL_H - 2, fx + 3, POOL_H - 2, fx + (i % 2 == 0 and 1 or -1), POOL_H - 2 - h)
    end
    gfx.setColor(gfx.kColorBlack)
end

-- ------------------------------------------------------------ lightning

local BOLT_FRAMES <const> = 8

class("LightningBolt").extends(gfx.sprite)

-- points: a flat list of x, y the bolt passes through
function LightningBolt:init(points)
    LightningBolt.super.init(self)
    -- jagged: each leg broken into kinks
    local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
    local pts = {}
    for i = 1, #points - 2, 2 do
        local x1, y1, x2, y2 = points[i], points[i + 1], points[i + 2], points[i + 3]
        local legs = max(2, floor(sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 14))
        for k = 0, legs - 1 do
            local f = k / legs
            local j = k == 0 and 0 or 7
            pts[#pts + 1] = x1 + (x2 - x1) * f + rand(-j, j)
            pts[#pts + 1] = y1 + (y2 - y1) * f + rand(-j, j)
        end
    end
    pts[#pts + 1], pts[#pts + 2] = points[#points - 1], points[#points]
    for i = 1, #pts, 2 do
        left, right = min(left, pts[i]), max(right, pts[i])
        top, bottom = min(top, pts[i + 1]), max(bottom, pts[i + 1])
    end
    left, top = floor(left) - 4, floor(top) - 4
    for i = 1, #pts, 2 do pts[i], pts[i + 1] = pts[i] - left, pts[i + 1] - top end
    self.pts = pts
    self.life = BOLT_FRAMES
    self:setCenter(0, 0)
    self:setSize(math.ceil(right) - left + 5, math.ceil(bottom) - top + 5)
    self:moveTo(left, top)
    self:setZIndex(Z.EFFECT)
    self:add()
end

function LightningBolt:update()
    self.life -= 1
    if self.life <= 0 then self:remove() return end
    if self.life % 2 == 0 then self:markDirty() end
end

function LightningBolt:draw()
    if self.life % 4 == 1 then return end   -- (flickers)
    local p = self.pts
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(4)
    for i = 1, #p - 3, 2 do gfx.drawLine(p[i], p[i + 1], p[i + 2], p[i + 3]) end
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    for i = 1, #p - 3, 2 do gfx.drawLine(p[i], p[i + 1], p[i + 2], p[i + 3]) end
    gfx.setLineWidth(1)
end

-- the storm caller: the enemy at the aim point (or the nearest in range),
-- then on to the nearest not yet struck, `chain` in all
function MapWeapons.storm(x, y, angle, ammo, aimX, aimY)
    local first = Damage.near(aimX, aimY, 30)[1]
    if first then
        local fx, fy = Damage.center(first)
        if sqrt((fx - x) ^ 2 + (fy - y) ^ 2) > ammo.range then first = nil end
    end
    first = first or Damage.near(x, y, ammo.range)[1]
    local points = {x, y}
    if not first then
        -- nothing to strike: a fizzle into the air
        points[3], points[4] = x + cos(rad(angle)) * 90, y + sin(rad(angle)) * 90
        LightningBolt(points)
        return
    end
    local struck = {}
    local target = first
    for _ = 1, ammo.chain do
        struck[target] = true
        local tx, ty = Damage.center(target)
        points[#points + 1], points[#points + 2] = tx, ty
        Damage.hit(target, ammo.damage, {kind = "lightning"})
        Effects.impact(tx, ty)
        -- the nearest not yet struck within reach of any that was
        local nextOne, best = nil, math.huge
        for i = 1, #points - 2, 2 do
            local sx, sy = points[i + 2], points[i + 3]
            for _, s in ipairs(Damage.near(sx, sy, ammo.chainRange)) do
                if not struck[s] and Damage.distance[s] < best then
                    nextOne, best = s, Damage.distance[s]
                end
            end
        end
        if not nextOne then break end
        target = nextOne
    end
    LightningBolt(points)
end

-- --------------------------------------------------------------- tractor

local BEAM_LIFE <const> = 3

class("TractorBeam").extends(gfx.sprite)

function TractorBeam:init(gun)
    TractorBeam.super.init(self)
    self.gun = gun
    self.life = 0
    self:setCenter(0, 0)
    self:setZIndex(Z.PROJECTILE)
    self:add()
end

-- each tick: grab what's at the aim point (a helicopter: pulled down; a
-- boss's part: damaged) and show the beam to it
function TractorBeam:tick(x, y, ammo, aimX, aimY)
    self.life = BEAM_LIFE
    local target = nil
    for _, s in ipairs(Damage.near(aimX, aimY, 40)) do
        if s.tag == "helicopter" or s.tag == "bosspart" then
            target = s
            break
        end
    end
    local tx, ty
    if target then
        tx, ty = Damage.center(target)
        if sqrt((tx - x) ^ 2 + (ty - y) ^ 2) > ammo.range then target = nil end
    end
    if target and target.tag == "helicopter" then
        (target --[[@as Helicopter]]):tractor(ammo.pull)
    elseif target then
        Damage.hit(target, ammo.bossDamage, {kind = "beam"})
    end
    if not target then
        local a = rad(self.gun.angle)
        tx, ty = x + cos(a) * 60, y + sin(a) * 60   -- reaching for nothing
    end
    self.x1, self.y1, self.x2, self.y2 = x, y, tx, ty
    self.locked = target ~= nil
    local left, top = floor(min(x, tx)) - 10, floor(min(y, ty)) - 10
    self.left, self.top = left, top
    self:setSize(math.ceil(abs(tx - x)) + 21, math.ceil(abs(ty - y)) + 21)
    self:moveTo(left, top)
    self:setVisible(true)
    self:markDirty()
end

function TractorBeam:update()
    if self.life <= 0 then
        if self:isVisible() then self:setVisible(false) end
        return
    end
    self.life -= 1
end

function TractorBeam:draw()
    if not self.x1 then return end
    local x1, y1 = self.x1 - self.left, self.y1 - self.top
    local x2, y2 = self.x2 - self.left, self.y2 - self.top
    local dx, dy = x2 - x1, y2 - y1
    local len = max(1, sqrt(dx * dx + dy * dy))
    local nx, ny = -dy / len, dx / len
    local t = playdate.getCurrentTimeMilliseconds() // 50
    -- two wavy strands, and rings travelling down the beam
    for strand = -1, 1, 2 do
        local px, py = x1, y1
        for i = 1, 10 do
            local f = i / 10
            local w = sin(f * 12 + t * 0.8 * strand) * 4 * strand
            local qx, qy = x1 + dx * f + nx * w, y1 + dy * f + ny * w
            gfx.setColor(gfx.kColorWhite)
            gfx.setLineWidth(3)
            gfx.drawLine(px, py, qx, qy)
            gfx.setColor(gfx.kColorBlack)
            gfx.setLineWidth(1)
            gfx.drawLine(px, py, qx, qy)
            px, py = qx, qy
        end
    end
    for k = 0, 2 do
        local f = ((t % 10) / 10 + k / 3) % 1
        local cx, cy = x1 + dx * f, y1 + dy * f
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(cx, cy, 4)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(cx, cy, 4)
    end
    if self.locked then
        gfx.drawCircleAtPoint(x2, y2, 8 + t % 3)
    end
end

-- ------------------------------------------------------------- frost mark

local FROST_IMAGE = nil
local function frostImage()
    if FROST_IMAGE then return FROST_IMAGE end
    local img = gfx.image.new(40, 22, gfx.kColorClear)
    gfx.pushContext(img)
        for _, p in ipairs({{8, 8}, {22, 5}, {33, 12}, {15, 16}, {28, 18}}) do
            local x, y = p[1], p[2]
            gfx.setColor(gfx.kColorWhite)
            gfx.setLineWidth(3)
            gfx.drawLine(x - 4, y, x + 4, y)
            gfx.drawLine(x, y - 4, x, y + 4)
            gfx.drawLine(x - 3, y - 3, x + 3, y + 3)
            gfx.drawLine(x - 3, y + 3, x + 3, y - 3)
            gfx.setColor(gfx.kColorBlack)
            gfx.setLineWidth(1)
            gfx.drawLine(x - 3, y, x + 3, y)
            gfx.drawLine(x, y - 3, x, y + 3)
        end
    gfx.popContext()
    FROST_IMAGE = img
    return img
end

-- snowflakes on a chilled helicopter (the next hit does double)
class("FrostMark").extends(gfx.sprite)

function FrostMark:init(heli)
    FrostMark.super.init(self, frostImage())
    self.heli = heli
    self:setZIndex(Z.HELICOPTER + 2)
    self:add()
    self:update()
end

function FrostMark:update()
    local h = self.heli
    if h.exploded or (h.chilledLeft or 0) <= 0 then
        h.frostMark = nil
        self:remove()
        return
    end
    self:moveTo(h.x + h.width / 2, h.y + h.height / 2)
    self:setVisible(h.chilledLeft > 20 or h.chilledLeft % 6 < 3)
end
