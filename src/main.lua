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
-- the garbage collector works a little every frame (Settings "gcTime")
GC.apply()

-- drawn now, at start-up, not the moment you first hotwire a wreck (a
-- 100 ms stall mid-game on the Playdate)
PlayerHeliArt.frames()
-- ...and the scouts' smaller helicopters, boats and landers (built the
-- first time one appeared: 40 ms and more in the middle of a fight)
ToucanArt.imagetable()
for _, scale in ipairs({1, 0.6}) do
    HeliArt.imagetable(scale)
    BoatArt.imagetable(scale)
    LanderArt.imagetable(scale)
    for _, design in ipairs(HeliArts.DESIGNS) do HeliArts.imagetable(design, scale) end
end
HeliArts.imagetable("drone", 0.45)
HindArt.imagetable(1)
MiniGun.prepare()
-- the map weapons' guns, shots and every crate (all drawn in code)
for _, name in ipairs(GunArt.NAMES) do
    GunArt.sheet(name)
    GunArt.icon(name)
end
MapWeapons.prepare()
for _, item in ipairs({"SIREN", table.unpack(GunArt.NAMES)}) do CrateArt.parachute(item); CrateArt.crate(item) end
for name in pairs(GUN_TYPE) do CrateArt.parachute(name); CrateArt.crate(name) end
for name in pairs(PERK_NAMES) do CrateArt.parachute(name); CrateArt.crate(name) end

function playdate.update()
    Game.frame(game)
end

-- the system menu opening: a good moment to save the performance log
function playdate.gameWillPause()
    Perf.save()
end
