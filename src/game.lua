import 'gc'
import 'perf'
import 'player/player'
import 'map/map'
import 'levels/levels'
import 'levels/jungle'
import 'levels/snow'
import 'levels/reef'
import 'levels/embers'
import 'levels/swamp'
import 'levels/sky'
import 'levels/moon'
import 'map/crate'
import 'map/band'
import 'map/dragonband'
import 'map/swampband'
import 'map/skyband'
import 'map/moonband'
import 'helicopter/helicopter'
import 'inventory'
import 'gun/animatedgun'
import 'weapons/balance'
import 'weapons/damage'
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
import 'enemies/battleship'
import 'enemies/jeep'
import 'settings'
import 'vehicles/ridejeep'
import 'vehicles/hotwire'
import 'map/siren'
import 'debug'
import 'ui/debugpanel'

local gfx <const> = playdate.graphics
local floor <const>, abs <const>, rand <const> = math.floor, math.abs, math.random
local isPressed <const>, justPressed <const> = playdate.buttonIsPressed, playdate.buttonJustPressed

local SPAWN_GAP_FRAMES <const> = 45        -- breather between a kill and the next arrival
local MAX_SOLDIERS <const> = 3
local TROOPS_FROM_WAVE <const> = 2
local JEEPS_FROM_WAVE <const> = 3
local JEEP_GAP_MIN <const>, JEEP_GAP_MAX <const> = 20 * 30, 40 * 30   -- frames between jeeps
local WAVE_PAUSE_FRAMES <const> = 75       -- longer pause while the wave banner shows

-- Owns one round of play and wires the pieces together. Not a sprite:
-- Game.frame (below) runs it once per frame before the sprites update.
class("Game").extends()

function Game:init()
    Game.super.init(self)
    Debug.game = self
    self.debugPanel = DebugPanel()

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
    -- (the system menu holds 3 items, so music and effects share one)
    local function applyAudio(audio)
        Sfx.setEnabled(audio == "all")
        Music.setEnabled(audio ~= "off")
    end
    applyAudio(Save.get("audio"))
    menu:addOptionsMenuItem("sound", {"off", "music", "all"}, Save.get("audio"), function(audio)
        Save.set("audio", audio)
        applyAudio(audio)
    end)
    if DEBUG_PANEL then
        menu:addMenuItem("debug", function() self.debugPanel:show() end)
    else
        menu:addMenuItem("restart", function() self:newGame() end)
    end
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
    Effects.resetBubbles()
    Damage.reset()
    Debug.overlay = nil   -- removed with everything else; re-added if still on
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
    self.cameraX, self.offsetX, self.offsetY = nil, nil, nil
    self.groundY = nil
    self.helicopters = {}
    self.helicopter = nil        -- the newest one (handy for tests and debugging)
    self.soldiers = {}
    self.jeeps = {}
    self.jeepDelay = rand(JEEP_GAP_MIN, JEEP_GAP_MAX)
    self.spawnDelay = 0

    self.levelName = self.director:level()
    self.map = Map(Levels[self.levelName])
    self.band = Band(self.director.wave)   -- (its sprites went with removeAll; progress is saved)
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
        if crate.itemName == "SIREN" then
            -- planted right here; crank it to call in an airstrike
            local p = self.player.position
            SirenPost(p.x + (self.player.facingLeft and -14 or 14), p.y, function() Airstrike(self) end)
        else
            -- a gun you've got already: its ammo, and says so
            local name = crate.itemName
            if GUN_TYPE[name] and self.inventory:findGun(name) then
                Popup(self.player.position.x, self.player.position.y - 50,
                    {("+%d %s AMMO"):format(GUN_TYPE[name].ammo, GUN_TYPE[name].label:upper())})
            end
            self.inventory:addItem(name, self.player)
        end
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
    return self:spawnSpec(self.director:nextHelicopter())
end

-- spawns a helicopter from {kind, pattern} (kind "boss" for the boss)
function Game:spawnSpec(spec)
    local p = self.player.position
    local heli
    if spec.kind == "boss" then
        -- on the water, a battleship
        local design = Level.current and Level.current.boats and BossDesigns.battleship or nil
        heli = Boss{playerX = p.x, playerY = p.y, design = design}
    else
        local boat = Level.current and Level.current.boats or false
        local lander = Level.current and Level.current.landers or false
        heli = Helicopter{
            kind = spec.kind, pattern = spec.pattern,
            level = self.director.kills, playerX = p.x, playerY = p.y,
            boat = boat,       -- on the water, patrol boats come instead
            lander = lander,   -- on the moon, landers
            swarmIndex = spec.swarmIndex,
        }
        if spec.kind == "gunship" and not boat and not lander then   -- (no parachutes without air)
            heli.onDropTrooper = function(h) self:dropTrooper(h) end
        end
        -- a drone swarm: two more come with this one
        if spec.kind == "drone" and not spec.swarmIndex then
            heli.swarmIndex = 0
            for i = 1, 2 do self:spawnSpec({kind = "drone", pattern = spec.pattern, swarmIndex = i}) end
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

-- force: skip the wave and count limits (debug panel)
function Game:dropTrooper(heli, force)
    if not force and (self.director.wave < TROOPS_FROM_WAVE or #self.soldiers >= MAX_SOLDIERS) then return end
    local soldier = Paratrooper(heli:centerX(), heli.y + heli.height * 0.9)
    soldier.onKilled = function(s)
        self.run.soldiers += 1
        local _, lines = self.score:kill("paratrooper", {})
        Popup(s.x, s.y - 30, lines)
    end
    table.insert(self.soldiers, soldier)
    return soldier
end

-- ------------------------------------------------------------------ jeeps

-- Drops the general's jeep (or the level's ride: Level.general) onto the
-- ground a little way from the player.
-- The pit under the bridge splits the ground in two, so it lands on the
-- player's side of it (it can't cross, and neither can bullets).
function Game:spawnJeep(side)
    local p = self.player.position
    side = side or (rand(2) == 1 and 1 or -1)
    local lo, hi = self:groundStretch(p.x)
    for _, pit in ipairs(Level.current.pits or {}) do
        if p.x > pit[1] and p.x < pit[2] then   -- standing over a pit (on the bridge): pick a side
            if side > 0 then lo, hi = self:groundStretch(pit[2] + 1) else lo, hi = self:groundStretch(pit[1] - 1) end
        end
    end
    local x = clamp(p.x + side * 200, lo, hi)
    local jeep = Jeep(x, 120, p.x, Level.current.general)
    jeep.onKilled = function(j)
        local _, lines = self.score:kill("jeep", {})
        Popup(j.x, j.y - 40, lines)
        -- what's left of it can be driven (Settings "jeepRide")
        if RideJeep.enabled() then RideJeep(j.x, j.y, j.facingLeft, j.modelName) end
    end
    jeep.onGunnerKilled = function(g)
        local _, lines = self.score:kill("gunner", {})
        lines[1] = lines[1] .. " GUNNER"
        Popup(g.x, g.y - 30, lines)
    end
    table.insert(self.jeeps, jeep)
    return jeep
end

function Game:updateJeeps(px, py)
    for i = #self.jeeps, 1, -1 do
        if self.jeeps[i].removed then table.remove(self.jeeps, i) else self.jeeps[i]:setTarget(px, py) end
    end
    if self.director.wave >= JEEPS_FROM_WAVE and #self.jeeps == 0 and Level.current.jeeps ~= false then
        self.jeepDelay -= 1
        if self.jeepDelay <= 0 then
            self.jeepDelay = rand(JEEP_GAP_MIN, JEEP_GAP_MAX)
            self:spawnJeep()
        end
    end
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

-- ---------------------------------------------------------------- aim

local AIM_STICK <const> = 0.6       -- another target must be this much closer (squared) to switch
local AIM_OFFSCREEN <const> = 4     -- off-screen targets count as this much farther (squared)
local AIM_BEHIND <const> = 1.6      -- ...and ones behind you this much
local AIM_LEAD_MAX <const> = 40     -- frames of lead at most

-- every enemy that can still be hurt, with its aim point (one list,
-- refilled each frame: a new table every frame is garbage)
local candidates = {}
function Game:aimCandidates()
    local list = candidates
    for i = #list, 1, -1 do list[i] = nil end
    for _, heli in ipairs(self.helicopters) do
        if heli.phase ~= "crash" and not heli.exploded then list[#list + 1] = heli end
    end
    for _, s in ipairs(self.soldiers) do
        if s:isAlive() then list[#list + 1] = s end
    end
    for _, j in ipairs(self.jeeps) do
        if j:isAlive() then list[#list + 1] = j end
        if j.gunner and j.gunner:isAlive() then list[#list + 1] = j.gunner end
    end
    return list
end

-- The auto-aim (Settings "autoAim"). Smart: the target is the best scored
-- enemy, distance mostly, but on screen and in front of you count for more,
-- and it sticks with the one it has unless another's clearly better; then
-- it aims where that target will be when the shot gets there (its speed
-- over the last frame times the shot's flight time). Nearest: straight at
-- the closest.
function Game:updateAim(px, py)
    local gx, gy = self.gun.x, self.gun.y
    if Settings.get("autoAim") ~= "smart" then
        local target = self:nearestTarget(gx, gy)
        if target then self.aimX, self.aimY = target:aimPoint() end
        return
    end
    local camX = -gfx.getDrawOffset()
    local facing = self.player.facingLeft and -1 or 1
    local best, bestScore
    for _, t in ipairs(self:aimCandidates()) do
        local tx, ty = t:aimPoint()
        local dx, dy = tx - gx, ty - gy
        local score = dx * dx + dy * dy
        if tx < camX - 10 or tx > camX + DISPLAY_WIDTH + 10 then score *= AIM_OFFSCREEN end
        if dx * facing < -20 then score *= AIM_BEHIND end
        if t == self.aimTarget then score *= AIM_STICK end
        if not bestScore or score < bestScore then best, bestScore = t, score end
    end
    self.aimTarget = best
    if not best then return end

    -- lead it: where it'll be when the shot arrives
    local tx, ty = best:aimPoint()
    local vx, vy = 0, 0
    if self.aimLastTarget == best then vx, vy = tx - self.aimLastX, ty - self.aimLastY end
    self.aimLastTarget, self.aimLastX, self.aimLastY = best, tx, ty
    local ammo = AMMO_TYPE[self.gun.gun.ammoType]
    local speed = ammo and (ammo.maxSpeed or ammo.speed) or 0
    if speed > 0 and (vx ~= 0 or vy ~= 0) then
        local dist = math.sqrt((tx - gx) ^ 2 + (ty - gy) ^ 2)
        local frames = math.min(dist / speed, AIM_LEAD_MAX)
        tx, ty = tx + vx * frames, ty + vy * frames
    end
    self.aimX, self.aimY = tx, ty
end

-- The auto-aim target: the closest helicopter or soldier that can still
-- be hurt.
function Game:nearestTarget(x, y)
    local best, bestDist = self:nearestHelicopter(x, y)
    local function consider(s)
        if s:isAlive() then
            local sx, sy = s:aimPoint()
            local d = (sx - x) ^ 2 + (sy - y) ^ 2
            if not bestDist or d < bestDist then best, bestDist = s, d end
        end
    end
    for _, s in ipairs(self.soldiers) do consider(s) end
    for _, j in ipairs(self.jeeps) do
        consider(j)
        consider(j.gunner)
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
    if cause == "tractor" then bonuses[#bonuses + 1] = "BEAMED DOWN" end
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
    local level = d:level()
    local subtitle = d:isBossWave() and "BOSS INCOMING" or nil
    if level ~= self.levelName then
        self:loadLevel(level)
        subtitle = Levels[level].title .. (subtitle and (" - " .. subtitle) or "")
    end
    Banner("WAVE " .. d.wave, subtitle)
    self.sky:set(Debug.sky == "auto" and d:sky(Level.current.skies) or Debug.sky)
    -- a health crate to celebrate, dropped near the player
    if self.cratesEnabled then
        Crate(self.player.position.x + rand(-80, 80), PERK_NAMES.ADD_HEALTH)
    end
    -- halfway through a map (its second wave): its own weapon, in a gold crate
    if level == self.levelName and self:mapWeaponDue() then
        self:dropMapWeapon()
    end
    self.spawnDelay = WAVE_PAUSE_FRAMES
end

-- Settings "mapWeapons": the wave halfway through this visit to the map
-- (each map lasts Director.WAVES_PER_LEVEL waves; this is the second)
function Game:mapWeaponDue()
    if not Settings.on("mapWeapons") or not MAP_WEAPON[self.levelName] then return false end
    return (self.director.wave - 1) % Director.WAVES_PER_LEVEL == 1
end

-- the map's own weapon in a gold crate, dropped a little way off so you
-- have to go for it
function Game:dropMapWeapon()
    local name = MAP_WEAPON[self.levelName]
    if not name then return end
    local side = rand(2) == 1 and -1 or 1
    local crate = Crate(self.player.position.x + side * rand(60, 140), name)
    Popup(self.player.position.x, self.player.position.y - 60, {"GOLD CRATE!", GUN_TYPE[name].label:upper()})
    return crate
end

-- Swaps in another level mid-game: the terrain changes, so everything
-- standing on it goes (crates, wrecks, ground troops); helicopters stay.
function Game:loadLevel(name)
    if self.player.vehicle then self.player.vehicle:eject() end
    self.map:destroy()
    for _, s in ipairs(self.soldiers) do s:destroy() end
    self.soldiers = {}
    for _, j in ipairs(self.jeeps) do j:destroy() end
    self.jeeps = {}
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        local prop = s --[[@as any]]   -- wrecks, siren posts, rideable jeeps...
        if s.tag == "crate" or prop.isWreck or prop.clearsOnLevelChange then
            if prop.destroy then prop:destroy() else s:remove() end
        end
    end
    -- helicopters stay, but boats don't fly (and helicopters give way to
    -- boats on the water): they go, and the next ones fit the level
    local level = Levels[name]
    local craft = level.boats and "boat" or (level.landers and "lander" or "helicopter")
    for i = #self.helicopters, 1, -1 do
        local heli = self.helicopters[i]
        if heli.kind ~= "boss" and heli.craft ~= craft then
            heli:destroy()
            table.remove(self.helicopters, i)
        end
    end
    self.levelName = name
    self.map = Map(Levels[name])
    local p = self.player
    p.position.x, p.position.y = PLAYER_START_X, PLAYER_START_Y
    p.vx, p.vy = 0, 0
    p:moveTo(p.position.x, p.position.y)
end

-- Where a downed helicopter's crate lands: usually right there, sometimes
-- far away or up on a high platform, so going for it is a choice.
function Game:dropCrate(heli)
    if not self.cratesEnabled then return end
    -- how many: the crate rate (debug panel; 2 by default), the fraction
    -- as a chance of one more. Extras land a little apart.
    local rate = Debug.crateRateValue()
    local count = floor(rate)
    if Rngs.crates:chance(rate - count) then count += 1 end
    for i = 1, count do
        self:dropOneCrate(heli:centerX() + (i - 1) * (i % 2 == 0 and -50 or 50))
    end
end

function Game:dropOneCrate(x)
    local roll = rand()
    local bridge = Level.current.bridge
    local px = self.player.position.x
    if roll < 0.25 then
        -- somewhere else within a dash (the jungle's too long for anywhere)
        local side = rand(2) == 1 and 1 or -1
        x = px + side * rand(200, 420)
        if x < TILE_SIZE * 2 or x > WORLD_MAX_X - TILE_SIZE * 3 then x = px - side * rand(200, 420) end
        x = clamp(x, TILE_SIZE * 2, WORLD_MAX_X - TILE_SIZE * 3)
    elseif roll < 0.45 and bridge and abs((bridge[1] + bridge[2]) / 2 - px) < 500 then
        x = rand(bridge[1], bridge[2])
    end
    Crate(x)
end

-- the ground stretch (x range) containing x: between the level's pits
function Game:groundStretch(x)
    local lo, hi = 40, WORLD_MAX_X - 40
    for _, pit in ipairs(Level.current.pits or {}) do
        if x <= pit[1] then
            hi = math.min(hi, pit[1] - 30)
        elseif x >= pit[2] then
            lo = math.max(lo, pit[2] + 30)
        end
    end
    return lo, hi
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

-- A safety net: the player has been seen (rarely, on the Playdate) to drop
-- through the ground and keep falling below the level, still alive but
-- off the screen. Fallen below the level, they're put back on the ground
-- where they are. (Game.fallRescues counts it, for the logs and tests.)
Game.fallRescues = 0
-- (well below Cloud Isles' own catch at DISPLAY_HEIGHT + 40: falling off
-- the isles is meant to happen, and a cloud catches you first)
local FALL_LIMIT <const> = DISPLAY_HEIGHT + 120
function Game:rescueFallen(player)
    local pos = player.position
    if pos.y <= FALL_LIMIT or player.vehicle then return end
    Game.fallRescues += 1
    local x = clamp(pos.x, 8, WORLD_MAX_X - 8)
    local _, by, _, bh = player:getBounds()
    local feet = by + bh - player.y   -- (feet below the sprite's position)
    pos.x, pos.y = x, self.map:groundY(x) - feet - 2
    player.vy = 0
    player:moveTo(pos.x, pos.y)
    print(("RESCUED the player from falling through the ground at x %.0f"):format(x))
end

function Game:update()
    Crank.update()   -- once per frame; everything else reads Crank.*
    if not self.playing then return end

    self:updateGun()
    self.inventory:update()
    Damage.update()
    Perf.lap("gun")

    local player = self.player
    player:step()
    self:rescueFallen(player)
    Perf.lap("player")
    local px, py = player.position.x, player.position.y
    self:updateHelicopters(px, py)
    Perf.lap("helicopters")
    self:updateSoldiers(px, py)
    self:updateJeeps(px, py)

    self:updateAim(px, py)
    self.gun:track(px, py, self.aimX or px, self.aimY or 0)
    Perf.lap("enemies+aim")

    -- the ground under the player: searchlights aim there (steady while jumping)
    if player.onGround or not self.groundY then self.groundY = py end
    Perf.lap("sky")
    self:updateCamera(px)
    Perf.lap("camera")
    self.band:update(self.director.wave)
    Perf.lap("band")
    -- (one table, refilled each frame)
    local h = self.hudArgs or {}
    self.hudArgs = h
    h.health, h.maxHealth = player:getHealth(), player.maxHealth
    h.gun, h.reload = self.gun.gun, self.gun:getReloadProgress()
    h.wave, h.score, h.combo = self.director.wave, self.score.total, self.score.combo
    self.hud:show(h)
    Perf.lap("hud")

    if player:isDead() then
        self:gameOver()
    end
end

-- driving a hijacked car with Settings "carGatling" on: the car's gatling
-- is the only gun
function Game:drivingCar()
    local v = self.player.vehicle
    return v ~= nil and v.tag == "ridejeep" and Settings.on("carGatling")
end

-- flying a hotwired chopper with Settings "chopperMinigun" on
function Game:flyingChopper()
    local v = self.player.vehicle
    return v ~= nil and v.tag == "playerheli" and Settings.on("chopperMinigun")
end

-- the gun bolted to whatever you're riding, if it has one: its definition,
-- rate (rounds a frame) and what to shout
function Game:vehicleGun()
    if self:drivingCar() then return VEHICLE_GATLING, Settings.get("carGatlingRate"), "GATLING!" end
    if self:flyingChopper() then return CHOPPER_MINIGUN, Settings.get("chopperMinigunRate"), "MINIGUN!" end
end

function Game:updateGun()
    if self.outOfAmmo then
        self.outOfAmmo = false
        self.inventory:removeCurrentGun()
    end
    local def, rate, shout = self:vehicleGun()
    if def then
        if self.gun.gun.label ~= def.label or not self.gun.gun.vehicleOnly then
            self.gun:remove()
            local gun = table.shallowcopy(def)
            gun.shotsPerFrame = rate
            self.gun = AnimatedGun(gun)
            Popup(self.player.position.x, self.player.position.y - 60, {shout})
        end
        self.gun:setTriggerHeld(isPressed(playdate.kButtonB))
        return
    end
    if justPressed(playdate.kButtonUp) then
        self.inventory:nextGun()
    end
    if self.gun.gun.vehicleOnly or self.inventory:getCurrentGun() ~= self.gun.gun then
        self:equipCurrentGun()   -- (out of the car: your own gun back)
    end
    self.gun:setTriggerHeld(isPressed(playdate.kButtonB))
end

function Game:gameOver()
    self.playing = false
    Perf.save()   -- (perflog.json: tools/perflog.sh)
    if self.player.vehicle then self.player.vehicle:eject() end
    for _, heli in ipairs(self.helicopters) do heli:destroy() end
    self.helicopters = {}
    for _, s in ipairs(self.soldiers) do s:destroy() end
    self.soldiers = {}
    for _, j in ipairs(self.jeeps) do j:destroy() end
    self.jeeps = {}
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
-- (plus any explosion shake)
function Game:updateCamera(playerX)
    local x = floor(clamp(playerX - DISPLAY_WIDTH_HALF + 60, CAMERA_MIN_X, CAMERA_MAX_X))
    local ox, oy = -x + Effects.shakeX, Effects.shakeY
    if x ~= self.cameraX or ox ~= self.offsetX or oy ~= self.offsetY then
        self.cameraX, self.offsetX, self.offsetY = x, ox, oy
        gfx.setDrawOffset(ox, oy)
        gfx.sprite.addDirtyRect(-ox - 8, -oy - 8, DISPLAY_WIDTH + 16, DISPLAY_HEIGHT + 16)
    end
end

-- ------------------------------------------------------------------ frame

local spriteUpdate <const> = gfx.sprite.update
local frameTimerUpdate <const> = playdate.frameTimer.updateTimers
local timerUpdate <const> = playdate.timer.updateTimers

-- One frame of the whole game, shared by main.lua, the Simulator tests and
-- autoplay. While the debug panel is open the game is paused: only the
-- panel draws.
function Game.frame(game)
    if game.debugPanel:isOpen() then
        game.debugPanel:draw()
        return
    end
    Perf.beginFrame()
    game:update()
    Debug.updateOverlay()
    spriteUpdate()            -- every sprite's update, then drawing what changed
    Perf.lap("sprites+draw")
    frameTimerUpdate()
    timerUpdate()
    Perf.lap("timers")
    GC.guard()
    Perf.lap("gc guard")
    Perf.endFrame(game.levelName, game.director and game.director.wave)
    if DEBUG or Debug.showFPS then
        -- below the stats line when that's showing too
        playdate.drawFPS(DISPLAY_WIDTH - 18, Debug.showStats and 16 or 0)
    end
    if Debug.perfGraph then
        Perf.drawGraph()
        Perf.graphShown = true
    elseif Perf.graphShown then
        Perf.clearGraph()
        Perf.graphShown = false
    end
end
