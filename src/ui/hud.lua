import 'score'

local gfx <const> = playdate.graphics
local floor <const>, max <const> = math.floor, math.max

local FONT <const> = gfx.font.new("fonts/Roobert-9-Mono-Condensed")

-- A 16px strip along the bottom of the screen, over the ground, so nothing
-- covers the sky where the helicopter flies. White on black.
--
--   [heart][health]  W3 / SLOW 9  [gun] ammo [reload]     x3  12,450
local HEIGHT <const> = 16
local WIDTH <const> = DISPLAY_WIDTH
local TEXT_Y <const> = 1

local HEART_X <const> = 4
local HEALTH_X <const>, HEALTH_W <const> = 15, 60
local STATUS_X <const>, STATUS_W <const> = 81, 66   -- wave number, or the active perk
local GUN_X <const>, GUN_SLOT_W <const> = 150, 54
local AMMO_X <const> = 208
local RELOAD_X <const>, RELOAD_W <const> = 244, 34
local COMBO_RIGHT <const> = 330
local SCORE_RIGHT <const> = WIDTH - 3
local PROGRESS_STEP <const> = 20               -- redraw the reload bar every 20% (each redraw is all the text)

class("Hud").extends(gfx.sprite)

Hud.FONT = FONT
Hud.TEXT_WIDTH = STATUS_W      -- the tests check every perk label fits
Hud.HEIGHT = HEIGHT

-- e.g. "SLOW 12"
function Hud.perkText(label, seconds)
    return label .. " " .. seconds
end

function Hud:init()
    Hud.super.init(self)
    self.values = {}
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    -- drawn into this when something changes, not each time the screen
    -- behind it redraws (every frame while the camera scrolls or shakes)
    self.image = gfx.image.new(WIDTH, HEIGHT, gfx.kColorClear)
    self:setImage(self.image)
    self:setOpaque(true)   -- (a solid bar: nothing under it needs drawing)
    self:setZIndex(Z.HUD)
    self:moveTo(0, DISPLAY_HEIGHT - HEIGHT)
    self:add()
end

-- s: {health, gun (inventory entry), reload (0 when ready), wave, score, combo}
local KEYS <const> = {"health", "maxHealth", "wave", "score", "combo", "ammo", "gunImage", "progress", "perkText"}
local scratch = {}   -- (this frame's values: reused, not a new table every frame)

function Hud:show(s)
    local perk = activePerk()
    local gun = s.gun
    local new = scratch
    new.health = s.health
    new.maxHealth = s.maxHealth or 100
    new.wave = s.wave
    new.score = s.score
    new.combo = s.combo
    new.ammo = (gun.infinite or PERKS.INFINITE_AMMO:isActive()) and "inf" or gun.ammo
    new.gunImage = (gunLook(gun))
    new.progress = floor(s.reload / PROGRESS_STEP) * PROGRESS_STEP
    new.perkText = perk and Hud.perkText(perk.label, perk:secondsLeft()) or nil
    local v = self.values
    local changed = false
    for _, k in ipairs(KEYS) do
        if v[k] ~= new[k] then changed = true break end
    end
    if not changed then return end
    if v.gunImage ~= new.gunImage then
        self.gunImage = Assets.image(new.gunImage)
    end
    -- (copied into the shown values' own table: no new one each change)
    for _, k in ipairs(KEYS) do v[k] = scratch[k] end
    self.image:clear(gfx.kColorClear)
    gfx.pushContext(self.image)
        self:render()
    gfx.popContext()
    self:markDirty()
end

local function drawHeart(x, y)
    -- 9x8 pixel heart
    gfx.fillCircleAtPoint(x + 2, y + 2, 2)
    gfx.fillCircleAtPoint(x + 6, y + 2, 2)
    gfx.fillTriangle(x, y + 3, x + 8, y + 3, x + 4, y + 7)
end

function Hud:render()
    local v = self.values
    if v.health == nil then return end   -- nothing shown yet
    gfx.pushContext()

    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, WIDTH, HEIGHT)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawLine(0, 0, WIDTH, 0)   -- edge against the ground

    -- health
    drawHeart(HEART_X, 4)
    gfx.drawRect(HEALTH_X, 4, HEALTH_W, 8)
    local fill = floor((HEALTH_W - 4) * max(v.health, 0) / v.maxHealth)
    if fill > 0 then
        gfx.fillRect(HEALTH_X + 2, 6, fill, 4)
    end

    -- wave, or the active perk's countdown
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.setFont(FONT)
    gfx.drawText(v.perkText or ("W" .. v.wave), STATUS_X, TEXT_Y)

    -- gun, ammo and reload
    gfx.setImageDrawMode(gfx.kDrawModeInverted)
    local gw, gh = self.gunImage:getSize()
    self.gunImage:draw(GUN_X + floor((GUN_SLOT_W - gw) / 2), floor((HEIGHT - gh) / 2) + 1)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.drawText(tostring(v.ammo), AMMO_X, TEXT_Y)
    gfx.drawRoundRect(RELOAD_X, 5, RELOAD_W, 7, 3)
    if v.progress > 0 then
        gfx.fillRoundRect(RELOAD_X + 2, 7, (RELOAD_W - 4) * v.progress / 100, 3, 1)
    end

    -- combo and score
    if v.combo > 1 then
        drawTextAt("x" .. v.combo, COMBO_RIGHT, TEXT_Y, kTextAlignment.right, FONT)
    end
    drawTextAt(Score.format(v.score), SCORE_RIGHT, TEXT_Y, kTextAlignment.right, FONT)

    gfx.popContext()
end
