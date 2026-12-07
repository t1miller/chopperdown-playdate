-- Timed power-ups dropped by crates.

PERK_NAMES = {
    INVINCIBLE = "INVINCIBLE",
    ADD_HEALTH = "ADD_HEALTH",
    TIME_SLOW = "TIME_SLOW",
    X3_DAMAGE = "X3_DAMAGE",
    INFINITE_AMMO = "INFINITE_AMMO",
}

class("Perk").extends()

function Perk:init(label, durationSeconds, value)
    Perk.super.init(self)
    self.label = label
    self.durationMS = durationSeconds * 1000
    self.value = value
    self.startTimeMS = nil
end

function Perk:activate()
    self.startTimeMS = playdate.getCurrentTimeMilliseconds()
end

function Perk:deactivate()
    self.startTimeMS = nil
end

function Perk:isActive()
    return self.startTimeMS ~= nil
        and playdate.getCurrentTimeMilliseconds() - self.startTimeMS < self.durationMS
end

function Perk:secondsLeft()
    if not self:isActive() then return 0 end
    local elapsed = playdate.getCurrentTimeMilliseconds() - self.startTimeMS
    return math.ceil((self.durationMS - elapsed) / 1000)
end

PERKS = {
    INVINCIBLE = Perk("SHLD", 15, 0),
    ADD_HEALTH = Perk("HP", 0, 20),      -- instant: value = health restored
    TIME_SLOW = Perk("SLOW", 15, 5),      -- value = how many times slower enemies move
    X3_DAMAGE = Perk("3X", 15, 3),       -- value = damage multiplier
    INFINITE_AMMO = Perk("INF", 15, 0),
}

-- Run-wide settings from the chosen modifier (Game sets these per run).
RunModifier = {damage = 1}

-- Everything the player's shots get multiplied by: the 3x damage perk,
-- the glass-cannon modifier, and riding a hijacked vehicle.
function playerDamageScale()
    local scale = RunModifier.damage or 1
    if PERKS.X3_DAMAGE:isActive() then
        scale *= PERKS.X3_DAMAGE.value
    end
    if Player and Player.current and Player.current.vehicle then
        scale *= Settings.get("vehicleGun")
    end
    return scale
end

-- How fast enemies move this frame: 1 normally, slower during slow-mo.
-- Helicopter flight, its gun and its bullets all scale by this.
function enemyTimeScale()
    if Debug and Debug.freezeEnemies then
        return 0
    end
    if PERKS.TIME_SLOW:isActive() then
        return 1 / PERKS.TIME_SLOW.value
    end
    return 1
end

-- Advances an AnimatedSprite's animation at the enemy time scale, so
-- rotors and guns slow down in slow-mo too.
function updateEnemyAnimation(sprite)
    sprite.animClock = (sprite.animClock or 0) + enemyTimeScale()
    while sprite.animClock >= 1 do
        sprite.animClock -= 1
        sprite:updateAnimation()
    end
end

-- the timed perk that runs out last, for the HUD (nil when none active)
function activePerk()
    local best
    for _, perk in pairs(PERKS) do
        if perk:isActive() and (not best or perk:secondsLeft() > best:secondsLeft()) then
            best = perk
        end
    end
    return best
end

function resetPerks()
    for _, perk in pairs(PERKS) do
        perk:deactivate()
    end
end
