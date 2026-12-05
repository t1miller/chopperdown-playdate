import 'player/blood'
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
local JUMP_HOLD_BOOST <const> = 60           -- upward push each frame A is held while rising
local JUMP_HOLD_FRAMES <const> = 14          -- ...for at most this long (full jump ~ the old height)
local JUMP_CUT_VELOCITY <const> = 300        -- letting go of A early caps the rise (short hop)
local MAX_JUMP_VELOCITY <const> = 420
local MAX_FALL_VELOCITY <const> = 320
local FALL_GRAVITY <const> = 1.25            -- falling is a bit heavier than rising: snappier
local APEX_GRAVITY <const> = 0.6             -- ...and a little hang time at the top
local APEX_SPEED <const> = 60
local COYOTE_FRAMES <const> = 5              -- can still jump just after running off a ledge
local JUMP_BUFFER_FRAMES <const> = 6         -- a jump pressed just before landing still happens
local GROUND_FRICTION <const> = 0.75
local AIR_DRAG <const> = 0.97                -- stop drifting sideways in the air when not steering
local TURN_SKID <const> = 0.5                -- reversing on the ground: shed speed fast
local RUN_VELOCITY <const> = 14
local AIR_RUN_VELOCITY <const> = 12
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

-- ------------------------------------------------------- battle damage

local STAGES <const> = 5   -- 1 = fresh, 5 = barely standing

-- where the helmet is in a frame: top row and left/right edge, found from
-- the pixels so the damage lines up in every pose (crouching sits lower)
local function helmetBox(img)
    local w, h = img:getSize()
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            if img:sample(x, y) ~= gfx.kColorClear then
                local left, right = w, 0
                for yy = y, math.min(y + 6, h - 1) do
                    for xx = 0, w - 1 do
                        if img:sample(xx, yy) ~= gfx.kColorClear then
                            left, right = min(left, xx), max(right, xx)
                        end
                    end
                end
                return y, left, right
            end
        end
    end
    return 0, 0, w - 1
end

-- A copy of one player frame, roughed up for health stage `stage`.
local function damagedFrame(src, stage)
    local w, h = src:getSize()
    local img = gfx.image.new(w, h, gfx.kColorClear)
    local top, left, right = helmetBox(src)
    local hw = right - left
    local function px(fx, dy) return floor(left + hw * fx), top + dy end
    gfx.pushContext(img)
        src:draw(0, 0)
        gfx.setColor(gfx.kColorBlack)
        if stage >= 2 then
            -- a zig-zag crack down the helmet, and a dirt smudge
            local x, y = px(0.65, 1)
            for i = 0, 4 do gfx.drawPixel(x + i % 2, y + i) end
            for _, p in ipairs({{0.2, 4}, {0.27, 6}, {0.13, 7}, {0.33, 3}}) do gfx.drawPixel(px(p[1], p[2])) end
        end
        if stage >= 3 then
            -- a second crack, a dirty cheek, a torn shirt
            local x, y = px(0.3, 2)
            for i = 0, 3 do gfx.drawPixel(x - i % 2, y + i) end
            gfx.drawPixel(px(0.17, 12))
            gfx.drawPixel(px(0.2, 13))
            gfx.setColor(gfx.kColorWhite)
            local tx, ty = px(0.55, 18)
            gfx.fillRect(tx, ty, 2, 1)
            gfx.drawPixel(px(0.3, 21))
            gfx.setColor(gfx.kColorBlack)
        end
        if stage >= 4 then
            -- a black eye, and a chunk knocked out of the helmet
            local ex, ey = px(0.55, 10)
            gfx.fillRect(ex, ey, 4, 3)
            gfx.setColor(gfx.kColorClear)
            gfx.fillRect(right - 2, top + 1, 3, 2)
            gfx.setColor(gfx.kColorBlack)
            gfx.drawLine(right - 3, top + 3, right, top + 3)
            gfx.drawPixel(right - 3, top + 2)
        end
        if stage >= 5 then
            -- a bandage strapped across the battered helmet, another chunk gone
            local x1, y1 = px(0.1, 7)
            local x2, y2 = px(0.9, 3)
            gfx.setLineWidth(3)
            gfx.drawLine(x1, y1, x2, y2)
            gfx.setColor(gfx.kColorWhite)
            gfx.setLineWidth(1)
            gfx.drawLine(x1, y1, x2, y2)
            gfx.setColor(gfx.kColorBlack)
            gfx.drawPixel(floor((x1 + x2) / 2), floor((y1 + y2) / 2))   -- tape stitch
            gfx.setColor(gfx.kColorClear)
            gfx.fillRect(left, top + 2, 2, 2)
            gfx.setColor(gfx.kColorWhite)
            gfx.drawPixel(px(0.7, 23))   -- more tears
            gfx.drawPixel(px(0.2, 19))
        end
    gfx.popContext()
    return img
end

-- One imagetable per health stage, built once from the base frames.
local function buildStages(base)
    local stages = {base}
    for stage = 2, STAGES do
        local t = gfx.imagetable.new(#base)
        for i = 1, #base do
            t:setImage(i, damagedFrame(base[i], stage))
        end
        stages[stage] = t
    end
    return stages
end

local STAGE_IMAGES <const> = buildStages(Assets.imagetable("images/player"))

class("Player").extends(gfx.sprite)

Player.STAGES = STAGES
Player.STAGE_IMAGES = STAGE_IMAGES

-- 1 (healthy) .. 5 (badly hurt): each fifth of health lost looks worse
function Player:damageStage()
    local lost = 1 - max(self.health, 0) / self.maxHealth
    return clamp(floor(lost * STAGES) + 1, 1, STAGES)
end

function Player:init()
    Player.super.init(self)

    self.tag = "player"
    self.position = Point.new(PLAYER_START_X, PLAYER_START_Y)
    ---@type fun(crate: Crate)? set by Game: what picking up a crate does
    self.onPickup = nil
    ---@type fun()? set by Game: getting hurt resets the combo
    self.onHurt = nil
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
    self.coyote, self.jumpBuffer = 0, 0
    self.jumping, self.holdFrames = false, 0   -- in a jump that A can still extend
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
                if self.vx > 0 then self.vx *= TURN_SKID end
                self.vx = max(self.vx - RUN_VELOCITY, -MAX_VELOCITY)
            else
                self.vx -= AIR_RUN_VELOCITY   -- slower steering in the air
            end
        elseif right then
            self.facingLeft = false
            if self.onGround then
                if self.vx < 0 then self.vx *= TURN_SKID end
                self.vx = min(self.vx + RUN_VELOCITY, MAX_VELOCITY)
            else
                self.vx += AIR_RUN_VELOCITY
            end
        end
    end

    if self.onGround and (self.crouching or not (left or right)) then
        self.vx *= GROUND_FRICTION
    elseif not self.onGround and not (left or right) then
        self.vx *= AIR_DRAG
    end

    -- jumping: buffered presses, coyote time, and a height you control
    if justPressed(kA) then
        self.jumpBuffer = JUMP_BUFFER_FRAMES
    elseif self.jumpBuffer > 0 then
        self.jumpBuffer -= 1
    end
    if self.jumpBuffer > 0 and (self.onGround or self.coyote > 0) then
        self.vy = abs(self.vx) > SPEED_OF_RUNNING and -SUPERJUMP_VELOCITY or -JUMP_VELOCITY
        self.jumpBuffer, self.coyote = 0, 0
        self.jumping, self.holdFrames = true, 0
        self.onGround = false
    elseif self.jumping then
        if isPressed(kA) and self.vy < 0 and self.holdFrames < JUMP_HOLD_FRAMES then
            self.vy -= JUMP_HOLD_BOOST       -- holding A carries the jump higher
            self.holdFrames += 1
        elseif not isPressed(kA) or self.vy >= 0 then
            if self.vy < -JUMP_CUT_VELOCITY then self.vy = -JUMP_CUT_VELOCITY end   -- let go early: a short hop
            self.jumping = false
        end
    end
end

function Player:applyPhysics()
    local gravity = GRAVITY_STEP
    if self.vy > 0 then
        gravity *= FALL_GRAVITY
    end
    if self.jumping and abs(self.vy) < APEX_SPEED then
        gravity *= APEX_GRAVITY
    end
    self.vy += gravity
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
            self.onPickup(other --[[@as Crate]])
        end
    end
    if self.onGround then
        self.coyote = COYOTE_FRAMES
    elseif self.coyote > 0 then
        self.coyote -= 1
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
    local stage = self:damageStage()
    if frame ~= self.shownFrame or flip ~= self.shownFlip or stage ~= self.shownStage then
        self.shownFrame, self.shownFlip, self.shownStage = frame, flip, stage
        self:setImage(assert(STAGE_IMAGES[stage]:getImage(frame)), flip)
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
    if PERKS.INVINCIBLE:isActive() or (Debug and Debug.godMode) then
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
