# Chopper Down

A side-scrolling arcade shooter for the [Playdate](https://play.date). You're on foot in the jungle; attack helicopters keep coming, each one tougher than the last. Shoot them down, grab the crates they drop, and see how many you can take out.

## Controls

| Input | Action |
| --- | --- |
| ← / → | Run |
| ↓ | Crouch (ducks under paratroopers' shots) |
| Ⓐ | Jump (hold for a higher jump; jump while running for a super jump) |
| Ⓑ | Fire (hold for automatic fire). Your gun auto-aims at the nearest enemy. |
| ↑ | Switch weapon |
| Crank | Aims the heavy weapons (rail, RPG, grenades, a-bomb, harpoon) with an aim line. For the rail gun and a-bomb: hold Ⓑ, crank to charge (up to 2x damage), release to fire. Crank while a helicopter is harpooned to reel it down faster. With the crank docked, everything auto-aims. |

The system menu has **sound** (off by default), **restart** and **mode** (normal or daily).

## How a run goes

- **Waves:** every 5 kills starts a new wave, with a banner, a health crate and a new sky (dusk, rain, then night with searchlights).
- **Helicopters** come as gunships or small, fast scouts, with different attack patterns that unlock wave by wave: hovering, strafing runs, bombers and snipers (watch for the dotted aim line). From wave 3 there are two at once. From wave 2, gunships drop paratroopers.
- **A boss** shows up every 10 waves. Destroy both gun pods to expose the rotor.
- **Scoring:** kills build a combo (up to x5), and getting hit resets it. Bonuses for fast, mid-air, harpoon and crash kills (a falling wreck hitting another helicopter).
- **Crates** sometimes land far away or on the bridge, vanish after 8 seconds, and helicopters will shoot them.
- **Wrecks** of downed gunships burn on the ground for a while. Crouch behind them for cover.
- **Rockets and the a-bomb** flatten plants and bridge rails.

## Between runs

The game-over screen shows how the run went, then the loadout for the next one:

- **Modifier:** Standard, Glass cannon (3x damage, half health), No crates (double score), Late start (wave 3, 1.5x score).
- **Starting weapon:** Machine gun, plus Uzis, Shotgun, Harpoon, RPG and Rail gun once unlocked.
- **Unlocks** come from all-time stats (e.g. "3 harpoon kills"). A-bomb crates are an unlock too.

**Daily challenge** (system menu, mode): everyone gets the same helicopters and crates for the day, with a fixed loadout and a separate best score.

## Crates

- **Weapons:** uzis, shotgun, grenade launcher, RPG, rail gun (stuns helicopters), a-bomb and harpoon. The harpoon drags a helicopter down in one hit. Picking up a weapon you already have adds ammo.
- **Power-ups:** health, shield, 3x damage, slow-mo (slows enemies) and infinite ammo. Timed power-ups count down in the HUD.

## Building

Requires the [Playdate SDK](https://play.date/dev/).

```sh
pdc src ChopperDown.pdx
open ChopperDown.pdx   # opens in the Playdate Simulator
```

Set `DEBUG = true` in `src/utils.lua` to turn on logging and the FPS counter.

## Tests

```sh
tests/run_all.sh          # unit tests (seconds), then the Simulator tests (~10 min)
tests/run_unit_tests.sh   # plain Lua 5.4, no Simulator
SIM_TEST_FILTER=boss tests/run_sim_tests.sh   # only Simulator tests whose name contains "boss"
tests/run_autoplay.sh [invincible] [allguns]   # watch a bot play forever
```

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
| `src/director.lua` | Waves, what spawns next, the sky |
| `src/score.lua` | Points, combo and bonuses |
| `src/progress.lua` | Stats between runs, unlocks, modifiers, daily seed |
| `src/rng.lua` | Seedable random numbers (daily challenge) |
| `src/crank.lua` | Crank input, read once per frame |
| `src/sky.lua` | Dusk, rain and night overlays |
| `src/effects.lua` | Impacts, blasts, smoke, pop-ups, banners, aim lines, shake |
| `src/helicopter/` | Helicopter kinds, attack patterns, bombs, crash, explosion, wrecks, pilot |
| `src/enemies/` | Paratroopers and the boss |
| `src/gun/` | Player gun and the helicopter's minigun |
| `src/ammo/` | Bullets, projectiles and the harpoon |
| `src/map/` | Tilemap, crates, toucans |
| `src/ui/` | HUD strip and the game-over/loadout screen |
