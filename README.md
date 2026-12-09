# Chopper Down 

**Heavily Inspired by Heli Attack 2 on miniclip.com**

![A tour of the game: every map, the bosses, a hijacked jeep, map weapons and the creatures' band](docs/media/showcase.gif)

A side-scrolling arcade shooter for the [Playdate](https://play.date). You're on foot (in the jungle, a snowfield, on a coral reef, in the dragons' Ember Crags, in the Bayou, on the Cloud Isles and on the moon); attack helicopters keep coming, each one tougher than the last. Shoot them down, grab the crates they drop, and see how many you can take out.

## Controls

| Input | Action |
| --- | --- |
| ← / → | Run |
| ↓ | Crouch (ducks under paratroopers' shots). Works in mid-air too. Hold ↓ and press ←/→ to army crawl. |
| Ⓐ | Jump (hold for a higher jump; jump while running for a super jump) |
| Ⓑ | Fire (hold for automatic fire). Your gun auto-aims, leading moving targets. |
| ↑ | Switch weapon |
| Crank | Optional experiments (debug panel CRANK tab): digging in, the machine gun's gatling, steering crate chutes, the air-raid siren. Every gun auto-aims either way. |

The system menu has **sound** (off, music or all; music only by default), **debug** and **mode** (normal or daily).

### Performance logger

`src/perf.lua` times every frame, part by part (the gun, the player, helicopters, enemies and aim, the sky, the camera, the band, the HUD, sprite updates and drawing, timers). A frame that takes over its 33 ms budget (30 fps), or comes more than 40 ms after the last, is logged with what took the time, how many sprites of each kind were about, the memory and allocation, the level and the wave. The last 60 slow frames are kept with running totals and saved to `perflog.json` in the game's data folder when the system menu opens, at game over, or from the debug panel's **PERF** tab. That tab also shows the slow-frame count, the slowest part and the worst frame, and turns on a frame graph. To read the log from the Playdate (plugged in and unlocked), run `tools/perflog.sh`, or `tools/perflog.sh --sim` for the Simulator. It copies the log to `perflog.json` and prints where the time goes.

### Debug panel

**debug** in the system menu opens tabs of settings over the paused game: GAME, SPAWN, WORLD, BAND, RIDES, GUNS and CRANK. Up/down picks a row, left/right changes it, A toggles or runs it, B closes. Up from a tab's first row reaches the tab bar, where left/right switch tabs and down goes back into the list.

- **Restart game** (the first row): a fresh run
- **Player:** god mode, infinite ammo, give all weapons, refill health
- **Spawning and waves:** jump to any wave, spawn any helicopter pattern, a scout, the boss, a paratrooper or the jeep, drop any crate, set the crate rate (0.5x-3x; 2x by default), kill all enemies
- **Display:** FPS counter, collision hitboxes, a stats line (sprites, memory, wave, enemies), force a sky
- **Time, crank and save:** game speed (0.5x, 1x, 1.7x), freeze enemies, treat the crank as docked, unlock everything, reset save data

- **Crank settings (saved):** the crank experiments below, each switchable, with its tuning values

The panel takes the menu slot "restart" used to have (the menu fits three items). Set `DEBUG_PANEL = false` in `src/utils.lua` for a release build to get "restart" back.

### Crank experiments

Prototypes for new crank mechanics, switched and tuned under **CRANK SETTINGS** at the bottom of the debug panel (saved between launches; defined in `src/settings.lua`). With the crank docked every one of them is off and the game plays as before.

| Setting | What the crank does | Tuning |
| --- | --- | --- |
| Gatling machine gun | Turning fires the machine gun: one round per N degrees, so crank speed is fire rate. Spin too fast for too long and it jams; the reload bar shows the heat. With the crank still, B fires as usual. `crank+B`: cranking only fires while B is held. | degrees per shot, overheat speed |
| Dig in | Hold ↓ and crank backward to sink into a foxhole (default 8 px, about half your width). You take less damage and a smaller target. Hold ↓ and press ←/→ to crawl along with the foxhole (half speed, MOVES "dug in: crawl at"); jumping, or moving without ↓, climbs out. | depth, damage taken |
| Ride the wrecked jeep | A destroyed jeep (or the general's Bv206 or sub) stays behind. Walk into it and crank to climb in: crank forward to drive the way it faces, backward to reverse, faster cranking = more throttle. ←/→ turn it around when stopped, Ⓐ hops out. Runs over soldiers and jeeps; runs out of gas. | top speed |
| Air-raid siren crate | A new crate. Picking it up plants a siren (grabbed in mid-air, it drops to the ground in reach); stand by it and crank steadily (it wails, pitch rising with speed) to call in a B-52 (with a wingman) that carpet-bombs everything on screen. | seconds of cranking |
| Steer crate chutes | Turning the crank drifts falling crates left or right. | strength |
| Hotwire wrecks | Crank fast next to a wreck to start it, then fly your own rescue chopper: the d-pad flies, B fires its door minigun (your only gun while you fly; RIDES "Chopper minigun"), Ⓐ bails out. `boss` makes only the boss leave a flyable wreck. Only about a third of gunship wrecks can be started (they throw off sparks); the boss's always can, and every general's ride can be taken. | flight time, share you can hotwire |

Crank aiming, charged shots (rail gun, a-bomb), steering rockets, the night flashlight and the harpoon's reel (tug-of-war, cranking a hooked helicopter down) were tried and removed (the harpoon takes a helicopter straight down), and every gun auto-aims (WEAPONS "Auto-aim": `smart` leads moving targets, keeps the one it has unless another's clearly better, and prefers what's on screen and in front of you; `nearest` aims straight at the closest).

### Other experiments

More saved switches below the crank settings in the debug panel, also in `src/settings.lua`:

| Section | Setting | Choices (default first) |
| --- | --- | --- |
| Visibility | Helicopter body | `white` (the outline art filled in), `shaded` (a light grey), `see-through` (the old look) |
| | white edge | `on` (a 1 px white rim round the helicopter), `off` |
| | Player outline | `black+white` (a black ring, then a white one), `black`, `off` |
| | Bullets | `outlined` (white rim), `big` (bigger core too), `classic` |
| | enemy shots | `round` (told apart from yours), `square` |
| Helicopters | Hover time | 3x (1x is 2 s, growing 0.1 s with every kill up to 5 s; 2x, 3x or 4x as long) |
| | then | `swing over` (cross to the other side of you, still on screen and shooting, and hover again), `fly off` (the old swoop off screen and back) |
| Vehicles | Gun damage riding | 1.5x (1x, 2x or 3x): your shots while in a hijacked jeep, Bv206, sub or helicopter |
| | Armour riding | 25% less damage taken (0%, 15% or 50%) |
| Moves | Jetpack boots (hold A) | `on` (in the air, keep holding Ⓐ to fly up on a JET gauge: 2 s of fuel that refills in 4 s, slower in the air), `off` |
| Moves | Army crawl (down+left/right) | `on` (hold ↓ and press ←/→ to creep along, 45 px a second; dug in too, at half speed), `off` |
| Moves | Duck in the air | `on` (hold ↓ mid-air to tuck up and dodge; you still steer), `fast fall` (also drops you fast), `off` |
| Weapons | Weapon balance | `new` (every gun has a job: the machine gun does 20 damage a second, uzis 100, the shotgun 60 up close with pellets losing punch at range, grenades 35 and the RPG 60 a hit with blast damage round them, the rail goes through everything in a line, the harpoon only does 150 to Hinds and bosses, and the a-bomb's blast hurts everything near it), `classic` (the old numbers: 10, 320, no blast damage) |
| Weapons | Map weapons | `on` (each map's own weapon in a gold crate once a visit; it never runs out), `off` |
| Weapons | Crates | `new` (every crate and its icon drawn in code: wooden weapon crates, metal power-up cases, gold map-weapon crates), `classic` |
| Weapons | Guns and shots | `new` (new art for every gun but the harpoon, drawn in front of the player: a white rim, recoil, muzzle flashes, spent cases and back-blast; tracer bullets; a rocket with a flickering exhaust flame and puffs of smoke; a tumbling grenade that flashes as its fuse runs down; a fat a-bomb with box fins that wobbles as it falls; a rail beam with a coil spiralling round it and lightning crackling along it), `classic` |
| Harpoon | Harpoon gun and rope | `new` (a chunkier gun with a line reel; a twisted line that droops as it pays out and pulls taut when it hooks, shuddering while a hooked helicopter pulls), `classic` |
| | Harpoon aimer | `lock-on` (dots that stop at the first thing the harpoon would hit, with a lock-on box round it; put away while reloading), `dashes` (the old aim line) |
| Maps | Toucans | `new` (the jungle's toucans drawn in code), `classic` (the original sheet) |
| Creatures' band | A band for each map | `on` (Ember Crags has the dragons, the Bayou the swamp jug band, Cloud Isles the winged ones, the moon the moon folk, the other maps the legends; each band's count is saved on its own), `off` (the legends everywhere) |
| | Band song | `by map` (the default): each map's own songs take turns (Mountain King, Skaters' Waltz and Jingle Bells on the snowfield; Tico-Tico, Day-O and The Elephant with the first four in the jungle; Drunken Sailor, the Sailor's Hornpipe and Aquarium on the reef; Scotland the Brave, Night on Bald Mountain and Danse Macabre in Ember Crags; the Saints, Turkey in the Straw and Cotton-Eyed Joe in the Bayou; Ride of the Valkyries, Flight of the Bumblebee and Morning Mood on Cloud Isles; Clair de Lune, Also sprach Zarathustra and Hey Diddle Diddle on the moon). `by wave` plays all 25 in turn, or pick any one song |
| | by wave: switch every | 2 waves (1, 2, 3 or 5) |
| | Time between creatures | 5 s (2, 5, 10, 20 or 40): once one's in the cave, the next sets off this long after |
| | Creatures walk and climb | 2x (1x, 1.5x, 2x or 3x the old pace) |

## How a run goes

- **Waves:** every 5 kills starts a new wave, with a banner, a health crate and a new sky (clear, rain, snow, ash or fog, depending on the map; there's no night).
- **Levels** change every 2 waves:
  - **Jungle** (waves 1-2): eight screens long, left to right:
    - a camp
    - a rope bridge over a gap
    - temple ruins with a ziggurat to climb
    - a waterfall pool, with a tunnel behind the falls where the spray hides you
    - a log across a ravine
    - the enemy outpost, with sandbags, a watchtower and a helipad

    Its tiles are drawn in code (mossy earth, carved stone, ferns, monsteras, banana plants, vines), and the map is a text grid in `src/levels/jungle.lua`. Palm trees stand along it. Behind it are mountains, palms and a waterfall beside the cave mountain; the backdrop scrolls slower on a long level, so the cave stays in view.
  - **Snowfield** (3-4): ice you slide on, snowdrifts that slow you down, and a log bridge over a crevasse.
  - **Coral reef** (5-6, with the boss): underwater, where you swim with A. There's a sunken ship to stand on, sharks cruising past, and bubbles. Patrol boats (and small speedboats for the scouts) ride the surface instead of helicopters, firing down from the bow and dropping depth charges; they sink when you shoot them. The boss here is a battleship (below).
  - **Ember Crags** (7-8): the dragons' land. A burnt village, black volcanic rock split by lava pits (fall in and it burns you and bounces you out), a drawbridge over a castle's lava moat, a ruined courtyard with a broken tower to climb, and crags up toward the dragons' mountain. Heat vents puff hot air you can ride up. Ravens sit in the dead trees and take off when you come near; salamanders potter on the rocks. Behind it a volcano smokes, a ruined castle stands on a hill, and bones are piled outside the dragons' cave. Its weather is clear or ash fall.
  - **The Bayou** (9-10): a muddy swamp. Murky pools you wade through slowly; lily pads hold you up for a moment, then sink; an alligator lies in the big pool like a log and snaps when you wade close. Swamp gas bubbles up in the pools: shoot a fat bubble and it goes up in a fireball that hurts any helicopter, soldier or jeep near it (and you, if you're close). A boardwalk on stilts crosses the big pool, past a shack. Herons flap off when you come near, dragonflies dart about and frogs plop into the water. Cypresses hung with moss behind, a tin lean-to over the cave. Its weather is fog (a white haze over everything but a clear patch round you) or rain.
  - **Cloud Isles** (11-12): islands floating in the sky. Clouds hold you up when you land on them from above, and you jump up through them; some drift, carrying you along. Gusts of wind shove you sideways (a windsock shows which way, and streaks blow across the screen). Fall off the bottom and a cloud catches you and puts you back where you last stood, a little hurt. A chain bridge, a beanstalk with a giant's boot at the top, puffball flowers, a snagged kite, and geese flying over in a V. Far isles pour waterfalls into nothing, a sky whale drifts by, and the band's mountain floats on the clouds.
  - **The moon** (13-14), the Sea of Tranquility: low gravity, so you jump high and float down. Lunar landers on thrusters come instead of helicopters (there's no air for a rotor), and no paratroopers. A landing site with the first bootprint in the dust, a crater with a golf ball in it, a moon base of glass domes, an antenna and a flag, a crashed lander you can climb on, and crystal slopes. The moon rabbit hops about, a rover trundles and beeps, the cow jumps over the moon now and then (the Earth hangs in the black, starry sky), and the dish runs away with the spoon.
  - Then back to the jungle.
- **The creatures' band:** now and then a mythical creature walks across the background, playing a medieval instrument, to the mountain with the cave in it. It throws a grapple hook over the peak, climbs the rope hand over hand up to it, and unhooks it at the top; the mountain opens up so you can see inside. Bigfoot comes first: he ties a fixed rope on the left peak and lets it down a crack into the cave, then lights a fire. Everyone after him crosses the ridge to that rope, slides down it and steps off onto their ledge. The next one sets off a few seconds after the last is inside. They stay in view, playing and singing, each adding a part of the song, and the band keeps playing what it has so far, over and over, until all eleven play the whole thing together. Each map can have its own band (debug panel "A band for each map"): in Ember Crags it's the dragons, eleven of every shape and size (an old bearded one leads them in on the pan flute, Big Red plays the bagpipe, and there's a stubby drummer, a fat one on the hurdy-gurdy, a skinny lutenist, a two-headed crumhorn player, a giraffe-necked harpist, a wyvern with a tambourine, a long noodle on the shawm, a sea serpent with a psaltery and a just-hatched baby on the recorder); their cave has a nest of eggs, scorch marks, a hoard of gold, and a knight's sword and helmet. In the Bayou it's the swamp jug band: a bullfrog blowing a jug leads them in, then an alligator on the accordion, a weedy swamp monster on a bass drum, the legends' goblin and troll, a possum on the banjo, a snapping turtle on a washtub bass, a crawdad on a washboard, a mosquito on a kazoo, a tree frog on the fiddle and a will-o'-the-wisp on a tin whistle, in a mud cave under cypress roots lit by jars of fireflies (a rocking chair, fishing nets, old jugs, an alligator skull). On Cloud Isles it's the winged ones: the wind spirit on pan pipes, a cloud sheep with a bagpipe of its own wool, a thunderbird drummer (lightning on the beat), an owl on the hurdy-gurdy, a harpy on the lute, a roc on the crumhorn, a pegasus with a harp, a bat with a tambourine, the legends' griffin and phoenix, and a hummingbird at a psaltery, in a hollow inside the floating mountain lit by a star in a lantern. On the moon it's the moon folk: a tall alien on the theremin leads them in, then little green twins sharing a space bagpipe, the moon rabbit pounding rice cakes for the drum, a robot cranking a music box, a long-lost astronaut on the ukulele, a blob alien on the tuba, a three-eyed alien with a laser harp, the cow that jumped over the moon with a cowbell, a keytar alien, a crater crab on crystal chimes and a moon moth on the flute, in a lava tube lit by glowing geodes (a wheel of cheese, a flag, old bootprints, a satellite dish for a stage). Each member is drawn playing the part you hear. Everywhere else it's the legends above. Each band's count is saved separately. They know four songs: Hava Nagila, Sumer is icumen in (a 13th-century round), Kevin MacLeod's Hidden Past and the Agincourt Carol (about 1415). The debug panel picks one, or has them take turns every few waves. Progress is saved across runs.
- **Helicopters** come as gunships or small, fast scouts, with different attack patterns that unlock wave by wave: hovering (they stay over you a while, then swing across to your other side), strafing runs, bombers and snipers (watch for the dotted aim line). From wave 3 there are two at once. From wave 2, gunships drop paratroopers. From wave 4 a **Hind** may come instead: a heavy, dark rocket gunship that hangs off to one side of you, lights up its rocket pods as a warning, then fires a fan of three rockets at you (dodge them); it moves to your other side every third salvo, and takes more hits to bring down (250 points).
- **A boss** shows up every 5 waves: a twin-rotor heavy gunship, armoured all over its hull. Its weak points hang underneath. The chin turret sweeps bursts across you, and two rocket pods fire slow rockets that home in a little; each part flashes before it fires. Wreck all three and the belly hatch blows open: the core is exposed, and the boss comes lower, charges past and drops bombs. Shoot the core to bring it down.
  - **On the reef** the boss is a battleship riding the surface, its big guns above the waves and its weak points below them where you swim: torpedo tubes in the bow (a pair of torpedoes that find your depth), a sonar dome under the bow (it pings, then the big guns fire a salvo that plunges into the water around you) and the screws at the stern (they churn, then it rolls depth charges fused for your depth). Wreck those and the armoured keel plate blows off the magazine; she rams back and forth dumping charges until you hit it and sink her.
- **The general's jeep** (from wave 3): a cigar-chomping general drives up steps and hops walls to reach you, charges, and lobs grenades while a gunner in the back fires bursts. It only hurts if its front hits you on the ground, so jump it. Shoot the gunner off for 150, or the jeep for 300. On the snowfield he drives a Bv206 tracked carrier (the gunner rides in the roof hatch); on the reef he crawls the sea floor in an NR-1 research sub on its wheels and fires torpedoes; in Ember Crags he rides a half-track and hoses you with a flamethrower when you're close in front of it; in the Bayou he skims along in an airboat with a big caged fan; on Cloud Isles he hops about in a gyrocopter; on the moon he drives a moon buggy in a fishbowl helmet. Hijack any of them: riding, your gun hits harder and you take less damage, and B sprays a gatling mounted on it (infinite ammo, two rounds a frame, your only gun while you drive; RIDES tab "Car gatling"). Crates the car or chopper touches are picked up (RIDES "Collect crates riding"). A crate of a gun you already carry adds its ammo ("+6 RPG AMMO"). Hotwire a helicopter wreck and you fly your own white rescue chopper, sitting in its open door.
- **Scoring:** kills build a combo (up to x5), and getting hit resets it. Bonuses for fast, mid-air, harpoon and crash kills (a falling wreck hitting another helicopter).
- **Crates:** each downed helicopter drops two (the debug panel's crate rate changes this). They sometimes land far away or on the bridge, vanish after 8 seconds, and helicopters will shoot them.
- **Wrecks** of downed gunships burn on the ground for a while. Crouch behind them for cover.
- **Rockets and the a-bomb** flatten scenery (plants, pines, snowmen, coral, bridge rails) and scatter snowdrifts.

## Between runs

The game-over screen shows how the run went, then the loadout for the next one:

- **Modifier:** Standard, Glass cannon (3x damage, half health), No crates (double score), Late start (wave 3, 1.5x score).
- **Starting weapon:** Machine gun, plus Uzis, Shotgun, Harpoon, RPG and Rail gun once unlocked.
- **Unlocks** come from all-time stats (e.g. "3 harpoon kills"). A-bomb crates are an unlock too.

**Daily challenge** (system menu, mode): everyone gets the same helicopters and crates for the day, with a fixed loadout and a separate best score.

## Crates

- **Weapons:** uzis (a short burst that shreds), shotgun (close up), grenade launcher (blasts troops and jeeps), RPG (heavy hits, with a blast), rail gun (stuns, and goes through everything in a line), a-bomb (a huge blast) and harpoon (drags a gunship or scout down in one hit; a Hind or boss just takes 150). Picking up a weapon you already have adds ammo.
- **Map weapons (gold crates):** each map has its own weapon, dropped in a gold crate halfway through each visit (the map's second wave), a little way off so you have to go for it. Gold crates last 20 seconds and helicopters can't shoot them. Map weapons never run out: their ammo refills on its own, so once you have one it stays with you map after map for the rest of the run (another gold crate tops it up).
  - **Jungle: boomerang.** Thrown out in an arc to the target and back to your hand, hitting on the way out and again on the way back. You have two.
  - **Snowfield: frost cannon.** An ice ball that freezes a helicopter for a moment and chills it: the next hit on it does double ("SHATTER!").
  - **Reef: torpedoes.** Each steers itself to the nearest enemy; boats take double.
  - **Ember Crags: flamethrower.** A short cone of fire while you hold Ⓑ, setting everything in it burning for three seconds. Its fuel refills when you let go.
  - **Bayou: moonshine mortar.** Lobs a jug high that bursts into a burning puddle; troops and jeeps that cross it catch fire.
  - **Cloud Isles: storm caller.** Lightning to the target that jumps on to two more nearby.
  - **Moon: tractor beam.** Hold it on a helicopter to drag it down; when it hits the ground it's wrecked ("BEAMED DOWN"). Bosses just take damage.
- **Power-ups:** health, shield, 3x damage, slow-mo (slows enemies) and infinite ammo. Timed power-ups count down in the HUD.

## Screenshots

| | | |
|---|---|---|
| <img src="docs/media/screenshots/combo.png" width="260" alt="A run at a x5 combo"><br>A run at a x5 combo | <img src="docs/media/screenshots/jungle-outpost.png" width="260" alt="The jungle's enemy outpost"><br>The jungle's enemy outpost | <img src="docs/media/screenshots/snowfield.png" width="260" alt="The snowfield"><br>The snowfield |
| <img src="docs/media/screenshots/reef.png" width="260" alt="Under the coral reef"><br>Under the coral reef | <img src="docs/media/screenshots/ember-crags.png" width="260" alt="Lava pits in Ember Crags"><br>Lava pits in Ember Crags | <img src="docs/media/screenshots/bayou.png" width="260" alt="The Bayou's boardwalk"><br>The Bayou's boardwalk |
| <img src="docs/media/screenshots/cloud-isles.png" width="260" alt="Caught by a cloud on Cloud Isles"><br>Caught by a cloud on Cloud Isles | <img src="docs/media/screenshots/moon.png" width="260" alt="The moon base"><br>The moon base | <img src="docs/media/screenshots/hind.png" width="260" alt="A Hind's rocket salvo"><br>A Hind's rocket salvo |
| <img src="docs/media/screenshots/boss.png" width="260" alt="The boss gunship"><br>The boss gunship | <img src="docs/media/screenshots/boss-core.png" width="260" alt="Its core exposed"><br>Its core exposed | <img src="docs/media/screenshots/battleship.png" width="260" alt="The reef's boss: a battleship"><br>The reef's boss: a battleship |
| <img src="docs/media/screenshots/hijacked-jeep.png" width="260" alt="A hijacked jeep's gatling"><br>A hijacked jeep's gatling | <img src="docs/media/screenshots/rescue-chopper.png" width="260" alt="Flying your own rescue chopper"><br>Flying your own rescue chopper | <img src="docs/media/screenshots/storm-caller.png" width="260" alt="Cloud Isles' storm caller"><br>Cloud Isles' storm caller |
| <img src="docs/media/screenshots/band.png" width="260" alt="The creatures' band in its cave"><br>The creatures' band in its cave | <img src="docs/media/screenshots/dragon-band.png" width="260" alt="The dragons' band in Ember Crags"><br>The dragons' band in Ember Crags | <img src="docs/media/screenshots/loadout.png" width="260" alt="Game over: the next run's loadout"><br>Game over: the next run's loadout |

## Building

Requires the [Playdate SDK](https://play.date/dev/).

```sh
pdc src ChopperDown.pdx
open ChopperDown.pdx   # opens in the Playdate Simulator
```

Set `DEBUG = true` in `src/utils.lua` to turn on logging and the FPS counter.

To put it on a Playdate plugged in over USB (unlocked), run `tools/install.sh`: it builds, copies the game over, and launches it. Every install resets every map's band to 0 (the high score and settings are kept).

## Tests

```sh
tests/run_all.sh          # type check, unit tests (seconds), then the Simulator tests (~10 min)
tests/run_typecheck.sh    # LuaLS type check (.luarc.json, Playdate type stubs, types/)
tests/run_unit_tests.sh   # plain Lua 5.4, no Simulator
SIM_TEST_FILTER=boss tests/run_sim_tests.sh   # only Simulator tests whose name contains "boss"
SIM_BUNDLE_ID=com.example.mine tests/run_sim_tests.sh   # run beside another checkout's tests
tests/run_autoplay.sh [invincible] [allguns]   # watch a bot play forever
```

`tools/make_showcase.sh` records the GIF at the top (`docs/media/showcase.gif`, needs ffmpeg): the autoplay bot plays a scripted tour of the game (`tests/showcase/showcase_main.lua`) in the Simulator. The screenshots in `docs/media/screenshots` are from `tests/run_sim_tests.sh`.

## Releases

Releases are on the [Releases](https://github.com/t1miller/chopperdown-playdate/releases) page, as tags `vX.Y.Z`. Each has `ChopperDown-vX.Y.Z.pdx.zip` to sideload at [play.date/account/sideload](https://play.date/account/sideload/) (or unzip and open in the Simulator). Every release keeps the bundle ID (`com.trent.chopperdown`) and raises the build number, so it installs over the last one and keeps its saves. `CHANGELOG.md` lists what each release changed.

How a release is made:
1. All changes reach `main` through pull requests, which need the **Tests** and **Build** checks to pass (`.github/workflows/ci.yml`).
2. **Actions > Cut release > Run workflow** (or `gh workflow run cut-release.yml -f bump=minor`), choosing patch, minor or major. It sets the new version in `src/pdxinfo` and raises its `buildNumber` by one, adds the pull requests merged since the last release to `CHANGELOG.md` (`tools/cut_release.sh`) and opens a "Release vX.Y.Z" pull request. It bumps the last release's tag, or before the first tag the version in `src/pdxinfo` (1.1, so a minor bump makes 1.2.0).
3. Run the Simulator tests, try the pull request's build (its CI run's **ChopperDown.pdx** artifact) on a Playdate, and check `DEBUG_PANEL` in `src/utils.lua` is set the way the release should ship; then merge.
4. Merging tags the commit `vX.Y.Z` and publishes the GitHub Release with the changelog entry and the `.pdx.zip` (`.github/workflows/publish-release.yml`).

`tools/build_release.sh` builds that package locally into `build/release/`, exactly as `src/` and `src/pdxinfo` describe it.

To fix a release when `main` already has unreleased changes, branch `release/X.Y` from the `vX.Y.Z` tag, merge the fix there through a pull request, build and release it by hand (`tools/build_release.sh`, `gh release create`), then bring the fix into `main` as well.

## Code layout

| Path | What's there |
| --- | --- |
| `src/main.lua` | Entry point and frame loop |
| `src/game.lua` | One round of play: spawning, scoring, game over |
| `src/constants.lua` | Screen, map, and z-order constants |
| `src/utils.lua` | Logging, math helpers, image cache |
| `src/save.lua` | High score and settings (datastore) |
| `src/sfx.lua` | Synthesized sound effects (no audio files) |
| `src/music/` | The creatures' songs (Hava Nagila, Sumer is icumen in, Hidden Past and the Agincourt Carol, 11 parts each) and their sequencer |
| `src/gun_ammo_types.lua` | Weapon and ammo definitions |
| `src/perk_types.lua` | Timed power-ups |
| `src/player/` | Player movement and physics |
| `src/director.lua` | Waves, what spawns next, the sky |
| `src/score.lua` | Points, combo and bonuses |
| `src/progress.lua` | Stats between runs, unlocks, modifiers, daily seed |
| `src/rng.lua` | Seedable random numbers (daily challenge) |
| `src/crank.lua` | Crank input, read once per frame |
| `src/settings.lua` | Experiment switches and tuning (debug panel, saved) |
| `src/vehicles/` | The rideable jeep (Bv206, sub) and the hotwired helicopter |
| `src/sky.lua` | Rain, snow, ash and fog overlays |
| `src/effects.lua` | Impacts, blasts, smoke, pop-ups, banners, aim lines, shake |
| `src/helicopter/` | Helicopter kinds, attack patterns, bombs, crash, explosion, wrecks, pilot, the patrol boat art |
| `src/enemies/` | Paratroopers, the general's rides (jeep, Bv206, NR-1 sub and its torpedoes) and the boss (the gunship, and the battleship on the water) |
| `src/gun/` | Player gun, the helicopter's minigun, the map weapons' guns drawn in code |
| `src/ammo/` | Bullets, projectiles and their trails, the rail beam, the harpoon |
| `src/weapons/` | The weapon balance (new/classic), blast and burn damage, the map weapons |
| `src/map/` | Tilemap, crates (drawn in code: crateart.lua), toucans, the air-raid siren |
| `src/ui/` | HUD strip and the game-over/loadout screen |
| `tools/` | Art generators (Pillow): the helicopter fill mask, the new harpoon gun (`harpoon_art.py`), the new guns and their shots (`weapon_art.py`); `install.sh`, the release scripts `build_release.sh` and `cut_release.sh`, and `make_showcase.sh` (the README's GIF) |

## Credits

The creatures' band plays an arrangement of "Hidden Past" by Kevin MacLeod (incompetech.com), licensed under Creative Commons: By Attribution 4.0 (https://creativecommons.org/licenses/by/4.0/). It was transcribed from the recording, shortened to 24 bars and arranged for the band's eleven parts. The game credits him in the "THE BAND PLAYS" pop-up. Hava Nagila, Sumer is icumen in and the Agincourt Carol are traditional; the carol follows Aaron Pavao's public-domain edition. The maps' songs (src/music/tunes/) are traditional tunes and classical pieces long in the public domain (Grieg, Saint-Saëns, Waldteufel, Mussorgsky, Wagner, Rimsky-Korsakov, Debussy, Richard Strauss, Zequinha de Abreu, James Lord Pierpont), short arrangements written for the band.
