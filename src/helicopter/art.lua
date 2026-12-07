-- How helicopters look (Settings "heliFill" and "heliEdge"). The art in
-- images/helicopter is outlines only, so the scenery shows through the
-- body. images/helicopter-fill marks the inside of each frame (made with
-- tools/heli_fill_mask.py); filling it makes the helicopter read as solid,
-- and a white edge keeps it apart from dark or dithered scenery.

import 'settings'

local gfx <const> = playdate.graphics

HeliArt = {}

local SHADE <const> = 0.25   -- the "shaded" body: a light grey

local cache = {}

local function compose(lines, fill, mask, edge)
    local w, h = lines:getSize()
    local img = gfx.image.new(w, h, gfx.kColorClear)
    gfx.pushContext(img)
        if edge then
            -- the outline drawn in white one pixel out all round
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            for dy = -1, 1 do
                for dx = -1, 1 do
                    if dx ~= 0 or dy ~= 0 then lines:draw(dx, dy) end
                end
            end
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        end
        if fill ~= "see-through" then
            mask:draw(0, 0)
            if fill == "shaded" then
                gfx.setStencilImage(mask)   -- (draws only where the mask is white)
                gfx.setColor(gfx.kColorBlack)
                ditherBlack(SHADE, gfx.image.kDitherTypeBayer4x4)
                gfx.fillRect(0, 0, w, h)
                gfx.clearStencil()
            end
        end
        lines:draw(0, 0)
    gfx.popContext()
    return img
end

-- the helicopter imagetable at a scale, as the settings say it should look
function HeliArt.imagetable(scale)
    scale = scale or 1
    local fill, edge = Settings.get("heliFill"), Settings.get("heliEdge") == "on"
    local key = fill .. tostring(edge) .. scale
    if cache[key] then return cache[key] end
    local tbl
    if fill == "see-through" and not edge then
        tbl = Assets.scaledImagetable("images/helicopter", scale)
    else
        local lines, masks = Assets.imagetable("images/helicopter"), Assets.imagetable("images/helicopter-fill")
        tbl = gfx.imagetable.new(#lines)
        for i = 1, #lines do
            local img = compose(lines[i], fill, masks[i], edge)
            tbl:setImage(i, scale == 1 and img or img:scaledImage(scale))
        end
    end
    cache[key] = tbl
    return tbl
end
