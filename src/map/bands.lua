-- The bands that gather in the cave. Each map can have its own (a level's
-- `band` field names it) and each has its own cave inside the mountain;
-- the rest get the legends, the band of mixed mythical creatures from
-- Song.PARTS. Settings "bandPerMap" off: the legends everywhere.
--
-- Every band has eleven members, in the order they arrive. Member i plays
-- part i of the song (Song.PARTS[i].instrument), and is drawn playing that
-- instrument, so what you see is what you hear.
--
-- How many are in each band's cave is saved, under "band" for the legends
-- and "band_<key>" for the others (tools/install.sh resets them all).
--
--   Bands.LIST[key] = {
--       title,               shown when you meet them
--       members,             eleven creature names (map/creatures)
--       cave(cx, cy),        optional: draws the cave's furnishings, behind
--                            the band, once the fire is lit (cx/cy turn
--                            cave-mouth coordinates into the image's)
--       caveDark(cx, cy),    optional: the same before the fire's lit
--       fire(x, y, flicker), optional: their fire, instead of the campfire
--   }

import 'music/song'
import 'settings'

Bands = {}

local legends = {}
for i, part in ipairs(Song.PARTS) do legends[i] = part.creature end

Bands.LIST = {
    legends = {title = "THE LEGENDS", members = legends},
}

-- the band in the cave on the level being played
function Bands.key()
    local level = Level and Level.current
    local key = level and level.band
    if key and Bands.LIST[key] and Settings.get("bandPerMap") == "on" then return key end
    return "legends"
end

function Bands.get(key)
    return Bands.LIST[key or Bands.key()]
end

-- the Save key for a band's count
function Bands.saveKey(key)
    return key == "legends" and "band" or ("band_" .. key)
end

-- how many are in a band's cave (saved)
function Bands.count(key)
    return Save.get(Bands.saveKey(key)) or 0
end

-- every band's cave back to empty
function Bands.resetAll()
    for key in pairs(Bands.LIST) do Save.set(Bands.saveKey(key), 0) end
end
