import 'crank'
import 'settings'
import 'effects'

local rand <const>, max <const> = math.random, math.max

-- How hard a hooked helicopter fights (Settings "tugStrength"):
--   reel        crank degrees reeled in (during slack) to drag it down
--   every       frames of slack between pulls (random in this range)
--   pull        frames each pull lasts
--   slip        reel progress lost per frame while it pulls
local STRENGTH <const> = {
    weak = {reel = 720, every = {80, 130}, pull = 20, slip = 0.002},
    normal = {reel = 1080, every = {55, 100}, pull = 28, slip = 0.003},
    strong = {reel = 1440, every = {40, 80}, pull = 36, slip = 0.004},
}
local SNAP_DEGREES <const> = 100     -- reeling this far in during a pull snaps the line
local LET_OUT_DEGREES <const> = 50   -- letting out this far during a pull eases it off completely
local PULL_STRAIN <const> = 0.012    -- tension a pull adds per frame on its own
local SLACK_EASE <const> = 0.04      -- tension lost per frame between pulls
local WARN_FRAMES <const> = 10       -- the meter blinks this long before a pull

-- Harpoon tug-of-war (Settings "tug"): a harpooned helicopter doesn't drop
-- straight away. It hangs on the line and now and then pulls back. Crank
-- forward (clockwise) between pulls to reel it down; during a pull, let
-- line out (crank backward) or the tension climbs and the line snaps. Reel
-- it all the way in and it crashes as a harpoon kill. With the crank
-- docked it drops right away, as before.
class("Tug").extends()

function Tug.enabled()
    return Settings.on("tug") and not Crank.docked
end

function Tug:init(spear, heli)
    Tug.super.init(self)
    self.spear, self.heli = spear, heli
    self.cfg = STRENGTH[Settings.get("tugStrength")]
    self.progress, self.tension = 0, 0
    self.pulling = false
    self.phaseLeft = rand(self.cfg.every[1], self.cfg.every[2])
    self.lineMeter = Meter("LINE")
    self.reelMeter = Meter("REEL")
    heli:hook(self)
    Popup(heli:centerX(), heli.y + heli.height, {"HOOKED! CRANK TO REEL"})
end

-- One frame of the fight. Returns "tugging", "won", "snapped" or "over"
-- (the helicopter went down some other way).
function Tug:update()
    local heli = self.heli
    if heli.phase == "crash" or heli.exploded then return "over" end
    if Crank.docked then return self:win() end

    local cfg = self.cfg
    local scale = enemyTimeScale()
    local turned = Crank.change
    self.phaseLeft -= scale
    if self.phaseLeft <= 0 then
        self.pulling = not self.pulling
        self.phaseLeft = self.pulling and cfg.pull or rand(cfg.every[1], cfg.every[2])
        if self.pulling then Popup(heli:centerX(), heli.y + heli.height, {"IT'S PULLING!"}) end
    end

    if self.pulling then
        self.progress = max(0, self.progress - cfg.slip * scale)
        self.tension += PULL_STRAIN * scale + max(turned, 0) / SNAP_DEGREES - max(-turned, 0) / LET_OUT_DEGREES
    else
        self.progress += max(turned, 0) / cfg.reel
        self.tension -= SLACK_EASE
    end
    self.tension = clamp(self.tension, 0, 1)

    if self.tension >= 1 then return self:snap() end
    if self.progress >= 1 then return self:win() end

    local p = Player.current.position
    local gx, gy = p.x, p.y - 10
    local warn = not self.pulling and self.phaseLeft < WARN_FRAMES
    self.lineMeter:show(gx, gy - 52, self.tension, self.pulling and self.tension > 0.6 or warn)
    self.reelMeter:show(gx, gy - 40, self.progress, false)
    return "tugging"
end

function Tug:win()
    self:finish()
    self.heli:unhook(false)
    self.heli:takeDown("harpoon")
    return "won"
end

function Tug:snap()
    self:finish()
    local mx, my = self.spear.gun:muzzle()
    Popup((mx + self.spear.x) / 2, (my + self.spear.y) / 2, {"SNAP!"})
    Effects.impact(self.spear.x, self.spear.y)
    self.heli:unhook(true)
    return "snapped"
end

-- takes the meters down
function Tug:finish()
    self.lineMeter:remove()
    self.reelMeter:remove()
end
