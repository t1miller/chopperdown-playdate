-- Debug settings for testing on the Simulator or a device, changed from the
-- debug panel (ui/debugpanel.lua). They last for the session, not saved.
-- The game reads them at a few hook points: Player:hit (god mode),
-- AnimatedGun:fire (infinite ammo), enemyTimeScale (freeze), Crank.update
-- (force docked), Game:startWave (sky override) and Game.frame (overlays).

local gfx <const> = playdate.graphics
local SMALL_FONT <const> = gfx.font.new("fonts/Roobert-9-Mono-Condensed")

Debug = {
    godMode = false,
    infiniteAmmo = false,
    freezeEnemies = false,
    crankDocked = false,      -- pretend the crank is docked
    showFPS = false,
    showHitboxes = false,
    showStats = false,
    perfLogging = true,       -- the performance logger (perf.lua) times every frame
    perfGraph = false,        -- ...and its graph
    perfDeep = false,         -- ...timing each kind of sprite's update and draw too (costs: tests only)
    perfPrint = false,        -- ...printing slow frames over USB as they happen (the device bot)
    sky = "auto",             -- or force clear / rain / snow / night
    speed = "1x",
    crateRate = "2x",         -- crates per downed helicopter (Debug.CRATE_RATES)
    game = nil,               ---@type Game? set by Game
    overlay = nil,
}

Debug.SPEEDS = {["0.5x"] = 15, ["1x"] = 30, ["1.7x"] = 50}   -- refresh rates (logic runs per frame)
Debug.CRATE_RATES = {"0.5x", "1x", "1.5x", "2x", "3x"}
local CRATE_RATE_VALUES <const> = {["0.5x"] = 0.5, ["1x"] = 1, ["1.5x"] = 1.5, ["2x"] = 2, ["3x"] = 3}

-- crates per downed helicopter: 1.5 means one, and half the time another
function Debug.crateRateValue()
    return CRATE_RATE_VALUES[Debug.crateRate] or 2
end

-- everything unlocked, for "Unlock everything"
Debug.ALL_STATS = {kills = 999, harpoonKills = 99, airborneKills = 99, bossKills = 9,
    soldiers = 99, bestWave = 99, bestScore = 1e7, runs = 1}

-- ------------------------------------------------------------- overlay

-- Draws collision boxes on every sprite and/or a stats line, on top of
-- everything. Redrawn every frame while on (fine for debugging).
class("DebugOverlay").extends(gfx.sprite)

function DebugOverlay:init()
    DebugOverlay.super.init(self)
    self:setIgnoresDrawOffset(true)
    self:setCenter(0, 0)
    self:setSize(DISPLAY_WIDTH, DISPLAY_HEIGHT)
    self:moveTo(0, 0)
    self:setZIndex(Z.DIALOG - 1)
    self:add()
end

function DebugOverlay:update()
    self:markDirty()
end

function DebugOverlay:draw()
    if Debug.showHitboxes then
        local ox, oy = gfx.getDrawOffset()
        gfx.setColor(gfx.kColorXOR)
        for _, s in ipairs(gfx.sprite.getAllSprites()) do
            local rect = s:getCollideRect()
            if rect and s ~= self and s:isVisible() then
                local bx, by = s:getBounds()
                -- sprites with collision boxes all live in world space
                local x, y = bx + rect.x + ox, by + rect.y + oy
                gfx.drawRect(x, y, rect.width, rect.height)
            end
        end
    end
    if Debug.showStats then
        local g = Debug.game
        local soldiers = g and #g.soldiers or 0
        local helis = g and #g.helicopters or 0
        local text = ("fps %d  spr %d  mem %dK  w%d  heli %d  troop %d"):format(
            playdate.getFPS(), #gfx.sprite.getAllSprites(), math.floor(collectgarbage("count")),
            g and g.director.wave or 0, helis, soldiers)
        gfx.setFont(SMALL_FONT)
        local w = SMALL_FONT:getTextWidth(text) + 6   -- keep the line under ~48 chars to fit
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(0, 0, w, 15)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawText(text, 3, 0)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    end
end

-- keeps the overlay sprite in the world while hitboxes or stats are on
function Debug.updateOverlay()
    local wanted = Debug.showHitboxes or Debug.showStats
    if wanted and not Debug.overlay then
        Debug.overlay = DebugOverlay()
    elseif not wanted and Debug.overlay then
        Debug.overlay:remove()
        Debug.overlay = nil
    end
end

-- --------------------------------------------------------------- actions

function Debug.setSpeed(name)
    Debug.speed = name
    playdate.display.setRefreshRate(Debug.SPEEDS[name])
end

function Debug.setSky(kind)
    Debug.sky = kind
    local g = Debug.game
    if g then g.sky:set(kind == "auto" and g.director:sky(Level.current.skies) or kind) end
end

-- jumps to a level now (the next level change follows the wave as usual)
function Debug.setLevel(name)
    local g = assert(Debug.game)
    g:loadLevel(name)
    g.sky:set(Debug.sky == "auto" and g.director:sky(Level.current.skies) or Debug.sky)
end

-- how many creatures are in the cave (0 .. Band.MEMBERS)
function Debug.setBand(n)
    assert(Debug.game).band:setMembers(n)
end

-- sends the next creature walking to the cave now
function Debug.summonCreature()
    local band = assert(Debug.game).band
    if band:isComplete() or band:current() then return false end
    band:appear()
    return true
end

function Debug.setWave(n)
    local g = assert(Debug.game)
    g.director.wave = n
    g.director.waveKills = 0
    if g.director:level() ~= g.levelName then g:loadLevel(g.director:level()) end
    g.sky:set(Debug.sky == "auto" and g.director:sky(Level.current.skies) or Debug.sky)
end

function Debug.giveAllWeapons()
    local g = assert(Debug.game)
    for name in pairs(GUN_TYPE) do g.inventory:addGun(name) end
end

function Debug.refillHealth()
    local p = assert(Debug.game).player
    p.health = p.maxHealth
end

-- spawn: "hover", "strafe", "bomber", "sniper" (gunships), "scout",
-- "boss" or "paratrooper"
function Debug.spawn(what)
    local g = assert(Debug.game)
    if what == "jeep" then
        g:spawnJeep()
    elseif what == "paratrooper" then
        local p = g.player.position
        g:dropTrooper({centerX = function() return p.x + 90 end, y = 0, height = 40}, true)
    elseif what == "boss" then
        g:spawnSpec({kind = "boss", pattern = "boss"})
    elseif what == "scout" then
        g:spawnSpec({kind = "scout", pattern = "hover"})
    elseif what == "hind" then
        g:spawnSpec({kind = "hind", pattern = "rockets"})
    elseif what == "drones" then
        g:spawnSpec({kind = "drone", pattern = "swarm"})
    else
        g:spawnSpec({kind = "gunship", pattern = what})
    end
end

function Debug.dropCrate(item)
    local g = assert(Debug.game)
    Crate(g.player.position.x + 60, item)
end

function Debug.killAll()
    local g = assert(Debug.game)
    for _, heli in ipairs(g.helicopters) do
        if heli.phase ~= "crash" and not heli.exploded then heli:takeDown("shot") end
    end
    for _, list in ipairs({g.soldiers, g.jeeps}) do
        for _, s in ipairs(list) do
            if s:isAlive() then s:hit({ammo = {damage = 999}}) end
        end
    end
end

function Debug.unlockAll()
    Save.set("stats", table.shallowcopy(Debug.ALL_STATS))
end

function Debug.resetSave()
    Save.reset()
    if Debug.game and Debug.game.band then Debug.game.band:setMembers(0) end
    Settings.reload()
end
