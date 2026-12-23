# Orbital Last Stand

The fleet is gone. Someone has to hold the line.

A space survival game about building an unlikely warship while an evacuation
corridor closes. Survive five sectors over ten minutes, or take a field kit into
a twelve-boss gauntlet. Firing is automatic; how close you fly, how long you can
keep a chain alive, when you spend your surge and what you build make the
difference.

```bash
cargo run --manifest-path ../sindri-engine/Cargo.toml -p sindri-player -- .
```

Open this folder in the editor to edit the same
scenes, scripts and assets.
Export with `sindri-export` to play through the shared WebGPU browser player.
The package name `orbital-baked` is historical.

## What a run is made of

- **The chain.** Every kill adds a link and holds a short window open. Seven
  tiers, from Kindled to Heat Death, multiply score and charge the surge faster;
  letting the window close loses the lot. A boss fight slows the clock.
- **Grazes.** A hostile round that just misses pays score, keeps the chain open
  and charges the surge.
- **The surge.** One enormous thing per hull: Strider's Starfall, Bastion's
  Bulwark, Kestrel's Phantom and Oracle's Event Horizon.
- **Formations.** Rings, walls, wedges and pincers arrive between the ordinary
  hostiles, and convoys carry a cache worth a whole module.
- **Draws that say what they do.** Cards show their rarity, the numbers before
  and after, and which synergy they start or complete.
- **Overtime.** A corridor held for ten minutes can be held for longer, against
  hostiles that keep getting tougher.

## Your flight deck

- Four ships: balanced **Strider**, armored **Bastion**, agile **Kestrel** and
  **Oracle**, which starts with an Arc system and faster research. Unlocks buy
  alternative starting builds.
- Three standing contracts from a list of 24, each paid once and replaced for the
  next sortie. Past the end the list starts over, asking and paying more.
- Six refits bought with salvage: small permanent upgrades every hull carries.
- Story, Standard and Veteran change population pressure and incoming damage.
  Winning on Veteran opens Threat 1, and each win there opens the next, up to 10.
- 160 modules, 19 synergy recipes, 15 enemy types and 12 distinct bosses.
  The archive describes the actual catalog and remembers discoveries.
- Salvage earned by flying unlocks hulls. Eight commendations reward milestones.
  The flight log keeps six recent sorties, career totals and personal bests.
- A complete debrief supports another sortie or a return to the flight deck.
  Boss Rush ends after twelve bosses, starting at the selected roster entry.
- Music and effects mixers, compact HUD, first-flight guidance, reduced motion,
  reduced flashes and a persistent burst key binding.

Progress is saved on this device: native project saves or browser local storage.
Pilot names, hulls, discoveries, settings and completed sorties persist. An
in-progress battlefield is not a resumable save. Abandoning settles a loss;
flights under fifteen seconds earn no salvage.

## Controls

| Action | Keyboard | Controller | Touch |
| --- | --- | --- | --- |
| Steer | WASD / arrows | Left stick | Drag in the arena |
| Evasive burst | Left Shift, rebindable in Settings | Right bumper | BURST |
| Surge, when its arc is full | Space | West button | SURGE |
| Pause / resume | Escape | Start | PAUSE / Resume |
| Menus | Pointer or focus navigation | D-pad / south | Tap |

The burst briefly accelerates the ship and grants a short invulnerable window,
then recharges over 3.5 seconds. Collect glowing cores to research modules.
Choose one offer at a level-up, by pointer, focus or the number keys; each sortie
has two redraws, and more with a refit. The Boss Rush field
kit supplies extra hull, faster fire, Arc and Nova from the start.

## Art and sound

Everything that moves is drawn by a sprite shader in `assets/shaders`: hulls,
bosses, rounds, blasts, rock and the sky itself, which is a different place in
each sector and bends around what happens in front of it. Actors only report
what happened to them (`Kill`, `Boom`, `BossDown`, `Graze`); `fx.decay` decides
how that looks, sounds and shakes. The interface is black glass, warm type and
amber light, unboxed in flight.

Three composed stereo tracks crossfade between the flight deck, combat and boss
fights, and the combat and boss tracks have extra layers that come in with the
chain and the surge.
See [asset sources](assets/art/README.md) for editable art and Sound Lab sources.

## Authoring and proof

Orbital remains Sindri's forcing function: all gameplay lives in Decay, data in
profiles, reusable objects in prefabs, and the interface in Weave. This edition
uses the engine's current audio buses, profiles, action rebinding, persistent
saves, controller input and responsive UI. It added general Decay text-save
access for pilot names and sortie history. No game rules live in its Rust host.
The earlier recreation plans remain historical reference; this edition's design
and acceptance are in [the release brief](docs/release.md).

`the_run_is_worth_flying` plays the chain, grazes, surges, caches, formations,
contracts, refits, threat tiers and overtime. `the_complete_game` runs real menu, purchase, progression, controller, burst,
replay and save flows. `the_build_has_teeth` exercises module benefits, difficulty,
all synergy recipes and an authored area attack. Existing tests exercise every
boss, attack family, physics, upgrade pool and campaign progression.
`the_ui_fits_every_screen` checks layout at laptop, desktop, portrait phone,
landscape phone and tablet sizes. `tools/browser/orbital-complete.mjs` runs the
exported WebGPU game through desktop and HiDPI touch purchase-to-debrief flows
and verifies persistence after reload.

The capture tool opens the real project and presses real controls:

```bash
cargo run --bin orbital-baked-capture -- title.png 1280 720 title
```

Other captures include `hangar`, `archive`, `records`, `settings`, `pause`,
`debrief`, `spectacle`, `lab` and `boss-0` through `boss-11`.

The Sindri site's pictures of the game are taken this way. The ones that show
Weave-styled screen UI come from the engine's `project-capture`, which plays the
same session and stylesheets the browser runs through the steps after the size
(`click:<entity>`, `key:<Key>`, `type:<text>`, `wheel:<entity>:<px>`,
`set:<board>=<value>`, `wait:<seconds>`). From a Sindri checkout beside this
one:

```bash
cargo run -p orbital-baked --bin orbital-baked-capture -- shots/orbital-baked-spectacle.png 1440 900 spectacle
C="cargo run --release --manifest-path ../sindri-engine/Cargo.toml -p sindri-capture --bin project-capture -- ."
$C shots/orbital-baked-title.png 1440 900
$C shots/orbital-baked-combat.png 1440 900 click:title-start wait:5
$C shots/orbital-baked-upgrade.png 1440 900 click:title-start wait:3 set:cores=40 wait:1
$C shots/orbital-baked-phone.png 390 844 click:title-start wait:5
$C shots/orbital-baked-aegis.png 1440 900 set:rush_from=11 wait:0.1 click:title-rush wait:7
```

## Development

Orbital Last Stand is a [Sindri](https://github.com/vardirhq/sindri-engine)
project: the game is `assets/` (its scenes, prefabs, profiles, Weave UI and
Decay), and `src/` with `tests/` is the headless harness that plays it plus
the capture tool. It builds against the engine commit in `.sindri-engine`;
`python3 tools/pin_engine.py <commit>` moves the pin.

```sh
cargo test                       # plays the game headlessly against the pinned engine
```

For the project checks, use the engine's tools at the same commit:

```sh
git clone https://github.com/vardirhq/sindri-engine ../sindri-engine
git -C ../sindri-engine checkout "$(cat .sindri-engine)"
cargo run -q --manifest-path ../sindri-engine/Cargo.toml -p decay-lsp -- --check .
cargo run -q --manifest-path ../sindri-engine/Cargo.toml -p sindri-cli -- project check .
node ../sindri-engine/tools/isometric-baker/src/cli.ts assets/textures/detonation.isobake --out assets --check
```

CI runs all of these on every push and pull request, plays a whole run in a
real browser, and deploys `main` to Pages at
<https://sindri-games.github.io/orbital/>. A nightly run checks the game
against the engine's `main`, so a breaking engine change shows up within a day.

The engine keeps a frozen copy of this project's assets at
`fixtures/orbital-baked` for its own tests. That copy is not the game: change
the game here.

The game's history before it moved here is in
[vardirhq/sindri-engine](https://github.com/vardirhq/sindri-engine) under
`games/orbital-baked`; this repository carries those commits.
