import 'effects'
import 'gun/minigun'
import 'helicopter/bomb'
import 'helicopter/wreck'

local gfx <const> = playdate.graphics
local abs <const>, min <const>, max <const>, rand <const> = math.abs, math.min, math.max, math.random

local SCALE <const> = 1.5
local HOVER_Y <const> = 4
local ENTER_SPEED <const> = 3
local FOLLOW_EASE <const> = 0.02
local CRASH_GRAVITY <const> = 0.25
local BAR_FONT <const> = gfx.font.new("fonts/Roobert-9-Mono-Condensed")

-- Weak points, in the gunship art's coordinates (facing left), before
-- scaling. Pods attack until destroyed; the rotor is shielded until both
-- pods are gone, then starts bombing.
local PARTS <const> = {
    {name = "front", x = 26, y = 52, w = 30, h = 20, health = 150, attack = "burst", every = 80},
    {name = "rear", x = 86, y = 48, w = 30, h = 20, health = 150, attack = "spread", every = 100},
    {name = "rotor", x = 52, y = 2, w = 40, h = 22, health = 300, attack = "bombs", every = 55, shielded = true},
}
local BURST <const> = {damage = 6, speed = 3.5, isPlayerShooting = false}
local SPREAD <const> = {damage = 6, speed = 2.8, isPlayerShooting = false}

-- ------------------------------------------------------------- weak point

-- An invisible hit box over one weak point. Shots that hit it call
-- Boss:hitPart; destroyed pods take their gun with them.
class("BossPart").extends(gfx.sprite)

function BossPart:init(boss, def)
    BossPart.super.init(self)
    self.boss, self.def = boss, def
    self.tag = "bosspart"
    self.name = def.name
    self.health, self.maxHealth = def.health, def.health
    self.shielded = def.shielded or false
    self.cooldown = def.every
    self:setSize(def.w * SCALE, def.h * SCALE)
    self:setCenter(0, 0)
    self:setCollideRect(0, 0, self.width, self.height)
    self:add()
    if def.attack ~= "bombs" then
        self.gun = MiniGun(1000, BURST, 1.2)
    end
end

function BossPart:isAlive()
    return self.health > 0
end

function BossPart:center()
    return self.x + self.width / 2, self.y + self.height / 2
end

function BossPart:hit(shot)
    return self.boss:hitPart(self, shot)
end

function BossPart:collisionResponse()
    return gfx.sprite.kCollisionTypeOverlap
end

function BossPart:destroy()
    if self.gun then self.gun:remove() end
    self:remove()
end

-- --------------------------------------------------------------- boss bar

-- "BOSS" and a bar of the weak points' remaining health, top of the screen.
class("BossBar").extends(gfx.sprite)

function BossBar:init(boss)
    BossBar.super.init(self)
    self.boss = boss
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    self:setSize(DISPLAY_WIDTH - 40, 14)
    self:moveTo(20, 4)
    self:setZIndex(Z.HUD)
    self:add()
end

function BossBar:draw()
    local total, left = 0, 0
    for _, p in ipairs(self.boss.parts) do
        total += p.maxHealth
        left += max(p.health, 0)
    end
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, self.width, self.height)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.setFont(BAR_FONT)
    gfx.drawText("BOSS", 4, 0)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
    gfx.setColor(gfx.kColorWhite)
    local x, w = 44, self.width - 50
    gfx.drawRect(x, 3, w, 8)
    gfx.fillRect(x + 2, 5, (w - 4) * left / total, 4)
end

-- -------------------------------------------------------------------- boss

-- The heavy chopper that shows up every 5 waves. Its hull is armoured:
-- only the weak points take damage. It plays the same role as Helicopter
-- in Game (phase, exploded, aimPoint, onDowned, destroy, ...).
class("Boss").extends(gfx.sprite)

function Boss:init(opts)
    Boss.super.init(self)
    self.kind = "boss"
    self.tag = "boss"
    self.scale = SCALE
    ---@type fun(boss: Boss, cause: string)? set by Game: scores the kill
    self.onDowned = nil
    self.images = Assets.scaledImagetable("images/helicopter", SCALE)
    self.playerX, self.playerY = opts.playerX or PLAYER_START_X, opts.playerY or PLAYER_START_Y
    self.facingLeft = true
    self.phase = "enter"
    self.exploded = false
    self.ageFrames = 0
    self.frame = 0
    self.frozenFrames = 0
    self:setImage(self.images[1])
    self:setCenter(0, 0)
    self:setCollideRect(10, 30, self.width - 20, self.height - 50)
    self:setZIndex(Z.HELICOPTER)
    self:moveTo(self.playerX + 450, HOVER_Y)
    self:add()

    self.parts = {}
    for i, def in ipairs(PARTS) do
        self.parts[i] = BossPart(self, def)
    end
    self.bar = BossBar(self)
    self:placeParts()
end

function Boss:setTarget(x, y)
    self.playerX, self.playerY = x, y
end

function Boss:centerX()
    return self.x + self.width / 2
end

-- auto-aim goes for the next weak point that can be damaged
function Boss:currentTarget()
    for _, p in ipairs(self.parts) do
        if p:isAlive() and not p.shielded then return p end
    end
end

function Boss:aimPoint()
    local part = self:currentTarget()
    if part then return part:center() end
    return self:centerX(), self.y
end

function Boss:isFrozen() return false end

-- weak points and their guns follow the hull (mirrored when facing right)
function Boss:placeParts()
    for _, p in ipairs(self.parts) do
        local def = p.def
        local x = self.facingLeft and def.x * SCALE or self.width - (def.x + def.w) * SCALE
        p:moveTo(self.x + x, self.y + def.y * SCALE)
        if p.gun then
            local cx, cy = p:center()
            p.gun:moveTo(cx, cy)
        end
    end
end

function Boss:hitPart(part, shot)
    if self.phase == "crash" or not part:isAlive() then return false end
    local cx, cy = part:center()
    if part.shielded then
        Effects.impact(cx, cy)   -- pings off the rotor housing
        return true
    end
    local damage = shot.ammo.damage * (shot.damageScale or 1)
    damage *= playerDamageScale()
    if not shot.lit then damage *= Flashlight.damageScale(cx, cy) end   -- in the dark?
    part.health -= damage
    Sfx.heliHit()
    self.bar:markDirty()
    if part.health <= 0 then
        part.health = 0
        Effects.blast(cx, cy, 20)
        Sfx.smallBlast()
        if part.gun then part.gun:remove() part.gun = nil end
        part:clearCollideRect()
        if part.name == "rotor" then
            self:takeDown("shot")
        elseif not self.parts[1]:isAlive() and not self.parts[2]:isAlive() then
            self.parts[3].shielded = false
            Popup(self:centerX(), self.y + 20, {"ROTOR EXPOSED"})
        end
    end
    return true
end

function Boss:takeDown(cause)
    if self.phase == "crash" then return false end
    self.phase = "crash"
    self.killCause = cause or "shot"
    self.vy = 0
    Sfx.crash()
    if self.onDowned then self.onDowned(self, self.killCause) end
    return true
end

function Boss:attack(part)
    local scale = enemyTimeScale()
    part.cooldown -= scale
    if part.cooldown > 0 then return end
    part.cooldown = part.def.every
    local cx, cy = part:center()
    if part.def.attack == "burst" then
        local a = angleTo(cx, cy, self.playerX, self.playerY - 15)
        for i = 0, 3 do
            Bullet(cx + i * 4 * math.cos(math.rad(a)), cy + i * 4 * math.sin(math.rad(a)), a, BURST)
        end
        Sfx.enemyGun()
    elseif part.def.attack == "spread" then
        local a = angleTo(cx, cy, self.playerX, self.playerY - 15)
        for d = -18, 18, 18 do
            Bullet(cx, cy, a + d, SPREAD)
        end
        Sfx.enemyGun()
    elseif part.def.attack == "bombs" and not part.shielded then
        Bomb(cx, self.y + self.height - 10, 0)
    end
end

function Boss:update()
    self.ageFrames += 1
    self.frame += 1
    local scale = enemyTimeScale()
    if self.phase == "crash" then
        self.vy += CRASH_GRAVITY * scale
        self:moveBy(self.facingLeft and -0.5 or 0.5, self.vy * scale)
        if self.frame % 6 == 0 then
            Effects.blast(self.x + rand(20, self.width - 20), self.y + rand(20, self.height - 20), 14)
        end
        if self.y + self.height > DISPLAY_HEIGHT - 10 then self:explode() return end
    else
        -- glide in, then drift along above the player
        local goalX = clamp(self.playerX - self.width / 2, -40, WORLD_MAX_X - self.width + 40)
        if self.phase == "enter" then
            self:moveBy((goalX > self.x and ENTER_SPEED or -ENTER_SPEED) * scale, 0)
            if abs(goalX - self.x) < ENTER_SPEED * 2 then self.phase = "fight" end
        else
            self:moveBy((goalX - self.x) * FOLLOW_EASE * scale, 0)
            for _, p in ipairs(self.parts) do
                if p:isAlive() then self:attack(p) end
            end
        end
    end

    -- rotor spin and parts follow
    if self.frame % 2 == 0 then
        local flip = self.facingLeft and gfx.kImageUnflipped or gfx.kImageFlippedX
        self:setImage(self.images[self.phase == "crash" and 12 or (self.frame // 2) % 4 + 1], flip)
    end
    self:placeParts()
    for _, p in ipairs(self.parts) do
        if p.gun then
            p.gun:track(p.x - 1, p.y - 1, true, false, self.playerX, self.playerY)
            p.gun:moveTo(p:center())
        end
    end
end

function Boss:explode()
    if self.exploded then return end
    self.exploded = true
    for i = 0, 4 do
        Effects.blast(self.x + self.width * (0.15 + i * 0.18), self.y + self.height * (0.3 + (i % 2) * 0.3), 30)
    end
    Effects.shake(24, 7)
    Sfx.explosion()
    -- with hotwiring on, it leaves a wreck you can fly
    if Hotwire.allowed("boss") then
        local cx = clamp(self:centerX(), 40, WORLD_MAX_X - 40)
        local groundY = Map.floorBelow(cx, 120)
        if groundY then Wreck(cx, groundY, "boss") end
    end
    self:destroy()
end

function Boss:destroy()
    for _, p in ipairs(self.parts) do p:destroy() end
    self.bar:remove()
    self:remove()
end

function Boss:collisionResponse()
    return gfx.sprite.kCollisionTypeOverlap
end
