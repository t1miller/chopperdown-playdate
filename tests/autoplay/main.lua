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
if OPTIONS.gen then Settings.set("gcMode", "generational") else Settings.set("gcMode", "incremental") end
if OPTIONS.nocap then Settings.set("gcCap", "off") elseif not OPTIONS.alloc then Settings.set("gcCap", 4) end
GC.apply()
math.randomseed(playdate.getSecondsSinceEpoch())

local game = Game()
if OPTIONS.start then game:loadLevel(OPTIONS.start) end   -- (start on one map)
local frame, games, maxSprites, bestScore = 0, 1, 0, 0
local wasPlaying = true

local optionNames = {}
for name in pairs(OPTIONS) do optionNames[#optionNames + 1] = name end
report("started (options: %s)", #optionNames > 0 and table.concat(optionNames, ", ") or "none")

if OPTIONS.deep then Debug.perfDeep = true end   -- which kinds of sprite cost what (adds a little)

-- the player's state, for chasing "the player went invisible"
local function playerState(why)
    local pl = game.player
    local inList = false
    for _, sp in ipairs(playdate.graphics.sprite.getAllSprites()) do if sp == pl then inList = true end end
    local img = pl:getImage()
    local w, h = 0, 0
    if img then w, h = img:getSize() end
    local cx = -playdate.graphics.getDrawOffset()
    -- black pixels on the real screen where the player is
    local gfx = playdate.graphics
    local ox, oy = gfx.getDrawOffset()
    local bx, by, bw, bh = pl:getBounds()
    local screen = gfx.getDisplayImage()
    local ink, inkImg = 0, 0
    for sy = by + oy, by + oy + bh - 1 do
        for sx = bx + ox, bx + ox + bw - 1 do
            if sx >= 0 and sx < 400 and sy >= 0 and sy < 240 and screen:sample(sx, sy) == gfx.kColorBlack then ink += 1 end
        end
    end
    if img then
        for iy = 0, h - 1 do for ix = 0, w - 1 do if img:sample(ix, iy) == gfx.kColorBlack then inkImg += 1 end end end
    end
    report("PS %s: in %s vis %s img %dx%d ink %d screen-ink %d at %.0f,%.0f cam %.0f z %d dig %s veh %s mem %.0f", why,
        tostring(inList), tostring(pl:isVisible()), w, h, inkImg, ink, pl.x, pl.y, cx, pl:getZIndex(),
        tostring(pl.dig), tostring(pl.vehicle ~= nil), collectgarbage("count"))
end

local function giveAllGuns()
    for name in pairs(GUN_TYPE) do
        local _, entry = game.inventory:findGun(name)
        if not entry then game.inventory:addGun(name) end
    end
end

-- ---------------------------------------------------------- alloc profile
-- (option "alloc", in the Simulator) Wraps every function of every class
-- and module and counts the memory each allocates itself (not counting
-- what the functions it calls allocate), so the report says where the
-- garbage comes from: "AL 10s 1840 KB | Bullet:update 420, ...".
local Alloc = {kb = {}, calls = {}}
local gcount = collectgarbage
local allocDepth, allocChild = 0, {}
local SKIP_GLOBALS = {_G = true, package = true, string = true, table = true, math = true, playdate = true,
    coroutine = true, utf8 = true, os = true, io = true, debug = true, json = true, Object = true, Perf = true}

local function wrapAlloc(tbl, key, label)
    local original = rawget(tbl, key)
    if type(original) ~= "function" then return end
    tbl[key] = function(...)
        allocDepth += 1
        local depth = allocDepth
        allocChild[depth] = 0
        local before = gcount("count")
        local r1, r2, r3, r4, r5 = original(...)
        local total = gcount("count") - before
        allocDepth = depth - 1
        if total > 0 then
            local own = total - allocChild[depth]
            if depth > 1 then allocChild[depth - 1] += total end
            if own > 0 then Alloc.kb[label] = (Alloc.kb[label] or 0) + own end
        end
        Alloc.calls[label] = (Alloc.calls[label] or 0) + 1
        return r1, r2, r3, r4, r5
    end
end

function Alloc.instrument()
    local names = {}
    for name, value in pairs(_G) do
        if type(value) == "table" and type(name) == "string" and name:match("^[A-Z]") and not SKIP_GLOBALS[name] then
            names[#names + 1] = name
        end
    end
    for _, name in ipairs(names) do
        local tbl = _G[name]
        local isClass = rawget(tbl, "className") == name
        local keys = {}
        for k in pairs(tbl) do keys[#keys + 1] = k end
        for _, k in ipairs(keys) do
            local v = rawget(tbl, k)
            if type(k) == "string" and not k:match("^__") then
                if type(v) == "function" then
                    wrapAlloc(tbl, k, name .. (isClass and ":" or ".") .. k)
                elseif type(v) == "table" and not isClass and rawget(v, "className") == nil then
                    for k2, v2 in pairs(v) do
                        if type(k2) == "string" and type(v2) == "function" then
                            wrapAlloc(v, k2, name .. "." .. k .. "." .. k2)
                        end
                    end
                end
            end
        end
    end
end

-- (running totals, never reset: a table growing while measured would be
-- counted against whichever function was running)
Alloc.lastKB, Alloc.lastCalls = {}, {}
function Alloc.report(seconds)
    local list = {}
    local sum = 0
    for label, total in pairs(Alloc.kb) do
        local kb = total - (Alloc.lastKB[label] or 0)
        Alloc.lastKB[label] = total
        sum += kb
        if kb >= 5 then list[#list + 1] = {label, kb} end
    end
    local calls = {}
    for label, n in pairs(Alloc.calls) do
        calls[label] = n - (Alloc.lastCalls[label] or 0)
        Alloc.lastCalls[label] = n
    end
    table.sort(list, function(x, y) return x[2] > y[2] end)
    local parts = {}
    for i = 1, math.min(25, #list) do
        parts[i] = ("%s %.0f (%d)"):format(list[i][1], list[i][2], calls[list[i][1]] or 0)
    end
    return ("%.0f KB/s attributed | %s"):format(sum / seconds, table.concat(parts, ", "))
end

if OPTIONS.alloc then
    Alloc.instrument()
    -- no collecting while measuring (its freeing would hide allocations);
    -- a full collect at each report instead
    playdate.setMinimumGCTime(0)
    playdate.setGCScaling(1, 1)
    Settings.set("gcCap", "off")   -- (the guard would collect while measuring)
    collectgarbage("stop")
    -- (a check of the measuring itself: these allocate nothing)
    local function per(label, f)
        local before = collectgarbage("count")
        for _ = 1, 1000 do f() end
        report("AL check %s: %.0f bytes a call", label, (collectgarbage("count") - before))
    end
    per("isOpen", function() return game.debugPanel:isOpen() end)
    per("Settings.get", function() return Settings.get("heliHover") end)
    per("nothing", function() end)
    per("isOpen again", function() return game.debugPanel:isOpen() end)
    local gfx = playdate.graphics
    local tbl = HeliArt.imagetable(1)
    per("imagetable[n]", function() return tbl[3] end)
    per("getImage(n)", function() return tbl:getImage(3) end)
    local probe = gfx.sprite.new()
    probe:setSize(4, 4)
    probe:setCollideRect(0, 0, 4, 4)
    probe:moveTo(-500, -500)
    probe:add()
    per("moveWithCollisions, nothing hit", function() probe:moveWithCollisions(-500, -500) end)
    per("moveTo", function() probe:moveTo(-500, -500) end)
    per("querySpritesInRect, empty", function() return gfx.sprite.querySpritesInRect(-600, -600, 4, 4) end)
    per("overlappingSprites, none", function() return probe:overlappingSprites() end)
    probe:remove()
    per("getAllSprites", function() return gfx.sprite.getAllSprites() end)
    local img = gfx.image.new(100, 20)
    gfx.pushContext(img)
    per("drawText", function() gfx.drawText("12345", 0, 0) end)
    per("drawTextAligned", function() gfx.drawTextAligned("12345", 90, 0, kTextAlignment.right) end)
    per("getTextWidth", function() return gfx.getSystemFont():getTextWidth("12345") end)
    gfx.popContext()
    per("Score.format", function() return Score.format(123456) end)
    per("tostring(n)", function() return tostring(1234) end)
    per("getElapsedTime", function() return playdate.getElapsedTime() end)
    per("getButtonState", function() return playdate.getButtonState() end)
    per("buttonIsPressed", function() return playdate.buttonIsPressed(playdate.kButtonA) end)
    per("getCrankPosition", function() return playdate.getCrankPosition() end)
    per("closure", function() local f = function() end return f end)
    per("sprite:getPosition", function() return game.player:getPosition() end)
    per("sprite.x", function() return game.player.x end)
    per("setImage same", function() game.player:setImage(game.player:getImage()) end)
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
            Bot.checkAt = frame + 30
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
            Bot.checkAt = frame + 30
        end
    end
    wasPlaying = game.playing

    Debug.showFPS = true
    Game.frame(game)
    if Bot.checkAt == frame or frame % 300 == 150 then playerState(Bot.checkAt == frame and "check" or "tick") end
    -- the player's last 60 frames, dumped the first time they fall off the bottom
    do
        local pl = game.player
        Bot.trail = Bot.trail or {}
        local i = frame % 60 + 1
        local e = Bot.trail[i] or {}
        Bot.trail[i] = e
        e.f, e.x, e.y, e.vy, e.g, e.foot, e.veh, e.cr = frame, pl.position.x, pl.position.y, pl.vy or 0,
            pl.onGround, pl.foot and pl.foot.name or "-", pl.vehicle and pl.vehicle.tag or "-", pl.crouching
        Bot.rescues = Bot.rescues or 0
        if Game.fallRescues > Bot.rescues and not Bot.dumped then
            Bot.rescues = Game.fallRescues
            report("TR the player fell through the ground (rescue %d)", Game.fallRescues)
            Bot.dumped = true
            for k = 1, 60 do
                local t = Bot.trail[(frame + k) % 60 + 1]
                if t and t.f then
                    report("TR f%d %.1f,%.1f vy %.1f ground %s foot %s veh %s crawl %s", t.f, t.x, t.y, t.vy,
                        tostring(t.g), tostring(t.foot), tostring(t.veh), tostring(t.cr))
                end
            end
            local walls = {}
            for _, sp in ipairs(playdate.graphics.sprite.querySpritesInRect(pl.position.x - 40, 150, 80, 100)) do
                walls[#walls + 1] = tostring(sp.tag) .. "@" .. math.floor(sp.x) .. "," .. math.floor(sp.y)
            end
            report("TR under the fall: %s", table.concat(walls, " "))
        end
        if Game.fallRescues == Bot.rescues then Bot.dumped = false end
    end

    -- (counted twice a second: getAllSprites is 1.3 KB of garbage a call)
    local sprites = Bot.sprites or 0
    if frame % 15 == 0 then
        sprites = #playdate.graphics.sprite.getAllSprites()
        Bot.sprites = sprites
    end
    if sprites > maxSprites then maxSprites = sprites end
    if frame % 300 == 0 then
        -- the last 10 s: real frames a second, slow frames, freezes, what costs
        local t = now()
        local fps = Bot.lastReportMS and 300 * 1000 / (t - Bot.lastReportMS) or 30
        Bot.lastReportMS = t
        -- (into autoplay.log on the device as well: the USB link drops lines)
        if OPTIONS.alloc then
            local grown = collectgarbage("count") - (Alloc.memAfter or 0)
            report("AL %ds %s garbage %.0f KB/s | %s", frame // 30, game.levelName, grown / 10, Alloc.report(10))
            collectgarbage("collect")
            collectgarbage("stop")
            Alloc.memAfter = collectgarbage("count")
        end
        report("AP %ds %s [%s] fps %.1f | %s%s", frame // 30, game.levelName, OPTIONS.layers and LAYERS[Bot.layer] or "-",
            fps, Perf.takeWindow(), Perf.deviceStats())
        local gun = game.gun and game.gun.gun
        report("GC %ds mem %.0f KB guard %d", frame // 30, collectgarbage("count"), GC.guardSteps)
        report("%3ds  game %d  helis %d  hp %d  gun %s  sprites %d (max %d)  mem %.0f KB  fps %d%s",
            frame // 30, games, game.helisDestroyed, game.player:getHealth(),
            gun and gun.name or "-", sprites, maxSprites, collectgarbage("count"),
            playdate.getFPS(), manual() and "  [you]" or "")
    end
end
