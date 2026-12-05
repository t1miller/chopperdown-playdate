local gfx <const> = playdate.graphics

-- Flip to true while developing: enables logging and the FPS counter.
DEBUG = false

-- Only prints when DEBUG is on. Pass extra args instead of concatenating
-- so the string isn't built when logging is off.
function log(...)
    if DEBUG then
        print(...)
    end
end

function clamp(value, low, high)
    if value < low then return low end
    if value > high then return high end
    return value
end

-- Angle in degrees from (x1,y1) to (x2,y2), normalized to [0, 360).
-- 0 = right, 90 = down, 180 = left, 270 = up (screen coordinates).
function angleTo(x1, y1, x2, y2)
    return math.deg(math.atan(y2 - y1, x2 - x1)) % 360
end

-- Loading images from disk is slow on device, so every image and
-- imagetable is loaded once and shared.
Assets = {}
local imageCache = {}
local imagetableCache = {}

function Assets.image(path)
    local img = imageCache[path]
    if not img then
        img = gfx.image.new(path)
        assert(img, "missing image: " .. path)
        imageCache[path] = img
    end
    return img
end

function Assets.imagetable(path)
    local tbl = imagetableCache[path]
    if not tbl then
        tbl = gfx.imagetable.new(path)
        assert(tbl, "missing imagetable: " .. path)
        imagetableCache[path] = tbl
    end
    return tbl
end

-- An imagetable scaled down (or up) for smaller variants such as the scout
-- helicopter. Built once per path and scale.
local scaledCache = {}

function Assets.scaledImagetable(path, scale)
    if scale == 1 then return Assets.imagetable(path) end
    local key = path .. "@" .. scale
    local tbl = scaledCache[key]
    if not tbl then
        local source = Assets.imagetable(path)
        tbl = gfx.imagetable.new(#source)
        for i = 1, #source do
            tbl:setImage(i, source[i]:scaledImage(scale))
        end
        scaledCache[key] = tbl
    end
    return tbl
end
