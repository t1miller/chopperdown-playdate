local gfx <const> = playdate.graphics

local TITLE_FONT <const> = gfx.font.new("fonts/Roobert-24-Medium")
local BODY_FONT <const> = gfx.font.new("fonts/Roobert-11-Medium")
local BUTTON_FONT <const> = gfx.font.new("fonts/Roobert-11-Bold")

-- A black modal box (title, description, button hint) centered at (x, y).
-- While showing it takes over the A and B buttons.
class("Dialog").extends(gfx.sprite)

function Dialog:init(x, y, width, height, title, buttonText)
    Dialog.super.init(self)

    self.title = title
    self.description = ""
    self.buttonText = buttonText
    self.showing = false
    self.inputHandler = {}

    self:setIgnoresDrawOffset(true)
    self:setSize(width, height)
    self:setZIndex(Z.DIALOG)
    self:moveTo(x, y)
end

function Dialog:setButtonCallbacks(onA, onB)
    self.inputHandler = {
        AButtonDown = onA or function() end,
        BButtonDown = onB or function() end,
    }
end

function Dialog:setDescription(description)
    self.description = description
    self:markDirty()
end

function Dialog:draw()
    local w, h = self.width, self.height
    gfx.pushContext()

    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, w, h)
    gfx.setLineWidth(4)
    gfx.setColor(gfx.kColorWhite)
    gfx.drawRect(0, 0, w, h)

    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.setFont(TITLE_FONT)
    gfx.drawTextAligned(self.title, w / 2, 10, kTextAlignment.center)
    gfx.setFont(BODY_FONT)
    gfx.drawTextAligned(self.description, w / 2, 52, kTextAlignment.center)
    gfx.setFont(BUTTON_FONT)
    gfx.drawTextAligned(self.buttonText, w / 2, h - 32, kTextAlignment.center)
    gfx.popContext()
end

function Dialog:show()
    if self.showing then return end
    self.showing = true
    self:add()
    playdate.inputHandlers.push(self.inputHandler)
end

function Dialog:isShowing()
    return self.showing
end

function Dialog:dismiss()
    if not self.showing then return end
    self.showing = false
    self:remove()
    playdate.inputHandlers.pop()
end
