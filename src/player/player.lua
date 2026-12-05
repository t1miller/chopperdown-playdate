import 'blood'
import 'perk_types'

local gfx <const> = playdate.graphics
local Point <const> = playdate.geometry.point
local min <const>, max <const>, abs <const>, floor <const> = math.min, math.max, math.abs, math.floor
local isPressed <const>, justPressed <const> = playdate.buttonIsPressed, playdate.buttonJustPressed
local kLeft <const>, kRight <const>, kDown <const>, kA <const> =
    playdate.kButtonLeft, playdate.kButtonRight, playdate.kButtonDown, playdate.kButtonA

-- physics (velocities in pixels/second, applied with a fixed step)
local DT <const> = 0.05
local MAX_VELOCITY <const> = 600
local GRAVITY_STEP <const> = 1680 * DT
local JUMP_VELOCITY <const> = 390
local SUPERJUMP_VELOCITY <const> = 440       -- jumping while running
local JUMP_HOLD_BOOST <const> = 45           -- upward push each frame A is held
local MAX_JUMP_VELOCITY <const> = 420
local MAX_FALL_VELOCITY <const> = 280
local GROUND_FRICTION <const> = 0.8
local RUN_VELOCITY <const> = 14
local AIR_RUN_VELOCITY <const> = 10
local SPEED_OF_RUNNING <const> = 50          -- above this, a jump becomes a super jump
local MAX_RUN_VELOCITY <const> = 120
local HEAD_BUMP_VELOCITY <const> = 100

-- sprite
local SPRITE_WIDTH <const> = 17
local STAND_HEIGHT <const> = 30
local CROUCH_HEIGHT <const> = 22
local MAX_HEALTH <const> = 100

-- frames in images/player
local STAND <const>, JUMP <const>, CROUCH <const> = 1, 5, 6   -- 2-4 are run frames

class("Player").extends(gfx.sprite)

function Player:init()
    Player.super.init(self)

    self.images = Assets.imagetable("images/player")
    self.tag = "player"
    self.position = Point.new(PLAYER_START_X, PLAYER_START_Y)
    self:setZIndex(Z.PLAYER)
    self:setCenter(0.5, 1)  -- position is the player's feet
    self:reset()
end

function Player:reset()
    self.position.x, self.position.y = PLAYER_START_X, PLAYER_START_Y
    self.vx, self.vy = 0, 0
    self.maxHealth = self.maxHealth or MAX_HEALTH
    self.health = self.maxHealth
    self.onGround = true
    self.crouching = nil       -- forces setCrouching to apply the collide rect
    self.facingLeft = false
    self.runFrame = 1
    self.shownFrame, self.shownFlip = nil, nil
    self:setCrouching(false)
    self:updateImage()
    self:moveTo(self.position.x, self.position.y)
    self:add()
end

function Player:collisionResponse(other)
    if other.tag == "wall" then
        return gfx.sprite.kCollisionTypeSlide
    end
    return gfx.sprite.kCollisionTypeOverlap
end

-- Called by Game each frame (not by the sprite system) so the gun can be
-- positioned after the player has moved, without lagging a frame behind.
function Player:step()
    self:handleInput()
    self:applyPhysics()
    self:moveAndCollide()
    self:updateImage()
end

function Player:handleInput()
    local left, right = isPressed(kLeft), isPressed(kRight)

    if isPressed(kDown) and self.onGround then
        self:setCrouching(true)
    else
        if self.onGround then
            self:setCrouching(false)
        end
        if left then
            self.facingLeft = true
            if self.onGround then
                self.vx = max(self.vx - RUN_VELOCITY, -MAX_VELOCITY)
            else
                self.vx -= AIR_RUN_VELOCITY   -- slower steering in the air
            end
        elseif right then
            self.facingLeft = false
            if self.onGround then
                self.vx = min(self.vx + RUN_VELOCITY, MAX_VELOCITY)
            else
                self.vx += AIR_RUN_VELOCITY
            end
        end
    end

    if self.onGround and (self.crouching or not (left or right)) then
        self.vx *= GROUND_FRICTION
    end

    if justPressed(kA) then
        if self.onGround then
            self.vy = abs(self.vx) > SPEED_OF_RUNNING and -SUPERJUMP_VELOCITY or -JUMP_VELOCITY
        end
    elseif isPressed(kA) then
        self.vy -= JUMP_HOLD_BOOST   -- holding A makes the jump floatier
    end
end

function Player:applyPhysics()
    self.vy += GRAVITY_STEP
    self.vx = clamp(self.vx, -MAX_RUN_VELOCITY, MAX_RUN_VELOCITY)
    self.vy = clamp(self.vy, -MAX_JUMP_VELOCITY, MAX_FALL_VELOCITY)

    -- advance the run animation faster when moving quickly
    local speed = abs(self.vx)
    if speed < 10 then
        self.vx = 0
        self.runFrame = 1
    else
        self.runFrame += speed < 140 and 0.5 or 1
        if self.runFrame > 3.5 then self.runFrame = 1 end
    end

    local pos = self.position
    pos.x += self.vx * DT
    pos.y += self.vy * DT

    if pos.x < PLAYER_MIN_X then
        pos.x, self.vx = PLAYER_MIN_X, 0
    elseif pos.x > PLAYER_MAX_X then
        pos.x, self.vx = PLAYER_MAX_X, 0
    end
end

function Player:moveAndCollide()
    local pos = self.position
    local collisions, count
    pos.x, pos.y, collisions, count = self:moveWithCollisions(pos.x, pos.y)

    self.onGround = false
    for i = 1, count do
        local c = collisions[i]
        local other = c.other
        if other.tag == "wall" then
            if c.normal.y < 0 then          -- feet hit the ground
                self.vy = 0
                self.onGround = true
            elseif c.normal.y > 0 then      -- head hit a ceiling
                self.vy = HEAD_BUMP_VELOCITY
            end
            if c.normal.x ~= 0 then         -- ran into a wall
                self.vx = 0
            end
        elseif other.tag == "crate" and self.onPickup then
            self.onPickup(other)
        end
    end
end

-- only calls setImage when the frame actually changes
function Player:updateImage()
    local frame
    if self.crouching then
        frame = CROUCH
    elseif not self.onGround then
        frame = JUMP
    elseif self.vx == 0 then
        frame = STAND
    else
        frame = floor(self.runFrame + 1)
    end

    local flip = self.facingLeft and gfx.kImageFlippedX or gfx.kImageUnflipped
    if frame ~= self.shownFrame or flip ~= self.shownFlip then
        self.shownFrame, self.shownFlip = frame, flip
        self:setImage(self.images:getImage(frame), flip)
    end
end

function Player:setCrouching(crouching)
    if crouching == self.crouching then return end
    self.crouching = crouching
    local height = crouching and CROUCH_HEIGHT or STAND_HEIGHT
    self:setCollideRect(0, STAND_HEIGHT - height, SPRITE_WIDTH, height)
end

-- Called by enemy bullets and bombs (bullets always stop on the player).
-- With the shield perk active the hit does no damage.
function Player:hit(bullet)
    if PERKS.INVINCIBLE:isActive() then
        return
    end
    Blood(self.position.x, self.position.y)
    Sfx.playerHurt()
    self.health = max(0, self.health - bullet.ammo.damage)
    if self.onHurt then self.onHurt() end
end

function Player:heal(amount)
    self.health = min(self.health + amount, self.maxHealth)
end

-- glass cannon: less health for the whole run
function Player:setMaxHealth(n)
    self.maxHealth = n
    self.health = n
end

function Player:getHealth()
    return self.health
end

function Player:isDead()
    return self.health <= 0
end
