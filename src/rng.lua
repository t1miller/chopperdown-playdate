-- A small seedable random number generator (Park-Miller) for gameplay
-- decisions: which helicopters come next and what crates contain.
-- Visual effects use math.random instead, so sparks and smoke never shift
-- the gameplay sequence: the same seed always plays out the same way (the
-- daily challenge relies on this). Pure Lua, no Playdate APIs.

Rng = {}
Rng.__index = Rng

local MOD <const> = 2147483647
local MULT <const> = 48271

function Rng.new(seed)
    local r = setmetatable({}, Rng)
    r:seed(seed)
    return r
end

function Rng:seed(seed)
    self.state = (math.floor(seed) % (MOD - 1)) + 1   -- 1 .. MOD-1
end

function Rng:next()
    self.state = (self.state * MULT) % MOD
    return self.state
end

-- like math.random: () -> [0,1), (n) -> 1..n, (a, b) -> a..b
function Rng:random(a, b)
    local r = (self:next() - 1) / (MOD - 1)
    if not a then return r end
    if not b then a, b = 1, a end
    return a + math.floor(r * (b - a + 1))
end

function Rng:chance(p)
    return self:random() < p
end

function Rng:pick(list)
    return list[self:random(#list)]
end

-- The round's generators, one stream per kind of decision so that, for a
-- given seed, the helicopter sequence and the crate sequence each stay the
-- same however the player plays. Game reseeds them in newGame.
Rngs = {helis = Rng.new(1), crates = Rng.new(2)}

function seedRngs(seed)
    Rngs.helis:seed(seed)
    Rngs.crates:seed(seed * 7 + 13)
end
