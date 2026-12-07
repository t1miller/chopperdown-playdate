import 'progress'
import 'score'

local gfx <const> = playdate.graphics

local TITLE_FONT <const> = gfx.font.new("fonts/Roobert-24-Medium")
local BOLD_FONT <const> = gfx.font.new("fonts/Roobert-11-Bold")
local BODY_FONT <const> = gfx.font.new("fonts/Roobert-11-Medium")
local SMALL_FONT <const> = gfx.font.new("fonts/Roobert-9-Mono-Condensed")

local W <const>, H <const> = DISPLAY_WIDTH, DISPLAY_HEIGHT
local LABEL_X <const>, VALUE_X <const> = 22, 140

-- The screen between runs: how the run went, then the loadout for the next
-- one (a modifier and a starting weapon; up/down picks the row, left/right
-- changes it) and progress toward the next unlock. A plays again.
--
-- In the daily challenge the loadout is fixed, so those rows are replaced
-- by the date.
class("GameOverScreen").extends(gfx.sprite)

function GameOverScreen:init(onPlay)
    GameOverScreen.super.init(self)
    self.onPlay = onPlay
    self.showing = false
    self.row = 1   -- 1 = modifier, 2 = weapon
    self.inputHandler = {
        AButtonDown = function() self:play() end,
        upButtonDown = function() self:moveRow(-1) end,
        downButtonDown = function() self:moveRow(1) end,
        leftButtonDown = function() self:cycle(-1) end,
        rightButtonDown = function() self:cycle(1) end,
    }
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    -- drawn into an image when something on it changes (refresh), not on
    -- every redraw: the game behind it keeps animating, and redrawing all
    -- this text each time cost the Playdate 6-35 ms a frame. Opaque, so
    -- the game behind it isn't drawn at all.
    self.image = gfx.image.new(W, H, gfx.kColorBlack)
    self:setImage(self.image)
    self:setOpaque(true)
    self:moveTo(0, 0)
    self:setZIndex(Z.DIALOG)
end

-- r: {score, best, newBest, wave, kills, combo, stats, newUnlocks, daily,
--     dailyLabel, modifier, weapon}
function GameOverScreen:show(r)
    self.r = r
    self.stats = r.stats or {}
    self.modIndex = self:indexOf(Progress.MODIFIERS, r.modifier, function(m) return m.id end)
    self.weaponIndex = self:indexOf(Progress.WEAPONS, r.weapon, function(w) return w end)
    self.row = 1
    -- plain-text version for tests and logs
    self.summary = ("Score %s . Best %s%s . Wave %d . %d helicopters"):format(
        Score.format(r.score), Score.format(r.best), r.newBest and " . New best!" or "", r.wave, r.kills)
    if not self.showing then
        self.showing = true
        self:add()
        playdate.inputHandlers.push(self.inputHandler)
    end
    self:refresh()
end

function GameOverScreen:indexOf(list, value, key)
    for i, v in ipairs(list) do
        if key(v) == value then return i end
    end
    return 1
end

function GameOverScreen:isShowing()
    return self.showing
end

function GameOverScreen:dismiss()
    if not self.showing then return end
    self.showing = false
    self:remove()
    playdate.inputHandlers.pop()
end

function GameOverScreen:modifier()
    return Progress.MODIFIERS[self.modIndex]
end

function GameOverScreen:weapon()
    return Progress.WEAPONS[self.weaponIndex]
end

function GameOverScreen:selectionUnlocked()
    return Progress.isUnlocked(self:modifier().id, self.stats) and Progress.isUnlocked(self:weapon(), self.stats)
end

function GameOverScreen:moveRow(d)
    if self.r.daily then return end
    self.row = (self.row - 1 + d) % 2 + 1
    self:refresh()
end

function GameOverScreen:cycle(d)
    if self.r.daily then return end
    if self.row == 1 then
        self.modIndex = (self.modIndex - 1 + d) % #Progress.MODIFIERS + 1
    else
        self.weaponIndex = (self.weaponIndex - 1 + d) % #Progress.WEAPONS + 1
    end
    self:refresh()
end

function GameOverScreen:play()
    if not self.r.daily and not self:selectionUnlocked() then
        Sfx.playerHurt()   -- a "nope" buzz: pick something unlocked
        return
    end
    self.onPlay({modifier = self:modifier().id, weapon = self:weapon()})
end

-- the weapon's display name ("Machine gun"), from its unlock or its label
local function weaponLabel(id)
    for _, u in ipairs(Progress.UNLOCKS) do
        if u.id == id then return u.label end
    end
    local label = GUN_TYPE[id] and GUN_TYPE[id].label or id
    return label:sub(1, 1):upper() .. label:sub(2)
end

-- "(locked: 3 harpoon kills 2/3)" or nil when available
local function lockText(id, stats)
    for _, u in ipairs(Progress.UNLOCKS) do
        if u.id == id and not Progress.isUnlocked(id, stats) then
            return "locked: " .. u.goal .. "  " .. Progress.progressText(u, stats)
        end
    end
end

function GameOverScreen:refresh()
    self:render()
    self:markDirty()
end

function GameOverScreen:render()
    local r = self.r
    if not r then return end
    self.image:clear(gfx.kColorBlack)
    gfx.pushContext(self.image)

    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, W, H)
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(2)
    gfx.drawRect(4, 4, W - 8, H - 8)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)

    -- the run
    gfx.setFont(TITLE_FONT)
    gfx.drawTextAligned(r.daily and "DAILY OVER" or "GAME OVER", W / 2, 10, kTextAlignment.center)
    gfx.setFont(BOLD_FONT)
    local scoreLine = "Score " .. Score.format(r.score) .. "      "
        .. (r.newBest and "NEW BEST!" or ("Best " .. Score.format(r.best)))
    gfx.drawTextAligned(scoreLine, W / 2, 44, kTextAlignment.center)
    gfx.setFont(BODY_FONT)
    local runLine = "Wave " .. r.wave .. " / " .. r.kills .. " helicopters / x" .. r.combo .. " combo"
    gfx.drawTextAligned(runLine, W / 2, 62, kTextAlignment.center)
    gfx.setLineWidth(1)
    gfx.drawLine(16, 84, W - 16, 84)

    -- the loadout for the next run
    if r.daily then
        gfx.setFont(BOLD_FONT)
        gfx.drawTextAligned("Daily challenge  " .. r.dailyLabel, W / 2, 98, kTextAlignment.center)
        gfx.setFont(SMALL_FONT)
        gfx.drawTextAligned("same helicopters and crates for everyone today", W / 2, 120, kTextAlignment.center)
        gfx.drawTextAligned("switch modes in the system menu", W / 2, 136, kTextAlignment.center)
    else
        self:drawRow(1, "Modifier", self:modifier().label, lockText(self:modifier().id, self.stats) or self:modifier().desc, 92)
        local w = self:weapon()
        self:drawRow(2, "Weapon", weaponLabel(w), lockText(w, self.stats) or "ready", 128)
    end
    gfx.drawLine(16, 166, W - 16, 166)

    -- unlocks
    gfx.setFont(SMALL_FONT)
    local news = r.newUnlocks or {}
    if #news > 0 then
        local names = {}
        for i, u in ipairs(news) do names[i] = u.label end
        gfx.drawTextAligned("NEW: " .. table.concat(names, ", ") .. " unlocked!", W / 2, 174, kTextAlignment.center)
    else
        local u = Progress.nextUnlock(self.stats)
        local text = u and ("Next unlock: " .. u.goal .. " -> " .. u.label .. "  " .. Progress.progressText(u, self.stats))
            or "Everything unlocked!"
        gfx.drawTextAligned(text, W / 2, 174, kTextAlignment.center)
    end

    gfx.setFont(BOLD_FONT)
    if r.daily or self:selectionUnlocked() then
        gfx.drawTextAligned("Ⓐ Play again", W / 2, 202, kTextAlignment.center)
    else
        gfx.drawTextAligned("Locked - pick another", W / 2, 202, kTextAlignment.center)
    end
    gfx.popContext()
end

function GameOverScreen:drawRow(row, label, value, note, y)
    local selected = self.row == row
    gfx.setFont(BOLD_FONT)
    gfx.drawText((selected and "> " or "  ") .. label, LABEL_X, y)
    gfx.drawText((selected and "< " or "  ") .. value .. (selected and " >" or ""), VALUE_X, y)
    gfx.setFont(SMALL_FONT)
    gfx.drawText(note, VALUE_X + 14, y + 18)
end
