import 'player/player'
import 'map/map'
import 'map/crate'
import 'helicopter/helicopter'
import 'inventory'
import 'gun/animatedgun'
import 'ui/hud'
import 'ui/gameover'
import 'progress'
import 'rng'
import 'score'
import 'director'
import 'sky'
import 'crank'
import 'enemies/paratrooper'
import 'enemies/boss'

local gfx <const> = playdate.graphics
local floor <const>, abs <const>, rand <const> = math.floor, math.abs, math.random
local isPressed <const>, justPressed <const> = playdate.buttonIsPressed, playdate.buttonJustPressed

local SPAWN_GAP_FRAMES <const> = 45        -- breather between a kill and the next arrival
local MAX_SOLDIERS <const> = 3
local TROOPS_FROM_WAVE <const> = 2
local WAVE_PAUSE_FRAMES <const> = 75       -- longer pause while the wave banner shows
local BRIDGE_X1 <const>, BRIDGE_X2 <const> = 290, 440   -- crates sometimes land on the bridge

-- Owns one round of play and wires the pieces together. Not a sprite:
-- main.lua calls update() once per frame before the sprites update.
class("Game").extends()

function Game:init()
    Game.super.init(self)

    self.mode = "normal"   -- or "daily"
    self.gameOverScreen = GameOverScreen(function(loadout)
        Save.set("loadout", loadout)
        self:newGame()
    end)

    self:setupSystemMenu()
    self:newGame()
end

function Game:setupSystemMenu()
    local menu = playdate.getSystemMenu()
    Sfx.setEnabled(Save.get("soundOn"))
    menu:addCheckmarkMenuItem("sound", Save.get("soundOn"), function(enabled)
        Save.set("soundOn", enabled)
        Sfx.setEnabled(enabled)
    end)
    menu:addMenuItem("restart", function()
        self:newGame()
    end)
    menu:addOptionsMenuItem("mode", {"normal", "daily"}, self.mode, function(mode)
        self.mode = mode
        self:newGame()
    end)
end

-- today's date as the daily challenge's seed, and "12/04" for display
function Game:today()
    local t = playdate.getTime()
    return Progress.dailySeed(t.year, t.month, t.day), ("%d/%02d"):format(t.month, t.day)
end

-- the modifier and starting weapon for the next run (daily: fixed)
function Game:currentLoadout()
    if self.mode == "daily" then
        return {modifier = "standard", weapon = "MACHINE_GUN"}
    end
    local saved = Save.get("loadout") or {}
    local stats = Save.get("stats") or {}
    local loadout = {modifier = saved.modifier or "standard", weapon = saved.weapon or "MACHINE_GUN"}
    if not Progress.isUnlocked(loadout.modifier, stats) then loadout.modifier = "standard" end
    if not Progress.isUnlocked(loadout.weapon, stats) then loadout.weapon = "MACHINE_GUN" end
    return loadout
end

-- Clears everything from the previous round and starts fresh. `seed`
-- (optional) fixes the helicopter and crate sequences.
function Game:newGame(seed)
    self.gameOverScreen:dismiss()

    -- timers belong to sprites that are about to be removed
    for _, t in ipairs(table.shallowcopy(playdate.timer.allTimers())) do t:remove() end
    for _, t in ipairs(table.shallowcopy(playdate.frameTimer.allTimers())) do t:remove() end
    gfx.sprite.removeAll()
    resetPerks()
    Effects.stopShake()

    local dailySeed
    dailySeed, self.dailyLabel = self:today()
    seedRngs(seed or (self.mode == "daily" and dailySeed) or playdate.getSecondsSinceEpoch())
    self.loadout = self:currentLoadout()
    self.modifier = Progress.modifier(self.loadout.modifier)
    RunModifier.damage = self.modifier.damage or 1
    self.cratesEnabled = self.modifier.crates ~= false
    Crate.daily = self.mode == "daily"
    self.run = Progress.newRun()

    self.director = Director.new(Rngs.helis)
    self.director.wave = self.modifier.startWave or 1
    self.score = Score.new(self.modifier.score)
    self.playing = true
    self.helisDestroyed = 0
    self.cameraX = nil
    self.helicopters = {}
    self.helicopter = nil        -- the newest one (handy for tests and debugging)
    self.soldiers = {}
    self.spawnDelay = 0

    self.map = Map()
    self.sky = Sky()
    self.hud = Hud()
    self.inventory = Inventory()
    if self.loadout.weapon ~= "MACHINE_GUN" then
        self.inventory:addGun(self.loadout.weapon)
        self.inventory.currentIdx = #self.inventory.guns
    end
    self.player = Player()
    if self.modifier.maxHealth then self.player:setMaxHealth(self.modifier.maxHealth) end
    self.player.onPickup = function(crate)
        self.inventory:addItem(crate.itemName, self.player)
        Sfx.pickup()
        crate:pickUp()
    end
    self.player.onHurt = function()
        self.score:playerHurt()
    end
    self.gun = nil
    self:equipCurrentGun()
    self:spawnHelicopter()
end

function Game:equipCurrentGun()
    if self.gun then
        self.gun:remove()
    end
    self.gun = AnimatedGun(self.inventory:getCurrentGun())
    self.gun:setOutOfAmmoCallback(function()
        -- swap on the next frame, not in the middle of the sprite update
        self.outOfAmmo = true
    end)
end

-- ------------------------------------------------------------ helicopters

function Game:spawnHelicopter()
    local spec = self.director:nextHelicopter()
    local p = self.player.position
    local heli
    if spec.kind == "boss" then
        heli = Boss{playerX = p.x, playerY = p.y}
    else
        heli = Helicopter{
            kind = spec.kind, pattern = spec.pattern,
            level = self.director.kills, playerX = p.x, playerY = p.y,
        }
        if spec.kind == "gunship" then
            heli.onDropTrooper = function(h) self:dropTrooper(h) end
        end
    end
    heli.onDowned = function(h, cause) self:onHelicopterDowned(h, cause) end
    table.insert(self.helicopters, heli)
    self.helicopter = heli
    return heli
end

function Game:aliveHelicopters()
    local n = 0
    for _, heli in ipairs(self.helicopters) do
        if heli.phase ~= "crash" and not heli.exploded then
            n += 1
        end
    end
    return n
end

-- ------------------------------------------------------------- soldiers

function Game:dropTrooper(heli)
    if self.director.wave < TROOPS_FROM_WAVE or #self.soldiers >= MAX_SOLDIERS then return end
    local soldier = Paratrooper(heli:centerX(), heli.y + heli.height * 0.9)
    soldier.onKilled = function(s)
        self.run.soldiers += 1
        local _, lines = self.score:kill("paratrooper", {})
        Popup(s.x, s.y - 30, lines)
    end
    table.insert(self.soldiers, soldier)
    return soldier
end

function Game:updateSoldiers(px, py)
    for i = #self.soldiers, 1, -1 do
        local s = self.soldiers[i]
        if s.removed then
            table.remove(self.soldiers, i)
        else
            s:setTarget(px, py)
        end
    end
end

-- The auto-aim target: the closest helicopter or soldier that can still
-- be hurt.
function Game:nearestTarget(x, y)
    local best, bestDist = self:nearestHelicopter(x, y)
    for _, s in ipairs(self.soldiers) do
        if s:isAlive() then
            local sx, sy = s:aimPoint()
            local d = (sx - x) ^ 2 + (sy - y) ^ 2
            if not bestDist or d < bestDist then best, bestDist = s, d end
        end
    end
    return best
end

-- the closest helicopter that isn't already going down
function Game:nearestHelicopter(x, y)
    local best, bestDist
    for _, heli in ipairs(self.helicopters) do
        if heli.phase ~= "crash" and not heli.exploded then
            local hx, hy = heli:aimPoint()
            local d = (hx - x) ^ 2 + (hy - y) ^ 2
            if not bestDist or d < bestDist then best, bestDist = heli, d end
        end
    end
    return best, bestDist
end

-- Scores a helicopter the moment it starts going down.
function Game:onHelicopterDowned(heli, cause)
    local bonuses = {}
    if heli.ageFrames < Score.FAST_FRAMES then bonuses[#bonuses + 1] = "FAST" end
    if not self.player.onGround then bonuses[#bonuses + 1] = "AIRBORNE" end
    if cause == "harpoon" then bonuses[#bonuses + 1] = "HARPOON" end
    if cause == "crash" then bonuses[#bonuses + 1] = "CRASH" end
    local _, lines = self.score:kill(heli.kind, bonuses)
    Popup(heli:centerX(), heli.y + heli.height / 2, lines)

    local run = self.run
    run.kills += 1
    if cause == "harpoon" then run.harpoonKills += 1 end
    if not self.player.onGround then run.airborneKills += 1 end
    if heli.kind == "boss" then run.bossKills += 1 end

    self.helisDestroyed += 1
    self.spawnDelay = SPAWN_GAP_FRAMES
    if self.director:onKill(heli.kind) then
        self:startWave()
    end
end

function Game:startWave()
    local d = self.director
    Banner("WAVE " .. d.wave, d:isBossWave() and "BOSS INCOMING" or nil)
    self.sky:set(d:sky())
    -- a health crate to celebrate, dropped near the player
    if self.cratesEnabled then
        Crate(self.player.position.x + rand(-80, 80), PERK_NAMES.ADD_HEALTH)
    end
    self.spawnDelay = WAVE_PAUSE_FRAMES
end

-- Where a downed helicopter's crate lands: usually right there, sometimes
-- far away or up on the bridge, so going for it is a choice.
function Game:dropCrate(heli)
    if not self.cratesEnabled then return end
    local x = heli:centerX()
    local roll = rand()
    if roll < 0.25 then
        for _ = 1, 5 do
            x = rand(TILE_SIZE * 2, WORLD_MAX_X - TILE_SIZE * 3)
            if abs(x - self.player.position.x) > 200 then break end
        end
    elseif roll < 0.45 then
        x = rand(BRIDGE_X1, BRIDGE_X2)
    end
    Crate(x)
end

function Game:updateHelicopters(px, py)
    for i = #self.helicopters, 1, -1 do
        local heli = self.helicopters[i]
        if heli.exploded then
            self:dropCrate(heli)
            table.remove(self.helicopters, i)
        else
            heli:setTarget(px, py)
        end
    end

    if self.spawnDelay > 0 then
        self.spawnDelay -= 1
    elseif self:aliveHelicopters() < self.director:maxHelicopters() then
        self:spawnHelicopter()
        self.spawnDelay = SPAWN_GAP_FRAMES   -- stagger a second one
    end
end

-- ------------------------------------------------------------------ frame

function Game:update()
    Crank.update()   -- once per frame; everything else reads Crank.*
    if not self.playing then return end

    self:updateGun()

    local player = self.player
    player:step()
    local px, py = player.position.x, player.position.y
    self:updateHelicopters(px, py)
    self:updateSoldiers(px, py)

    local target = self:nearestTarget(self.gun.x, self.gun.y)
    if target then
        self.aimX, self.aimY = target:aimPoint()
    end
    self.gun:track(px, py, self.aimX or px, self.aimY or 0)

    self.sky:update(self.helicopters, px, py)
    self:updateCamera(px)
    self.hud:show{
        health = player:getHealth(), maxHealth = player.maxHealth,
        gun = self.gun.gun, reload = self.gun:getReloadProgress(),
        wave = self.director.wave, score = self.score.total, combo = self.score.combo,
    }

    if player:isDead() then
        self:gameOver()
    end
end

function Game:updateGun()
    if self.outOfAmmo then
        self.outOfAmmo = false
        self.inventory:removeCurrentGun()
    end
    if justPressed(playdate.kButtonUp) then
        self.inventory:nextGun()
    end
    if self.inventory:getCurrentGun() ~= self.gun.gun then
        self:equipCurrentGun()
    end
    self.gun:setTriggerHeld(isPressed(playdate.kButtonB))
end

function Game:gameOver()
    self.playing = false
    for _, heli in ipairs(self.helicopters) do heli:destroy() end
    self.helicopters = {}
    for _, s in ipairs(self.soldiers) do s:destroy() end
    self.soldiers = {}
    self.gun:remove()
    self.player:remove()
    Sfx.gameOver()

    local total = self.score.total
    local run = self.run
    run.score, run.wave = total, self.director.wave

    -- all-time stats and unlocks (the daily counts toward them too)
    local before = Save.get("stats") or {}
    local after = Progress.merge(before, run)
    Save.set("stats", after)

    -- best score: the daily has its own, reset each day
    local best, newBest
    if self.mode == "daily" then
        local seed = self:today()
        local daily = Save.get("daily") or {}
        local prev = daily.seed == seed and daily.best or 0
        newBest = total > prev
        best = math.max(prev, total)
        Save.set("daily", {seed = seed, best = best})
    else
        local prev = Save.get("bestScore") or 0
        newBest = Save.submitScore(total)
        best = math.max(prev, total)
    end

    self.gameOverScreen:show{
        score = total, best = best, newBest = newBest,
        wave = self.director.wave, kills = self.helisDestroyed, combo = self.score.bestCombo,
        stats = after, newUnlocks = Progress.newlyUnlocked(before, after),
        daily = self.mode == "daily", dailyLabel = self.dailyLabel,
        modifier = self.loadout.modifier, weapon = self.loadout.weapon,
    }
end

-- scrolls horizontally to keep the player a little left of center
function Game:updateCamera(playerX)
    local x = floor(clamp(playerX - DISPLAY_WIDTH_HALF + 60, CAMERA_MIN_X, CAMERA_MAX_X))
    if x ~= self.cameraX then
        self.cameraX = x
        gfx.setDrawOffset(-x, 0)
        gfx.sprite.addDirtyRect(x, 0, DISPLAY_WIDTH, DISPLAY_HEIGHT)
    end
end
