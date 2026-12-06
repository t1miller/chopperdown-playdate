import 'crank'
import 'settings'
import 'effects'

local gfx <const> = playdate.graphics
local abs <const>, max <const>, floor <const>, rand <const> = math.abs, math.max, math.floor, math.random

local REACH <const> = 45              -- how close to stand to wind it
local WIND_SPEED <const> = 8          -- crank faster than this (deg/frame) to keep it wailing
local UNWIND <const> = 2              -- falling short drains the wind-up this many times faster
local SOUND_EVERY <const> = 3         -- frames between wail notes
local POST_FRAMES <const> = 40 * 30   -- unused, it's gone after this long
local STRIKE_DAMAGE <const> = 150     -- enough to drop any gunship
local JET_SPEED <const> = 9
local BOMB_SPACING <const> = 45
local GRAVITY <const> = 0.6           -- the post dropping to the ground

-- ----------------------------------------------------------- crate art

-- the siren crate has no image files: drawn here, a horn on the box
local function hornIcon(cx, cy)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillPolygon(cx - 6, cy - 3, cx + 2, cy - 7, cx + 2, cy + 7, cx - 6, cy + 3)
    gfx.fillRect(cx - 9, cy - 2, 4, 4)
    gfx.setLineWidth(1)
    gfx.drawArc(cx + 3, cy, 6, 45, 135)
    gfx.drawArc(cx + 3, cy, 9, 45, 135)
end

local function crateBox(img, x, y)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(x, y, 30, 30)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawRect(x + 1, y + 1, 28, 28)
        hornIcon(x + 14, y + 15)
    gfx.popContext()
end

local function landedImage()
    local img = gfx.image.new(30, 30, gfx.kColorClear)
    crateBox(img, 0, 0)
    return img
end

-- same layout as the other parachute images: 93 x 129, crate at the bottom
local function parachuteImage()
    local img = gfx.image.new(93, 129, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(1)
        gfx.fillEllipseInRect(6, 2, 81, 60)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillEllipseInRect(8, 4, 77, 56)
        gfx.setColor(gfx.kColorBlack)
        ditherBlack(0.5)
        gfx.fillEllipseInRect(30, 4, 33, 56)                -- a dark panel down the middle
        gfx.setColor(gfx.kColorClear)
        gfx.fillRect(0, 33, 93, 40)                          -- flat bottom edge of the canopy
        gfx.setColor(gfx.kColorBlack)
        gfx.drawLine(7, 32, 86, 32)
        for _, x in ipairs({7, 30, 63, 86}) do
            gfx.drawLine(x, 32, x < 46 and 33 or 60, 99)     -- shroud lines
        end
    gfx.popContext()
    crateBox(img, 32, 99)
    return img
end

local IMAGES = nil

-- {item, parachuteImage, crateImage} for map/crate.lua
function Siren_crateKind()
    IMAGES = IMAGES or {parachute = parachuteImage(), crate = landedImage()}
    return {item = "SIREN", parachuteImage = IMAGES.parachute, crateImage = IMAGES.crate}
end

-- ----------------------------------------------------------- siren post

-- An air-raid siren on a pole (Settings "siren"), planted where the player
-- picked up its crate. Grabbed in mid-air (the crate still on its chute),
-- it drops to the ground first, so it's in reach. Stand by it and crank
-- steadily: it wails, rising with your speed, and after
-- Settings.sirenSeconds of wailing it calls in an airstrike that hits
-- everything on screen. One use.
class("SirenPost").extends(gfx.sprite)

-- the ground under (x, y): straight down, or the nearest ground beside it
-- (over the river, say)
local function groundUnder(x, y)
    local from = math.max(y - 4, 0)
    for _, dx in ipairs({0, -20, 20, -40, 40, -60, 60, -80, 80, -120, 120, -160, 160}) do
        local nx = clamp(x + dx, TILE_SIZE, WORLD_MAX_X - TILE_SIZE)
        local top = Map.floorBelow(nx, from)
        if top then return nx, top end
    end
    return x, y
end

-- (x, y): where the player was (feet). onStrike(): calls the airstrike in
-- (Game supplies it)
function SirenPost:init(x, y, onStrike)
    SirenPost.super.init(self)
    self.tag = "siren"
    self.clearsOnLevelChange = true
    self.onStrike = onStrike
    self.wound = 0          -- seconds of wailing so far
    self.spin = 0
    self.angle = 0
    self.lifeLeft = POST_FRAMES
    self.frame = 0
    self:setSize(24, 44)
    self:setCenter(0.5, 1)
    self:setZIndex(Z.CRATE)
    local gx, groundY = groundUnder(x, y)
    self.groundY, self.vy = groundY, 0
    self.falling = groundY > y + 1 or gx ~= x
    self:moveTo(gx, self.falling and y or groundY)
    self:add()
    self.meter = Meter("SIREN")
    self.meter:hide()
    if not self.falling then self:landed() end
end

-- on the ground: ready to crank
function SirenPost:landed()
    self.falling = false
    self:moveTo(self.x, self.groundY)
    Popup(self.x, self.groundY - 60, {"CRANK THE SIREN!"})
end

function SirenPost:update()
    self.frame += 1
    if self.falling then
        self.vy += GRAVITY
        if self.y + self.vy >= self.groundY then
            self:landed()
            Effects.impact(self.x, self.groundY - 2)
        else
            self:moveBy(0, self.vy)
        end
        return
    end
    self.lifeLeft -= 1
    if self.lifeLeft <= 0 then self:destroy() return end
    local player = Player.current
    local near = player and not Crank.docked and abs(player.position.x - self.x) < REACH
        and abs(player.position.y - self.y) < 40
    local turned = near and abs(Crank.change) or 0
    self.spin = self.spin * 0.8 + turned * 0.2
    self.angle = (self.angle + self.spin) % 360

    if self.spin > 1 and self.frame % SOUND_EVERY == 0 then
        Sfx.siren(self.spin)
    end
    if self.spin >= WIND_SPEED then
        self.wound += 1 / 30
    else
        self.wound = max(0, self.wound - UNWIND / 30)
    end
    local needed = Settings.get("sirenSeconds")
    if near or self.wound > 0 then
        self.meter:show(self.x, self.y - self.height - 10, self.wound / needed, false)
    else
        self.meter:hide()
    end
    if self.wound >= needed then
        Popup(self.x, self.y - 70, {"AIR STRIKE INBOUND!"})
        if self.onStrike then self.onStrike() end
        self:destroy()
        return
    end
    self:markDirty()
end

function SirenPost:draw()
    local w, h = self.width, self.height
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(w / 2 - 1, 14, 3, h - 14)          -- pole
    gfx.fillRect(w / 2 - 5, h - 3, 11, 3)            -- base
    -- the rotor housing: a drum whose slots turn with the crank
    gfx.fillRoundRect(2, 2, w - 4, 13, 3)
    gfx.setColor(gfx.kColorWhite)
    for i = 0, 2 do
        local x = 4 + floor(((self.angle / 360) * (w - 8) + i * (w - 8) / 3) % (w - 8))
        gfx.fillRect(x, 5, 2, 7)
    end
end

function SirenPost:destroy()
    self.meter:remove()
    self:remove()
end

-- -------------------------------------------------------------- airstrike

local function jetImage()
    local img = gfx.image.new(40, 14, gfx.kColorClear)
    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillPolygon(0, 6, 30, 4, 40, 7, 30, 10, 0, 9)   -- fuselage, nose right
        gfx.fillPolygon(12, 7, 22, 7, 14, 14, 8, 14)        -- wing
        gfx.fillPolygon(0, 6, 6, 6, 3, 0, 0, 0)             -- tail fin
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(28, 6, 4, 2)                           -- canopy
    gfx.popContext()
    return img
end

-- A jet screams across the screen; everything under its path gets bombed.
-- game: the Game (for its helicopters, soldiers, jeeps and camera).
class("Airstrike").extends(gfx.sprite)

function Airstrike:init(game)
    Airstrike.super.init(self, jetImage())
    self.game = game
    local left = game.cameraX or 0
    self.endX = left + DISPLAY_WIDTH + 40
    self.nextBombX = left + 10
    self.hit = {}
    self:setZIndex(Z.EFFECT)
    self:moveTo(left - 40, 18)
    self:add()
    Sfx.jet()
end

-- bomb everything with its x in [x1, x2)
function Airstrike:bombStrip(x1, x2)
    local shot = {ammo = {damage = STRIKE_DAMAGE}, lit = true}
    local function inStrip(x) return x >= x1 and x < x2 end
    local g = self.game
    for _, heli in ipairs(g.helicopters) do
        if not self.hit[heli] and not heli.exploded and heli.phase ~= "crash" and inStrip(heli:centerX()) then
            self.hit[heli] = true
            if heli.kind == "boss" then
                local boss = heli --[[@as Boss]]
                for _, part in ipairs(boss.parts) do
                    if part:isAlive() and not part.shielded then boss:hitPart(part, shot) end
                end
            else
                (heli --[[@as Helicopter]]):hit(shot)
            end
            Effects.blast(heli:centerX(), heli.y + heli.height / 2, 24)
        end
    end
    for _, list in ipairs({g.soldiers, g.jeeps}) do
        for _, s in ipairs(list) do
            if not self.hit[s] and s:isAlive() and inStrip(s.x) then
                self.hit[s] = true
                s:hit(shot)
            end
        end
    end
    -- for show: bombs walking along the ground
    local gx = x1 + rand(0, BOMB_SPACING)
    local groundY = Map.floorBelow(gx, 100)
    if groundY then Effects.blast(gx, groundY - 4, 18) end
end

function Airstrike:update()
    local x0 = self.x
    self:moveBy(JET_SPEED, 0)
    if self.x >= self.nextBombX then
        self:bombStrip(self.nextBombX - BOMB_SPACING, self.nextBombX)
        self.nextBombX += BOMB_SPACING
        Sfx.smallBlast()
        Effects.shake(4, 3)
    end
    if x0 > self.endX then self:remove() end
end
