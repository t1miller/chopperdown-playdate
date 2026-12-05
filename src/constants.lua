local Point <const> = playdate.geometry.point

-- display
DISPLAY_WIDTH, DISPLAY_HEIGHT = playdate.display.getSize()
DISPLAY_WIDTH_HALF = DISPLAY_WIDTH / 2

-- background tile map
TILE_SIZE = 20
TILE_PER_ROW = 57
BACKGROUND_WIDTH = TILE_PER_ROW * TILE_SIZE
BACKGROUND_HEIGHT = 240

-- camera
CAMERA_MAX_X = BACKGROUND_WIDTH - DISPLAY_WIDTH - TILE_SIZE
CAMERA_MIN_X = 0

-- world bounds used to cull anything that leaves the map
WORLD_MAX_X = BACKGROUND_WIDTH - TILE_SIZE

-- player
PLAYER_MAX_X = WORLD_MAX_X
PLAYER_MIN_X = 8
PLAYER_START_X, PLAYER_START_Y = 102, 210

-- helicopter
HELICOPTER_WIDTH = 136

-- z-order (higher draws on top)
Z = {
    BACKGROUND = -20, -- parallax scenery behind the level
    BIGFOOT = -15,    -- strolling in the background
    CANOPY = -10,     -- vines hanging behind the action
    MAP = 0,
    SKY = 1,          -- night shading over the map
    HELICOPTER = 500,
    WATER = -5,       -- behind the ground, which frames it
    CRATE = 700,
    PLAYER = 1000,
    GUN = 1000,
    TOUCAN = 1000,
    PROJECTILE = 1100,
    BLOOD = 1200,
    EFFECT = 1300,
    WEATHER = 4000,
    POPUP = 4500,
    HUD = 5000,
    HUD_OVERLAY = 6000,
    DIALOG = 10000,
    EXPLOSION = 10000,
}

-- true when (x, y) has left the playable world
function isOutOfWorld(x, y)
    return x < 0 or x > WORLD_MAX_X or y < 0 or y > DISPLAY_HEIGHT
end
