local gfx <const> = playdate.graphics
local floor <const>, max <const> = math.floor, math.max

local FONT <const> = gfx.font.new("fonts/Roobert-9-Mono-Condensed")

-- A 16px strip along the bottom of the screen, over the ground, so nothing
-- covers the sky where the helicopter flies. White on black.
--
--   [heart][health bar]  [gun] ammo [reload]      perk 12  [chopper] x5
local HEIGHT <const> = 16
local WIDTH <const> = DISPLAY_WIDTH
local TEXT_Y <const> = 1

local HEART_X <const> = 4
local HEALTH_X <const>, HEALTH_W <const> = 15, 80
local GUN_X <const>, GUN_SLOT_W <const> = 104, 54
local AMMO_X <const> = 162
local RELOAD_X <const>, RELOAD_W <const> = 198, 40
local PERK_RIGHT <const> = 344                 -- perk text is right-aligned here
local CHOPPER_X <const> = 350
local KILLS_X <const> = 366
local PROGRESS_STEP <const> = 5                -- redraw the reload bar every 5%

class("Hud").extends(gfx.sprite)

Hud.FONT = FONT
Hud.TEXT_WIDTH = PERK_RIGHT - (RELOAD_X + RELOAD_W) - 6   -- room for the perk text
Hud.HEIGHT = HEIGHT

-- e.g. "slow-mo 12"
function Hud.perkText(label, seconds)
    return label .. " " .. seconds
end

function Hud:init()
    Hud.super.init(self)
    self.values = {}
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    self:setSize(WIDTH, HEIGHT)
    self:setZIndex(Z.HUD)
    self:moveTo(0, DISPLAY_HEIGHT - HEIGHT)
    self:add()
end

-- gun: inventory entry; reloadPercent: 0 when ready
function Hud:show(helisDestroyed, health, gun, reloadPercent)
    local perk = activePerk()
    local v = self.values
    local ammo = (gun.infinite or PERKS.INFINITE_AMMO:isActive()) and "inf" or gun.ammo
    local progress = floor(reloadPercent / PROGRESS_STEP) * PROGRESS_STEP
    local perkText = perk and Hud.perkText(perk.label, perk:secondsLeft()) or nil

    if v.helis == helisDestroyed and v.health == health and v.ammo == ammo
        and v.gunImage == gun.imgTable and v.progress == progress and v.perkText == perkText then
        return
    end

    if v.gunImage ~= gun.imgTable then
        self.gunImage = Assets.image(gun.imgTable)
    end
    v.helis, v.health, v.ammo, v.gunImage, v.progress, v.perkText =
        helisDestroyed, health, ammo, gun.imgTable, progress, perkText
    self:markDirty()
end

local function drawHeart(x, y)
    -- 9x8 pixel heart
    gfx.fillCircleAtPoint(x + 2, y + 2, 2)
    gfx.fillCircleAtPoint(x + 6, y + 2, 2)
    gfx.fillTriangle(x, y + 3, x + 8, y + 3, x + 4, y + 7)
end

local function drawChopper(x, y)
    -- 13x8 pixel helicopter
    gfx.drawLine(x, y, x + 10, y)              -- rotor
    gfx.drawLine(x + 5, y, x + 5, y + 2)       -- mast
    gfx.fillEllipseInRect(x, y + 2, 9, 5)      -- body
    gfx.fillRect(x + 8, y + 3, 5, 2)           -- tail
    gfx.drawLine(x + 12, y + 1, x + 12, y + 5) -- tail rotor
    gfx.drawLine(x + 2, y + 7, x + 7, y + 7)   -- skid
end

function Hud:draw()
    local v = self.values
    if v.helis == nil then return end   -- nothing shown yet
    gfx.pushContext()

    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, WIDTH, HEIGHT)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawLine(0, 0, WIDTH, 0)   -- edge against the ground

    -- health
    drawHeart(HEART_X, 4)
    gfx.drawRect(HEALTH_X, 4, HEALTH_W, 8)
    local fill = floor((HEALTH_W - 4) * max(v.health, 0) / 100)
    if fill > 0 then
        gfx.fillRect(HEALTH_X + 2, 6, fill, 4)
    end

    -- gun, ammo and reload
    gfx.setImageDrawMode(gfx.kDrawModeInverted)
    local gw, gh = self.gunImage:getSize()
    self.gunImage:draw(GUN_X + floor((GUN_SLOT_W - gw) / 2), floor((HEIGHT - gh) / 2) + 1)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.setFont(FONT)
    gfx.drawText(tostring(v.ammo), AMMO_X, TEXT_Y)
    gfx.drawRoundRect(RELOAD_X, 5, RELOAD_W, 7, 3)
    if v.progress > 0 then
        gfx.fillRoundRect(RELOAD_X + 2, 7, (RELOAD_W - 4) * v.progress / 100, 3, 1)
    end

    -- perk countdown and kills
    if v.perkText then
        gfx.drawTextAligned(v.perkText, PERK_RIGHT, TEXT_Y, kTextAlignment.right)
    end
    drawChopper(CHOPPER_X, 4)
    gfx.drawText("x" .. v.helis, KILLS_X, TEXT_Y)

    gfx.popContext()
end
