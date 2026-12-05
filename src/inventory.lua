import 'gun_ammo_types'
import 'perk_types'

-- The player's guns. Each entry is a copy of its GUN_TYPE definition with
-- its own `ammo` count, so the shared definitions are never modified.
class("Inventory").extends()

function Inventory:init()
    Inventory.super.init(self)
    self:reset()
end

function Inventory:reset()
    self.guns = {}          -- ordered list of gun entries
    self.currentIdx = 1
    self:addGun(GUN_NAMES.MACHINE_GUN)
end

function Inventory:getCurrentGun()
    return self.guns[self.currentIdx]
end

function Inventory:nextGun()
    self.currentIdx = (self.currentIdx % #self.guns) + 1
end

function Inventory:prevGun()
    self.currentIdx = ((self.currentIdx - 2) % #self.guns) + 1
end

function Inventory:findGun(name)
    for i, entry in ipairs(self.guns) do
        if entry.name == name then
            return i, entry
        end
    end
end

-- Picking up a gun you already have adds its ammo instead.
function Inventory:addGun(name)
    local _, existing = self:findGun(name)
    if existing then
        existing.ammo += GUN_TYPE[name].ammo
    else
        local entry = table.shallowcopy(GUN_TYPE[name])
        entry.name = name
        table.insert(self.guns, entry)
    end
end

function Inventory:removeCurrentGun()
    -- never remove the last gun (the machine gun has infinite ammo anyway)
    if #self.guns <= 1 then return end
    table.remove(self.guns, self.currentIdx)
    if self.currentIdx > #self.guns then
        self.currentIdx = 1
    end
end

function Inventory:addPerk(name, player)
    if name == PERK_NAMES.ADD_HEALTH then
        player:heal(PERKS.ADD_HEALTH.value)
    else
        PERKS[name]:activate()
    end
end

function Inventory:addItem(itemName, player)
    if GUN_TYPE[itemName] then
        self:addGun(itemName)
    else
        self:addPerk(itemName, player)
    end
end
