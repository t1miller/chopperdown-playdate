-- Entry point for the showcase build (tools/make_showcase.sh): the real
-- game, played by the autoplay bot (tests/autoplay/autoplay_bot.lua) on a
-- scripted tour of every map, a boss, a hijacked jeep, map weapons and the
-- creatures' band, with a banner naming each part. Every other frame is
-- saved as f_<frame>.png in the folder given after the .pdx; the script
-- turns them into the README's GIF. Writes done.txt to the game's data
-- folder and quits when the tour is over.

import 'CoreLibs/object'
import 'CoreLibs/graphics'
import 'CoreLibs/sprites'
import 'CoreLibs/timer'
import 'CoreLibs/frameTimer'
import 'CoreLibs/easing'

-- the bot's buttons: before the game code, which caches the button functions
import 'autoplay_bot'

-- the same modules, in the same order, as src/main.lua
import 'utils'
import 'constants'
import 'save'
import 'sfx'
Sfx.muteAll()
import 'game'
Music.muteAll()

local gfx <const> = playdate.graphics
local K <const> = playdate
local FPS <const> = 30
local CAPTURE_EVERY <const> = 2   -- frames: the GIF runs at 15 fps

local outDir = nil
for _, arg in ipairs(playdate.argv or {}) do
    if not arg:match("%.pdx/?$") then outDir = arg end
end

playdate.display.setRefreshRate(FPS)
playdate.setAutoLockDisabled(true)
math.randomseed(7)   -- the same tour every time
GC.apply()

Crank.override = {docked = true}     -- the crank only turns when the tour turns it
Debug.godMode = true                 -- the bot never dies
Debug.infiniteAmmo = true
Save.set("band", 0)                  -- nobody in the cave yet: the finale fills it

local game = Game()
-- kills never end the wave: the tour picks the map
game.director.onKill = function(self)
    self.kills += 1
    return false
end
local frameNo = 0
local scripted = nil   -- buttons the tour holds instead of the bot's (nil: the bot plays)

-- ------------------------------------------------------------------ tour

local function wait(seconds)
    for _ = 1, math.floor(seconds * FPS) do coroutine.yield() end
end

local function waitUntil(test, seconds)
    for _ = 1, math.floor(seconds * FPS) do
        if test() then return true end
        coroutine.yield()
    end
    return false
end

-- everything flying goes, quietly (the boss would follow you to the next map)
local function clearSky()
    for _, heli in ipairs(game.helicopters) do heli:destroy() end
    game.helicopters = {}
    game.helicopter = nil
end

local function equip(name)
    game.inventory:addGun(name)
    game.inventory.currentIdx = game.inventory:findGun(name)
end

-- a map at a wave, named by a banner (never a boss wave: the game would
-- send its own boss after every clearSky; the tour spawns bosses itself)
local function visit(wave, title, subtitle)
    clearSky()
    Debug.setWave(wave)
    Banner(title:upper(), subtitle and subtitle:upper())
end

local function firstRide()
    for _, s in ipairs(gfx.sprite.getAllSprites()) do
        ---@diagnostic disable-next-line: param-type-mismatch -- (a class is a table)
        if s:isa(RideJeep) then return s end
    end
end

local tour = coroutine.create(function()
    wait(0.5)

    visit(2, "CHOPPER DOWN", "Bring down the helicopters")
    Debug.spawn("hover")
    wait(4)
    Debug.spawn("strafe")
    wait(4)

    visit(4, "THE SNOWFIELD", "The Hind fires rockets")
    Debug.spawn("hind")
    Debug.spawn("jeep")
    wait(8)

    visit(6, "THE CORAL REEF", "Boss: a battleship")
    Debug.spawn("boss")
    wait(10)

    Bot.switchWeapons = false
    visit(7, "EMBER CRAGS", "Each map has its own weapon")
    equip(MAP_WEAPON.embers)
    Debug.spawn("hover")
    Debug.spawn("jeep")
    wait(7)

    visit(9, "THE BAYOU", "Moonshine mortar")
    equip(MAP_WEAPON.swamp)
    Debug.spawn("jeep")
    Debug.spawn("hover")
    wait(7)

    visit(11, "CLOUD ISLES", "Storm caller")
    equip(MAP_WEAPON.sky)
    Debug.spawn("drones")
    wait(7)

    visit(13, "THE MOON", "Tractor beam")
    equip(MAP_WEAPON.moon)
    Debug.spawn("hover")
    wait(7)

    Bot.switchWeapons = true
    Debug.giveAllWeapons()
    visit(16, "BOSS EVERY 5 WAVES", "Wreck its guns, then the core")
    Debug.spawn("boss")
    wait(10)

    -- hijack the general's jeep: shoot it, climb in, drive
    clearSky()
    Banner("HIJACK HIS JEEP", "AND SPRAY ITS GATLING")
    local jeep = game:spawnJeep(1)
    waitUntil(function() return jeep.onGround and jeep.vy == 0 end, 5)
    wait(2)   -- (the banner first, then the hijack's own popups)
    jeep:hit({ammo = {damage = 999}})
    local ride = firstRide()
    if ride then
        scripted = {}
        wait(0.2)
        local player = game.player
        player.position.x = ride.x
        player:moveTo(player.position.x, player.position.y)
        Crank.override = {docked = false, position = 0, change = 40}
        waitUntil(function() return player.vehicle == ride end, 2)
        Debug.spawn("hover")
        -- forward and back, firing
        scripted = {[K.kButtonB] = true}
        for _, change in ipairs({14, -14, 14}) do
            Crank.override = {docked = false, position = 0, change = change}
            wait(2)
        end
        Crank.override = {docked = true}
        scripted = nil
    end
    wait(1)

    -- the band: all of them in the cave, playing (back at the start, on foot)
    clearSky()
    game:loadLevel(game.levelName)
    visit(16, "THE CREATURES' BAND", "One creature at a time, one song")
    game.band:setMembers(11)
    scripted = {[K.kButtonB] = true}
    Debug.spawn("hover")
    wait(6)
    scripted = nil
end)

-- ----------------------------------------------------------------- frame

local function capture()
    if not outDir or not playdate.simulator or frameNo % CAPTURE_EVERY ~= 0 then return end
    playdate.simulator.writeToFile(gfx.getDisplayImage(), ("%s/f_%05d.png"):format(outDir, frameNo))
end

local function finish(message)
    local f = playdate.file.open("done.txt", playdate.file.kFileWrite)
    if f then
        f:write(message .. "\n")
        f:close()
    end
    print("showcase: " .. message)
    if playdate.simulator then playdate.simulator.exit() end
end

function playdate.update()
    frameNo += 1
    local ok, err = coroutine.resume(tour)
    if not ok then
        finish("FAILED: " .. tostring(err) .. "\n" .. debug.traceback(tour))
        return
    end
    if scripted then
        Bot.held, Bot.just = scripted, {}
    else
        Bot.step(game)
    end
    ok, err = xpcall(Game.frame, debug.traceback, game)
    if not ok then
        finish("FAILED: " .. tostring(err))
        return
    end
    capture()
    if coroutine.status(tour) == "dead" then
        finish(("ok: %d frames"):format(frameNo))
    end
end
