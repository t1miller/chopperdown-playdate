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

playdate.display.setRefreshRate(30)
math.randomseed(playdate.getSecondsSinceEpoch())

local game = Game()

function playdate.update()
    Game.frame(game)
end

-- the system menu opening: a good moment to save the performance log
function playdate.gameWillPause()
    Perf.save()
end
