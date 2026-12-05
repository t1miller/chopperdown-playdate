-- The crank, read once per frame and shared. playdate.getCrankChange()
-- returns the change since the *last call*, so if two things called it each
-- would only see part of the movement. Game calls Crank.update() at the
-- start of every frame; everything else reads the fields.
--
-- Tests can set Crank.override = {docked = false, position = 90, change = 30}.

Crank = {
    docked = true,
    position = 0,     -- degrees, 0 = pointing up, clockwise
    change = 0,       -- degrees turned this frame (+ clockwise)
    override = nil,
}

function Crank.update()
    local o = Crank.override
    if o then
        Crank.docked, Crank.position, Crank.change = o.docked, o.position or 0, o.change or 0
        return
    end
    Crank.docked = playdate.isCrankDocked() or (Debug and Debug.crankDocked) or false
    Crank.position = playdate.getCrankPosition()
    local change = playdate.getCrankChange()   -- always read, so it doesn't pile up
    Crank.change = Crank.docked and 0 or change
end

-- Crank angle -> screen aim angle: crank up = aim up, crank forward (the
-- way it naturally turns from up) = aim right, crank down = aim down.
function Crank.aimAngle()
    return (Crank.position - 90) % 360
end
