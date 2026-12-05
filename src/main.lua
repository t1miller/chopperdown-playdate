import 'CoreLibs/object'
import 'CoreLibs/graphics'
import 'CoreLibs/sprites'
import 'CoreLibs/timer'
import 'CoreLibs/frameTimer'
import 'CoreLibs/easing'

-- load order matters: these define globals the rest of the game uses
import 'utils'
import 'constants'
import 'save'
import 'sfx'
import 'game'

local gfx <const> = playdate.graphics
local spriteUpdate <const> = gfx.sprite.update
local frameTimerUpdate <const> = playdate.frameTimer.updateTimers
local timerUpdate <const> = playdate.timer.updateTimers

playdate.display.setRefreshRate(30)
math.randomseed(playdate.getSecondsSinceEpoch())

local game = Game()

function playdate.update()
    game:update()
    spriteUpdate()
    frameTimerUpdate()
    timerUpdate()
    if DEBUG then
        playdate.drawFPS(0, 0)
    end
end
