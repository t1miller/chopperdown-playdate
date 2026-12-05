---@meta
-- Type declarations for LuaLS (tests/run_typecheck.sh). Never loaded by the
-- game: pdc only builds src/. Only things no class owns live here; class
-- fields are declared in each class's init.

---@class _Sprite
---@field tag string? what kind of thing it is: "wall", "player", "helicopter", ...

---@class DebrisPiece : _Sprite  a tile of an exploding helicopter
---@field vx number
---@field vy number

---@class Hittable : _Sprite  anything the player's shots can damage
---@field hit fun(self: Hittable, shot: table): boolean

---@class SpriteLineHit  one result of sprite.querySpriteInfoAlongLine
---@field sprite _Sprite
---@field entryPoint _Point
---@field exitPoint _Point
---@field ti1 number  how far along the line it's entered (0..1)
---@field ti2 number
