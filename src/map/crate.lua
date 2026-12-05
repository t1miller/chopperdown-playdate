import 'gun_ammo_types'
import 'perk_types'

local gfx <const> = playdate.graphics
local frameTimer <const> = playdate.frameTimer
local rand <const> = math.random

local START_Y <const> = -50
local FALL_FRAMES <const> = 200
local CRATE_SIZE <const> = 30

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

local function crateImage(name)
    return Assets.image("images/crates/" .. name)
end

-- Dropped where a helicopter went down. Floats down on a parachute, then
-- sits on the ground until the player walks into it.
class("Crate").extends(gfx.sprite)

-- centerX: where to drop it (kept inside the map)
function Crate:init(centerX)
    Crate.super.init(self)

    self.tag = "crate"
    self.kind = CRATE_TYPES[rand(#CRATE_TYPES)]
    self.itemName = self.kind.item

    local image = crateImage(self.kind.parachute)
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
    if not self.fallTimer then return end   -- landed

    local _, _, collisions, count = self:moveWithCollisions(self.x, self.fallTimer.value)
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
    self:setImage(crateImage(self.kind.crate))
    self:setCenter(0.5, 0.5)
    self:moveTo(boxX, boxY)
    self:setCollideRect(0, 0, self.width, self.height)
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
