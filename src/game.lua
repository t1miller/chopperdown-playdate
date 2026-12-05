import 'player/player'
import 'map/map'
import 'map/crate'
import 'helicopter/helicopter'
import 'inventory'
import 'gun/animatedgun'
import 'ui/hud'
import 'ui/dialog'

local gfx <const> = playdate.graphics
local floor <const> = math.floor
local isPressed <const>, justPressed <const> = playdate.buttonIsPressed, playdate.buttonJustPressed

-- Owns one round of play and wires the pieces together. Not a sprite:
-- main.lua calls update() once per frame before the sprites update.
class("Game").extends()

function Game:init()
    Game.super.init(self)

    self.gameOverDialog = Dialog(200, 120, 260, 150, "Game Over", "Ⓐ New Game")
    self.gameOverDialog:setButtonCallbacks(function()
        self:newGame()
    end)

    self:setupSystemMenu()
    self:newGame()
end

function Game:setupSystemMenu()
    local menu = playdate.getSystemMenu()
    Sfx.setEnabled(Save.get("soundEnabled"))
    menu:addCheckmarkMenuItem("sound", Save.get("soundEnabled"), function(enabled)
        Save.set("soundEnabled", enabled)
        Sfx.setEnabled(enabled)
    end)
    menu:addMenuItem("restart", function()
        self:newGame()
    end)
end

-- Clears everything from the previous round and starts fresh.
function Game:newGame()
    self.gameOverDialog:dismiss()

    -- timers belong to sprites that are about to be removed
    for _, t in ipairs(table.shallowcopy(playdate.timer.allTimers())) do t:remove() end
    for _, t in ipairs(table.shallowcopy(playdate.frameTimer.allTimers())) do t:remove() end
    gfx.sprite.removeAll()
    resetPerks()
    Effects.stopShake()

    self.playing = true
    self.helisDestroyed = 0
    self.cameraX = nil

    self.map = Map()
    self.hud = Hud()
    self.inventory = Inventory()
    self.player = Player()
    self.player.onPickup = function(crate)
        self.inventory:addItem(crate.itemName, self.player)
        Sfx.pickup()
        crate:pickUp()
    end
    self.gun = nil
    self:equipCurrentGun()
    self.helicopter = Helicopter(self.player.position.x, self.player.position.y, 0)
end

function Game:equipCurrentGun()
    if self.gun then
        self.gun:remove()
    end
    self.gun = AnimatedGun(self.inventory:getCurrentGun())
    self.gun:setOutOfAmmoCallback(function()
        -- swap on the next frame, not in the middle of the sprite update
        self.outOfAmmo = true
    end)
end

function Game:update()
    if not self.playing then return end

    self:updateGun()

    local player, heli = self.player, self.helicopter
    player:step()
    local px, py = player.position.x, player.position.y
    heli:setTarget(px, py)
    self.gun:track(px, py, heli.x, heli.y)

    if heli.exploded then
        self:onHelicopterDestroyed()
    end

    self:updateCamera(px)
    self.hud:show(self.helisDestroyed, player:getHealth(), self.gun.gun, self.gun:getReloadProgress())

    if player:isDead() then
        self:gameOver()
    end
end

function Game:updateGun()
    if self.outOfAmmo then
        self.outOfAmmo = false
        self.inventory:removeCurrentGun()
    end
    if justPressed(playdate.kButtonUp) then
        self.inventory:nextGun()
    end
    if self.inventory:getCurrentGun() ~= self.gun.gun then
        self:equipCurrentGun()
    end
    self.gun:setTriggerHeld(isPressed(playdate.kButtonB))
end

function Game:onHelicopterDestroyed()
    local heli = self.helicopter
    self.helisDestroyed += 1
    Crate(heli.x + HELICOPTER_WIDTH / 2)
    self.helicopter = Helicopter(self.player.position.x, self.player.position.y, self.helisDestroyed)
end

function Game:gameOver()
    self.playing = false
    self.helicopter:destroy()
    self.gun:remove()
    self.player:remove()
    Sfx.gameOver()

    local best = Save.get("highScore")
    local summary = "Helicopters destroyed: " .. self.helisDestroyed
    if Save.submitScore(self.helisDestroyed) then
        summary = summary .. "\nNew best!"
    else
        summary = summary .. "\nBest: " .. best
    end
    self.gameOverDialog:setDescription(summary)
    self.gameOverDialog:show()
end

-- scrolls horizontally to keep the player a little left of center
function Game:updateCamera(playerX)
    local x = floor(clamp(playerX - DISPLAY_WIDTH_HALF + 60, CAMERA_MIN_X, CAMERA_MAX_X))
    if x ~= self.cameraX then
        self.cameraX = x
        gfx.setDrawOffset(-x, 0)
        gfx.sprite.addDirtyRect(x, 0, DISPLAY_WIDTH, DISPLAY_HEIGHT)
    end
end
