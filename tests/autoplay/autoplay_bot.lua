-- The autoplay bot: presses the buttons like a player would (runs about,
-- goes for crates, jumps, fires in bursts, now and then switches weapons).
-- Shared by the autoplay build (tests/autoplay/main.lua) and the README's
-- showcase (tests/showcase/showcase_main.lua).
--
-- Import it before the game code: it replaces playdate.buttonIsPressed and
-- playdate.buttonJustPressed, which the game caches when it loads.
--
--   Bot.step(game)            press this frame's buttons
--   Bot.manualUntilMS = t     real buttons work until then (autoplay)
--   Bot.switchWeapons = false keeps the current gun

local K <const> = playdate
local now <const> = playdate.getCurrentTimeMilliseconds
local rand <const> = math.random

Bot = {
    move = nil, moveFrames = 0,
    fireFrames = 0, firing = true,
    jumpHold = 0, crouchFrames = 0,
    deadFrames = 0,
    manualUntilMS = 0,
    switchWeapons = true,
    held = {}, just = {},
}

-- real buttons, while someone has taken over
function Bot.manual()
    return now() < Bot.manualUntilMS
end

local realIsPressed <const> = playdate.buttonIsPressed
local realJustPressed <const> = playdate.buttonJustPressed
playdate.buttonIsPressed = function(b)
    if Bot.manual() then return realIsPressed(b) end
    return Bot.held[b] == true
end
playdate.buttonJustPressed = function(b)
    if Bot.manual() then return realJustPressed(b) end
    return Bot.just[b] == true
end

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
    local held, just = {}, {}
    Bot.held, Bot.just = held, just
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
    if Bot.switchWeapons and rand() < 0.006 then
        just[K.kButtonUp] = true
        held[K.kButtonUp] = true
    end
end
