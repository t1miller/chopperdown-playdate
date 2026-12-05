# Chopper Down

A side-scrolling arcade shooter for the [Playdate](https://play.date). You're on foot in the jungle; attack helicopters keep coming, each one tougher than the last. Shoot them down, grab the crates they drop, and see how many you can take out.

## Controls

| Button | Action |
| --- | --- |
| ← / → | Run |
| ↓ | Crouch |
| Ⓐ | Jump (hold for a higher jump; jump while running for a super jump) |
| Ⓑ | Fire (hold for automatic fire). Your gun aims itself. |
| ↑ | Switch weapon |

The system menu has **sound** on/off and **restart**.

## Crates

Every helicopter you bring down drops a crate:

- **Weapons:** uzis, shotgun, grenade launcher, RPG, rail gun, a-bomb and harpoon. The harpoon hooks the helicopter and drags it out of the sky in one hit. Picking up a weapon you already have adds ammo.
- **Power-ups:** health, 3x damage, slow-mo (slows enemy bullets) and infinite ammo. Timed power-ups show a countdown in the HUD.

## Building

Requires the [Playdate SDK](https://play.date/dev/).

```sh
pdc src ChopperDown.pdx
open ChopperDown.pdx   # opens in the Playdate Simulator
```

Set `DEBUG = true` in `src/utils.lua` to turn on logging and the FPS counter.

## Code layout

| Path | What's there |
| --- | --- |
| `src/main.lua` | Entry point and frame loop |
| `src/game.lua` | One round of play: spawning, scoring, game over |
| `src/constants.lua` | Screen, map, and z-order constants |
| `src/utils.lua` | Logging, math helpers, image cache |
| `src/save.lua` | High score and settings (datastore) |
| `src/sfx.lua` | Synthesized sound effects (no audio files) |
| `src/gun_ammo_types.lua` | Weapon and ammo definitions |
| `src/perk_types.lua` | Timed power-ups |
| `src/player/` | Player movement and physics |
| `src/helicopter/` | Helicopter flight, crash and explosion |
| `src/gun/` | Player gun and the helicopter's minigun |
| `src/ammo/` | Bullets, projectiles and the harpoon |
| `src/map/` | Tilemap, crates, toucans |
| `src/ui/` | HUD and dialog |
