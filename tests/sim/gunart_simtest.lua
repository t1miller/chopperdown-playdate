-- The map weapons' code-drawn art (gun/gunart.lua): every sheet laid out
-- like the other guns' sheets, the HUD icons fit their slot, the shots,
-- and a contact sheet of all of it to look at.

import 'gun/gunart'

local gfx <const> = playdate.graphics

local HUD_SLOT_W <const>, HUD_ICON_MAX_H <const> = 54, 15
local SHOT_NAMES <const> = {BOOMERANG = true, FROST = true, TORPEDO = true, MORTAR = true}

-- the frame's pixel at (x, y): white, black or clear
local function pixel(img, x, y)
    return img:sample(x, y)
end

SimTest.add("gunart: seven sheets of 14 frames, the left-facing 7 flipped top to bottom", function()
    SimTest.expectEq(#GunArt.NAMES, 7, "seven map weapons")
    for _, name in ipairs(GunArt.NAMES) do
        local sheet = GunArt.sheet(name)
        SimTest.expectEq(sheet:getLength(), 14, name .. " frames")
        SimTest.expect(GunArt.sheet(name) == sheet, name .. " sheet drawn once and kept")
        local w, h = sheet:getImage(1):getSize()
        SimTest.expect(h % 2 == 1, name .. " has an odd height (the barrel on the middle row)")
        SimTest.expect(w >= 28 and w <= 64 and h >= 13 and h <= 23, name .. " a gun's size, not " .. w .. "x" .. h)
        for i = 1, 14 do
            local fw, fh = sheet:getImage(i):getSize()
            SimTest.expect(fw == w and fh == h, name .. " frame " .. i .. " the same size as the rest")
        end
        for i = 1, 7 do
            local right, left = sheet:getImage(i), sheet:getImage(i + 7)
            for y = 0, h - 1 do
                for x = 0, w - 1 do
                    if pixel(right, x, y) ~= pixel(left, x, h - 1 - y) then
                        error(("%s frame %d isn't frame %d flipped at (%d, %d)"):format(name, i + 7, i, x, y))
                    end
                end
            end
        end
        -- loaded and empty look different
        local differs = false
        local loaded, empty = sheet:getImage(1), sheet:getImage(7)
        for y = 0, h - 1 do
            for x = 0, w - 1 do
                if pixel(loaded, x, y) ~= pixel(empty, x, y) then differs = true end
            end
        end
        SimTest.expect(differs, name .. ": loaded and not loaded look different")
        local muzzle = GunArt.MUZZLE[name]
        SimTest.expect(type(muzzle) == "number" and muzzle >= 0 and muzzle < w / 2, name .. " muzzle inset")
    end
end)

SimTest.add("gunart: icons fit the HUD's gun slot; shots for the four that fire one", function()
    for _, name in ipairs(GunArt.NAMES) do
        local icon = GunArt.icon(name)
        local w, h = icon:getSize()
        SimTest.expect(w <= HUD_SLOT_W and h <= HUD_ICON_MAX_H, name .. " icon fits the HUD: " .. w .. "x" .. h)
        SimTest.expect(w >= 24, name .. " icon big enough to make out")
        SimTest.expect(GunArt.icon(name) == icon, name .. " icon kept")
        local shot = GunArt.shot(name)
        local sw, sh = GunArt.sheet(name):getImage(1):getSize()
        SimTest.print(("GUNART %s sheet %dx%d icon %dx%d muzzle %d shot %s"):format(name, sw, sh, w, h,
            GunArt.MUZZLE[name], shot and table.concat({shot:getSize()}, "x") or "none"))
        if SHOT_NAMES[name] then
            SimTest.expect(shot ~= nil, name .. " has a shot")
            SimTest.expect(GunArt.shot(name) == shot, name .. " shot kept")
        else
            SimTest.expect(shot == nil, name .. " has no shot image")
        end
    end
    local function size(name) return GunArt.shot(name):getSize() end
    local w, h = size("BOOMERANG")
    SimTest.expect(w >= 14 and w <= 18 and h >= 14 and h <= 18, "boomerang about 16x16: " .. w .. "x" .. h)
    w, h = size("FROST")
    SimTest.expect(w >= 9 and w <= 12 and h >= 9 and h <= 12, "ice ball about 10x10: " .. w .. "x" .. h)
    w, h = size("TORPEDO")
    SimTest.expect(w >= 22 and w <= 26 and h >= 8 and h <= 11, "torpedo about 24x9: " .. w .. "x" .. h)
    w, h = size("MORTAR")
    SimTest.expect(w >= 9 and w <= 14 and h >= 11 and h <= 17, "jug about 10x12: " .. w .. "x" .. h)
end)

-- the contact sheet: for each gun, its 7 right-facing frames over the 7
-- left-facing ones, then the icon on a black HUD bar, the shot, and the
-- loaded frames turned as the game turns them (right at -30, left at 150
-- and 210 degrees: they should stay the right way up)
SimTest.add("gunart: contact sheet", function()
    if not (SimTest.outDir and playdate.simulator) then return end
    local cellW, cellH = 0, 0
    for _, name in ipairs(GunArt.NAMES) do
        local w, h = GunArt.sheet(name):getImage(1):getSize()
        cellW, cellH = math.max(cellW, w + 4), math.max(cellH, h + 4)
    end
    local rowH = cellH * 2 + 6
    local turnW = cellW + 8
    local W, H = cellW * 7 + 60 + 30 + turnW * 3 + 8, rowH * #GunArt.NAMES
    local img = gfx.image.new(W, H, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        for g, name in ipairs(GunArt.NAMES) do
            local sheet = GunArt.sheet(name)
            local y0 = (g - 1) * rowH
            gfx.drawLine(0, y0, W, y0)
            for i = 1, 7 do
                sheet:getImage(i):draw((i - 1) * cellW + 2, y0 + 3)
                sheet:getImage(i + 7):draw((i - 1) * cellW + 2, y0 + 3 + cellH)
            end
            -- the muzzle point on frame 1: a tick under it
            local w, h = sheet:getImage(1):getSize()
            local mx = 2 + w - GunArt.MUZZLE[name]
            gfx.setColor(gfx.kColorBlack)
            gfx.drawLine(mx, y0 + 3 + h, mx, y0 + 3 + h + 1)
            local x = cellW * 7 + 4
            gfx.fillRect(x, y0 + 4, 58, 16)
            gfx.setImageDrawMode(gfx.kDrawModeInverted)
            local icon = GunArt.icon(name)
            local iw, ih = icon:getSize()
            icon:draw(x + 2 + (54 - iw) // 2, y0 + 4 + (16 - ih) // 2 + 1)
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
            local shot = GunArt.shot(name)
            if shot then
                shot:draw(x + 62, y0 + 4)
                shot:rotatedImage(-40):draw(x + 62, y0 + 4 + cellH)
            end
            x += 92
            for j, t in ipairs({{1, -30}, {8, 150}, {8, 210}}) do
                local turned = sheet:getImage(t[1]):rotatedImage(t[2])
                local tw, th = turned:getSize()
                turned:draw(x + (j - 1) * turnW + (turnW - tw) // 2, y0 + rowH // 2 - th // 2)
            end
        end
    gfx.popContext()
    -- a grey (checkered) backdrop, to see the white rims against
    local backed = gfx.image.new(W, H, gfx.kColorWhite)
    gfx.pushContext(backed)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(0.5)
        gfx.fillRect(0, 0, W, H)
        img:draw(0, 0)
    gfx.popContext()
    playdate.simulator.writeToFile(backed:scaledImage(3), SimTest.outDir .. "/gunart_contact.png")
    playdate.simulator.writeToFile(img, SimTest.outDir .. "/gunart_contact_clear.png")
end)
