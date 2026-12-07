import 'gun_ammo_types'
import 'perk_types'
import 'rng'
import 'effects'
import 'progress'
import 'map/siren'
import 'map/crateart'
import 'crank'
import 'settings'

local gfx <const> = playdate.graphics
local frameTimer <const> = playdate.frameTimer

local START_Y <const> = -50
local FALL_FRAMES <const> = 200
local CRATE_SIZE <const> = 30
local LIFETIME_FRAMES <const> = 8 * 30     -- a landed crate disappears after 8 s
local GOLD_LIFETIME_FRAMES <const> = 20 * 30   -- a map weapon's gold crate after 20
local BLINK_FRAMES <const> = 2 * 30        -- and blinks for the last 2

-- What a crate can contain, with its parachute (falling) and landed images.
-- Every entry is equally likely.
local CRATE_TYPES <const> = {
    {item = GUN_NAMES.ABOMB, parachute = "parachuteABomb", crate = "abombcrate"},
    {item = GUN_NAMES.GRENADE, parachute = "parachuteGrenade", crate = "grenadecrate"},
    {item = GUN_NAMES.RPG, parachute = "parachuteBazooka", crate = "bazookacrate"},
    {item = GUN_NAMES.RAIL, parachute = "parachuteRail", crate = "railcrate"},
    {item = GUN_NAMES.SPEAR, parachute = "parachuteSpear", crate = "spearcrate"},
    {item = GUN_NAMES.SHOTGUN, parachute = "parachuteShotgun", crate = "shotguncrate"},
    {item = GUN_NAMES.UZI, parachute = "parachuteUzi", crate = "uzicrate"},
    {item = PERK_NAMES.ADD_HEALTH, parachute = "parachuteHealth", crate = "healthcrate"},
    {item = PERK_NAMES.INVINCIBLE, parachute = "parachuteShield", crate = "shieldcrate"},
    {item = PERK_NAMES.INFINITE_AMMO, parachute = "parachuteInfiniteAmmo", crate = "infiniteammocrate"},
    {item = PERK_NAMES.X3_DAMAGE, parachute = "parachute3xDamage", crate = "3xdamagecrate"},
    {item = PERK_NAMES.TIME_SLOW, parachute = "parachuteSlow", crate = "slowcrate"},
}

-- What crates can contain right now. A-bomb crates are an unlock (except
-- in the daily challenge, where everyone gets the same crates).
function Crate_pool()
    local stats = Save.get("stats") or {}
    local daily = Crate.daily
    local pool = {}
    for _, kind in ipairs(CRATE_TYPES) do
        if daily or Progress.isUnlocked(kind.item, stats) then pool[#pool + 1] = kind end
    end
    -- the air-raid siren (a crank experiment; never in the daily, so the
    -- daily's crates stay the same for everyone)
    if Settings.on("siren") and not daily then pool[#pool + 1] = Siren_crateKind() end
    return pool
end

local function crateImage(name)
    return Assets.image("images/crates/" .. name)
end

-- a kind's parachute and landed images: drawn in code (map/crateart) with
-- Settings "crateLook" new, and always for gold crates (they have no
-- image files); classic is the old images
local function kindImages(kind)
    if kind.gold or Settings.get("crateLook") == "new" then
        return CrateArt.parachute(kind.item), CrateArt.crate(kind.item)
    end
    return kind.parachuteImage or crateImage(kind.parachute), kind.crateImage or crateImage(kind.crate)
end

-- Floats down on a parachute (steerable with the crank, Settings
-- "crateSteer"), then sits on the ground until the player
-- walks into it, it expires (blinking first), or a helicopter shoots it.
class("Crate").extends(gfx.sprite)

Crate.pool = Crate_pool
Crate.daily = false

-- centerX: where to drop it (kept inside the map). itemName: what it holds;
-- nil picks one from the seeded crate sequence. A map weapon (GUN_TYPE
-- `mapWeapon`, never in the random pool) comes in a gold crate: it lasts
-- 20 s on the ground and is `tough` (enemy fire doesn't break it).
function Crate:init(centerX, itemName)
    Crate.super.init(self)

    self.tag = "crate"
    if itemName then
        for _, kind in ipairs(CRATE_TYPES) do
            if kind.item == itemName then self.kind = kind end
        end
        if itemName == "SIREN" then self.kind = Siren_crateKind() end
        local gun = GUN_TYPE[itemName]
        if gun and gun.mapWeapon then self.kind = {item = itemName, gold = true} end
        assert(self.kind, "no crate for " .. itemName)
    else
        self.kind = Rngs.crates:pick(Crate.pool())
    end
    self.itemName = self.kind.item
    self.landed = false
    self.tough = self.kind.gold == true

    local image, landedImage = kindImages(self.kind)
    self.landedImage = landedImage
    local w, h = image:getSize()
    self:setImage(image)
    self:setCenter(0, 0)
    -- only the box under the parachute is solid
    self:setCollideRect(w / 2 - CRATE_SIZE / 2, h - CRATE_SIZE, CRATE_SIZE, CRATE_SIZE)
    self:setZIndex(Z.CRATE)
    self:moveTo(clamp(centerX - w / 2, TILE_SIZE, WORLD_MAX_X - w), START_Y)
    self:add()

    self.fallTimer = frameTimer.new(FALL_FRAMES, START_Y, DISPLAY_HEIGHT, playdate.easingFunctions.inSine)
end

function Crate:update()
    if self.landed then
        self.lifeLeft -= 1
        if self.lifeLeft <= 0 then
            self:shatter()
        elseif self.lifeLeft < BLINK_FRAMES then
            self:setVisible(self.lifeLeft % 8 >= 4)
        end
        return
    end
    if not self.fallTimer then return end

    -- Settings "crateSteer": with the crank out, turning it steers the chute
    local x = self.x
    if Settings.on("crateSteer") and not Crank.docked and Crank.change ~= 0 then
        local dx = clamp(Crank.change * Settings.get("crateSteerStrength"), -4, 4)
        x = clamp(x + dx, TILE_SIZE, WORLD_MAX_X - self.width)
    end
    local _, _, collisions, count = self:moveWithCollisions(x, self.fallTimer.value)
    for i = 1, count do
        if collisions[i].other.tag == "wall" then
            self:land()
            return
        end
    end
end

-- swap the parachute for the plain crate, sitting where the box was
function Crate:land()
    self.fallTimer:remove()
    self.fallTimer = nil

    local boxX = self.x + self.width / 2 - 3
    local boxY = self.y + self.height - CRATE_SIZE / 2
    self:setImage(self.landedImage)
    self:setCenter(0.5, 0.5)
    self:moveTo(boxX, boxY)
    self:setCollideRect(0, 0, self.width, self.height)
    self.landed = true
    self.lifeLeft = self.tough and GOLD_LIFETIME_FRAMES or LIFETIME_FRAMES
end

-- gone with a puff: expired, or shot by a helicopter
function Crate:shatter()
    Effects.impact(self.x, self.y)
    self:pickUp()
end

function Crate:pickUp()
    if self.fallTimer then
        self.fallTimer:remove()
    end
    self:remove()
end

function Crate:collisionResponse(other)
    if other.tag == "wall" then
        return gfx.sprite.kCollisionTypeSlide
    end
    return gfx.sprite.kCollisionTypeOverlap
end
