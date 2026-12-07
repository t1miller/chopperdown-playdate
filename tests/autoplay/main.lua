-- Entry point for the autoplay build (see tests/run_autoplay.sh).
-- Replaces src/main.lua: the real game runs, but a bot presses the buttons
-- forever so you can watch for problems. Press any button to take over for
-- a few seconds.
--
-- Simulator arguments (after the .pdx):
--   invincible   the bot never dies
--   allguns      the bot always carries every weapon
--   tour         a new map every minute, round all of them
-- On a Playdate (no arguments: tools/autoplay-device.sh) the options come
-- from autoplay_options.lua, written into the build.

import 'CoreLibs/object'
import 'CoreLibs/graphics'
import 'CoreLibs/sprites'
import 'CoreLibs/timer'
import 'CoreLibs/frameTimer'
import 'CoreLibs/easing'

local K <const> = playdate
local now <const> = playdate.getCurrentTimeMilliseconds
local rand <const> = math.random

-- ------------------------------------------------- bot-controlled buttons
-- installed before the game code, which caches these functions

local realIsPressed <const> = playdate.buttonIsPressed
local realJustPressed <const> = playdate.buttonJustPressed
local held, just = {}, {}
local manualUntilMS = 0
local MANUAL_MS <const> = 5000

local function manual()
    return now() < manualUntilMS
end

playdate.buttonIsPressed = function(b)
    if manual() then return realIsPressed(b) end
    return held[b] == true
end
playdate.buttonJustPressed = function(b)
    if manual() then return realJustPressed(b) end
    return just[b] == true
end

-- the same modules, in the same order, as src/main.lua
import 'utils'
import 'constants'
import 'save'
import 'sfx'
Sfx.muteAll()   -- never make noise while testing or watching
import 'game'
Music.muteAll()
-- (a short report every 10 s over the USB cable, tools/serial.py: a line
-- for every slow frame swamps the link and slows the game)

import 'autoplay_options'
local OPTIONS = {}
for name, on in pairs(AUTOPLAY_OPTIONS or {}) do OPTIONS[name] = on end
for _, arg in ipairs(playdate.argv or {}) do
    if not arg:match("%.pdx/?$") then   -- the first argument is the game itself
        OPTIONS[arg] = true
    end
end

-- ------------------------------------------------------------------- log
-- also written to Disk/Data/com.trent.chopperdown.autoplay/autoplay.log

local logFile = playdate.file.open("autoplay.log", playdate.file.kFileWrite)
local function report(fmt, ...)
    local line = fmt:format(...)
    print("autoplay: " .. line)
    if logFile then
        logFile:write(line .. "\n")
        logFile:flush()
    end
end

-- ------------------------------------------------------------------- bot

local Bot = {
    move = nil, moveFrames = 0,
    fireFrames = 0, firing = true,
    jumpHold = 0, crouchFrames = 0,
    deadFrames = 0,
}

local function nearestCrate(x)
    local best, bestDist
    for _, s in ipairs(playdate.graphics.sprite.getAllSprites()) do
        if s.tag == "crate" then
            local d = math.abs(s.x - x)
            if not bestDist or d < bestDist then best, bestDist = s, d end
        end
    end
    return best
end

function Bot.step(game)
    held, just = {}, {}
    local player = game.player
    local x = player.position.x

    -- movement: pick a new direction every so often, prefer going for crates
    Bot.moveFrames -= 1
    if Bot.moveFrames <= 0 then
        local crate = nearestCrate(x)
        local r = rand()
        if crate and r < 0.5 then
            Bot.move = crate.x > x and "right" or "left"
        elseif r < 0.8 then
            Bot.move = rand(2) == 1 and "right" or "left"
        else
            Bot.move = "idle"
        end
        Bot.moveFrames = rand(15, 90)
    end
    if x < 40 then Bot.move = "right" elseif x > WORLD_MAX_X - 40 then Bot.move = "left" end

    if Bot.crouchFrames > 0 then
        Bot.crouchFrames -= 1
        held[K.kButtonDown] = true
    elseif Bot.move == "right" then
        held[K.kButtonRight] = true
    elseif Bot.move == "left" then
        held[K.kButtonLeft] = true
    elseif rand() < 0.01 then
        Bot.crouchFrames = rand(20, 60)
    end

    -- jumping: random taps, sometimes held for a higher jump
    if Bot.jumpHold > 0 then
        Bot.jumpHold -= 1
        held[K.kButtonA] = true
    elseif player.onGround and rand() < 0.03 then
        just[K.kButtonA] = true
        held[K.kButtonA] = true
        Bot.jumpHold = rand(0, 12)
    end

    -- shooting in bursts
    Bot.fireFrames -= 1
    if Bot.fireFrames <= 0 then
        Bot.firing = rand() < 0.85
        Bot.fireFrames = rand(10, 120)
    end
    held[K.kButtonB] = Bot.firing

    -- now and then switch weapons
    if rand() < 0.006 then
        just[K.kButtonUp] = true
        held[K.kButtonUp] = true
    end
end

-- --------------------------------------------------------- layer test
-- (option "layers") every 20 s hides one layer of the picture, then the
-- next, so the reports show what each costs to draw (fps with it gone)

local LAYERS <const> = {"all", "no background", "no weather", "no band", "no hud", "no map tiles"}
Bot.layer = 1

local function eachSprite(fn)
    for _, s in ipairs(playdate.graphics.sprite.getAllSprites()) do fn(s) end
end

function Bot.nextLayers(game)
    Bot.layer = Bot.layer % #LAYERS + 1
    local name = LAYERS[Bot.layer]
    eachSprite(function(s)
        local cls = s.class and s.class.className
        local hide = (name == "no background" and cls == "Background")
            or (name == "no weather" and game.sky.overlay == s)
            or (name == "no band" and (s == game.band.cutawaySprite or s == game.band.fireSprite))
            or (name == "no hud" and s == game.hud)
            or (name == "no map tiles" and s == game.map)
        if hide then s:setVisible(false) elseif s.layerHidden then s:setVisible(true) end
        s.layerHidden = hide or nil
    end)
    if name == "no band" then
        for _, n in ipairs(game.band.noteSprites) do n:setVisible(false) end
    end
    report("AP layers: %s", name)
end

-- ------------------------------------------------------------------ game

playdate.display.setRefreshRate(30)
playdate.setAutoLockDisabled(true)   -- (nobody presses a button: it'd lock and pause)
-- the same garbage collection as the game (src/main.lua)
playdate.setMinimumGCTime(Settings.get("gcTime"))
playdate.setGCScaling(Settings.get("gcScaling"), Settings.get("gcScaling") + 0.25)
math.randomseed(playdate.getSecondsSinceEpoch())

local game = Game()
if OPTIONS.start then game:loadLevel(OPTIONS.start) end   -- (start on one map)
local frame, games, maxSprites, bestScore = 0, 1, 0, 0
local wasPlaying = true

local optionNames = {}
for name in pairs(OPTIONS) do optionNames[#optionNames + 1] = name end
report("started (options: %s)", #optionNames > 0 and table.concat(optionNames, ", ") or "none")

if OPTIONS.deep then Debug.perfDeep = true end   -- which kinds of sprite cost what (adds a little)

local function giveAllGuns()
    for name in pairs(GUN_TYPE) do
        local _, entry = game.inventory:findGun(name)
        if not entry then game.inventory:addGun(name) end
    end
end

function playdate.update()
    frame += 1

    -- any real button press hands control to you for a few seconds
    if playdate.getButtonState() ~= 0 then
        manualUntilMS = now() + MANUAL_MS
    end

    if game.debugPanel:isOpen() then
        Game.frame(game)   -- paused in the debug panel: you're in control
        return
    end
    if game.playing then
        if not manual() then Bot.step(game) end
        if OPTIONS.invincible and not PERKS.INVINCIBLE:isActive() then PERKS.INVINCIBLE:activate() end
        if OPTIONS.allguns and frame % 300 == 1 then giveAllGuns() end
        if OPTIONS.layers and frame % (30 * 20) == 0 then Bot.nextLayers(game) end
        if OPTIONS.tour and frame % (30 * 60) == 0 then
            -- the next map, round them all
            local levels = Director.LEVELS
            local i = 1
            for k, name in ipairs(levels) do if name == game.levelName then i = k end end
            local name = levels[i % #levels + 1]
            game:loadLevel(name)
            game.sky:set(game.director:sky(Level.current.skies))
            report("tour: %s", name)
        end
        Bot.deadFrames = 0
    else
        if wasPlaying then
            bestScore = math.max(bestScore, game.helisDestroyed)
            report("game %d over: %d helicopters down (best this session %d)", games, game.helisDestroyed, bestScore)
        end
        Bot.deadFrames += 1
        if Bot.deadFrames == 90 and not manual() then
            game.gameOverScreen.inputHandler.AButtonDown()
            games += 1
        end
    end
    wasPlaying = game.playing

    Debug.showFPS = true
    Game.frame(game)

    local sprites = #playdate.graphics.sprite.getAllSprites()
    if sprites > maxSprites then maxSprites = sprites end
    if frame % 300 == 0 then
        -- the last 10 s: real frames a second, slow frames, freezes, what costs
        local t = now()
        local fps = Bot.lastReportMS and 300 * 1000 / (t - Bot.lastReportMS) or 30
        Bot.lastReportMS = t
        -- (into autoplay.log on the device as well: the USB link drops lines)
        report("AP %ds %s [%s] fps %.1f | %s%s", frame // 30, game.levelName, OPTIONS.layers and LAYERS[Bot.layer] or "-",
            fps, Perf.takeWindow(), Perf.deviceStats())
        local gun = game.gun and game.gun.gun
        report("%3ds  game %d  helis %d  hp %d  gun %s  sprites %d (max %d)  mem %.0f KB  fps %d%s",
            frame // 30, games, game.helisDestroyed, game.player:getHealth(),
            gun and gun.name or "-", sprites, maxSprites, collectgarbage("count"),
            playdate.getFPS(), manual() and "  [you]" or "")
    end
end
