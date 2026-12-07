import 'debug'
import 'settings'

local gfx <const> = playdate.graphics

local TITLE_FONT <const> = gfx.font.new("fonts/Roobert-11-Bold")
local FONT <const> = gfx.font.new("fonts/Roobert-9-Mono-Condensed")
local W <const>, H <const> = DISPLAY_WIDTH, DISPLAY_HEIGHT
local ROW_H <const> = 14
local LIST_TOP <const> = 26
local VISIBLE_ROWS <const> = 13
local VALUE_X <const> = 230

local SPAWNS <const> = {"hover", "strafe", "bomber", "sniper", "scout", "boss", "paratrooper", "jeep"}
local SKIES <const> = {"auto", "clear", "rain", "snow", "ash", "fog", "night"}
local SPEEDS <const> = {"0.5x", "1x", "1.7x"}
local CRANK <const> = {"real", "docked"}

local function crateItems()
    local items = {}
    for name in pairs(GUN_TYPE) do
        if name ~= "MACHINE_GUN" then items[#items + 1] = name end
    end
    for name in pairs(PERK_NAMES) do items[#items + 1] = name end
    items[#items + 1] = "SIREN"   -- the air-raid siren (a crank experiment)
    table.sort(items)
    return items
end

-- The debug panel: a list over the paused game. Up/down picks a row,
-- left/right changes it, A toggles or runs it, B closes. Opened from the
-- "debug" system menu item; Game.frame pauses the game while it's open.
--
-- Row kinds: toggle (a Debug flag), choice (left/right through a list;
-- applied right away with onChange, or run with A via action), action (A),
-- setting (a saved experiment from Settings.DEFS; left/right or A).
class("DebugPanel").extends()

function DebugPanel:init()
    DebugPanel.super.init(self)
    self.open = false
    self.selected = 1
    self.top = 1
    self.message = ""
    self.rows = {
        {label = "Restart game", action = function() Debug.game:newGame() end, close = true},
        {section = "PLAYER"},
        {label = "God mode", toggle = "godMode"},
        {label = "Infinite ammo", toggle = "infiniteAmmo"},
        {label = "Give all weapons", action = Debug.giveAllWeapons, done = "all weapons added"},
        {label = "Refill health", action = Debug.refillHealth, done = "health full"},
        {section = "SPAWNING AND WAVES"},
        {label = "Wave", number = true, get = function() return Debug.game.director.wave end,
            onChange = function(n) Debug.setWave(n) end},
        {label = "Spawn", choices = SPAWNS, index = 1, action = function(v) Debug.spawn(v) end, done = "spawned"},
        {label = "Crate rate", choices = Debug.CRATE_RATES, index = 4, onChange = function(v) Debug.crateRate = v end},
        {label = "Drop crate", choices = crateItems(), index = 1, action = function(v) Debug.dropCrate(v) end, done = "crate dropped"},
        {label = "Kill all enemies", action = Debug.killAll, done = "all enemies down"},
        {section = "DISPLAY"},
        {label = "Show FPS", toggle = "showFPS"},
        {label = "Show hitboxes", toggle = "showHitboxes"},
        {label = "Show stats", toggle = "showStats"},
        {label = "Level", choices = Director.LEVELS, index = 1, action = function(v) Debug.setLevel(v) end, done = "level loaded"},
        {label = "Sky", choices = SKIES, index = 1, onChange = function(v) Debug.setSky(v) end},
        {label = "Creatures in cave", number = true, min = 0, get = function() return Debug.game.band.members end,
            onChange = function(n) Debug.setBand(n) end},
        {label = "Summon next creature", action = Debug.summonCreature, done = "on its way", close = true},
        {section = "TIME, CRANK AND SAVE"},
        {label = "Game speed", choices = SPEEDS, index = 2, onChange = function(v) Debug.setSpeed(v) end},
        {label = "Freeze enemies", toggle = "freezeEnemies"},
        {label = "Crank", choices = CRANK, index = 1, onChange = function(v) Debug.crankDocked = v == "docked" end},
        {label = "Unlock everything", action = Debug.unlockAll, done = "everything unlocked"},
        {label = "Reset save data", action = Debug.resetSave, confirm = true, done = "save data reset"},
    }
    for _, def in ipairs(Settings.DEFS) do
        self.rows[#self.rows + 1] = def.section and {section = def.section} or {label = def.label, setting = def}
    end
    self.inputHandler = {
        upButtonDown = function() self:move(-1) end,
        downButtonDown = function() self:move(1) end,
        leftButtonDown = function() self:change(-1) end,
        rightButtonDown = function() self:change(1) end,
        AButtonDown = function() self:activate() end,
        BButtonDown = function() self:close() end,
    }
end

function DebugPanel:isOpen()
    return self.open
end

function DebugPanel:show()
    if self.open then return end
    self.open = true
    self.message = ""
    self.confirming = nil
    playdate.inputHandlers.push(self.inputHandler)
end

function DebugPanel:close()
    if not self.open then return end
    self.open = false
    playdate.inputHandlers.pop()
    -- repaint everything the panel covered
    local ox = gfx.getDrawOffset()
    gfx.sprite.addDirtyRect(-ox, 0, W, H)
end

function DebugPanel:row()
    return self.rows[self.selected]
end

-- finds a row by label (tests drive the panel this way)
function DebugPanel:select(label)
    for i, r in ipairs(self.rows) do
        if r.label == label then self.selected = i return r end
    end
    error("no debug row " .. label)
end

function DebugPanel:move(d)
    local i = self.selected
    repeat
        i = (i - 1 + d) % #self.rows + 1
    until not self.rows[i].section
    self.selected = i
    self.confirming = nil
    if i < self.top then self.top = i end
    if i >= self.top + VISIBLE_ROWS then self.top = i - VISIBLE_ROWS + 1 end
    if i <= 3 then self.top = 1 end   -- keep Restart game and the first header in view
end

function DebugPanel:change(d)
    local r = self:row()
    if r.toggle then
        Debug[r.toggle] = not Debug[r.toggle]
    elseif r.setting then
        local def = r.setting
        local i = 1
        for j, c in ipairs(def.choices) do
            if c == Settings.get(def.key) then i = j end
        end
        Settings.set(def.key, def.choices[(i - 1 + d) % #def.choices + 1])
    elseif r.number then
        r.onChange(math.max(r.min or 1, r.get() + d))
    elseif r.choices then
        r.index = (r.index - 1 + d) % #r.choices + 1
        if r.onChange then r.onChange(r.choices[r.index]) end
    end
end

function DebugPanel:activate()
    local r = self:row()
    if r.toggle or r.setting then
        self:change(1)
    elseif r.action then
        if r.confirm and self.confirming ~= r then
            self.confirming = r
            self.message = "press A again to " .. r.label:lower()
            return
        end
        self.confirming = nil
        r.action(r.choices and r.choices[r.index])
        self.message = r.done and (r.done .. (r.choices and (": " .. r.choices[r.index]) or "")) or ""
        if r.close then self:close() end
    end
end

local function valueText(r)
    if r.toggle then return Debug[r.toggle] and "[ON ]" or "[off]" end
    if r.number then return "< " .. r.get() .. " >" end
    if r.setting then return "< " .. Settings.format(r.setting, Settings.get(r.setting.key)) .. " >" end
    if r.choices then
        return "< " .. r.choices[r.index] .. " >" .. (r.action and "  (A)" or "")
    end
    return "(A)"
end

-- drawn straight to the screen every frame while open (the game is paused)
function DebugPanel:draw()
    local ox, oy = gfx.getDrawOffset()
    gfx.pushContext()
    gfx.setDrawOffset(0, 0)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, W, H)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawRect(2, 2, W - 4, H - 4)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)

    gfx.setFont(TITLE_FONT)
    gfx.drawText("DEBUG", 10, 6)
    gfx.setFont(FONT)
    gfx.drawTextAligned("A run  <> change  B close", W - 10, 8, kTextAlignment.right)
    gfx.drawLine(8, LIST_TOP - 3, W - 8, LIST_TOP - 3)

    for i = self.top, math.min(self.top + VISIBLE_ROWS - 1, #self.rows) do
        local r = self.rows[i]
        local y = LIST_TOP + (i - self.top) * ROW_H
        if r.section then
            gfx.drawText(r.section, 10, y)
        else
            local selected = i == self.selected
            if selected then
                gfx.fillRect(14, y, W - 28, ROW_H)
                gfx.setImageDrawMode(gfx.kDrawModeFillBlack)
            end
            gfx.drawText((selected and "> " or "  ") .. r.label, 18, y)
            gfx.drawText(valueText(r), VALUE_X, y)
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        end
    end

    gfx.drawLine(8, H - 20, W - 8, H - 20)
    gfx.drawText(self.message, 10, H - 17)
    gfx.popContext()
    gfx.setDrawOffset(ox, oy)
end
