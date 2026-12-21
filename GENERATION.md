# Tower generation and validation

Run from the project root (Godot 4.7.2 stable, Linux headless):

```sh
godot --headless --fixed-fps 60 -s tests/generation_test.gd
godot --headless --fixed-fps 60 -s tests/generation_simulation.gd
```

## Results

50 seeds × floors 1–200 = **10,000 floors**. Zero invalid configurations,
zero rejected routes, 1,000 boss encounters and 4,984 mixed-mechanic floors.
Each configuration matched a second generation with the same inputs. Difficulty
tiers 1–14 each appeared 500 times; capped tier 15 appeared 3,000 times.
Generation with validation took 582,144 µs total (58.21 µs/floor), excluding
the replay, test assertions and scene creation. Host timing, not Android FPS.

| Type | Template usage |
| --- | --- |
| Basic | porch 244, foyer 278, alcove 276 |
| Gap | well 235, notch 238, ravine 169 |
| Spikes | thorns 180, jaw 179, fork 154, knife 603 |
| Moving | lift 173, ferry 161, shuttle 139, zenith 640 |
| Crumbling | shale 151, ruin 162, fault 144, aftershock 619 |
| Laser | beacon 152, prism 148, refraction 135, flare 676 |
| Conveyor | mill 167, foundry 154, loom 157 |
| Wind | gust 156, sail 149, jetstream 227, cyclone 594 |
| Rotating | pinion 177, orbit 197, escapement 676, flywheel 490 |
| Boss | sentinel 194, warden 151, tempest 151, crown 504 |

Separately, a scripted player climbed **37/37** representative layouts with
live Godot collision bodies and obstacle clocks, using held jumps and digital
steering at 60 Hz. The 10,000-floor sweep is analytical, not 10,000 live
playthroughs. Obstacle tests, a 500-exit streaming run and startup also passed.
No physical device tested.

## Design and assumptions

Replay with `generate(floor_number, run_seed)` on the same engine and catalog.
A private RNG seeded by both inputs selects and mirrors a handcrafted route.
Each row in `generation/templates.gd` inherits doors at (180, 0) and
(180, −300), width 112, five −50 px rises and a coin 15 px above each
intermediate center. Its tier sets the first eligible theme; sockets are
ordered by priority. DifficultyManager allows recent layouts, reserves every
tenth floor for a boss, and keeps the opening three floors basic. The socket
budget rises from one to five. After floor 100 the Summit adds combinations
and new templates; speed and safe windows cap at 1.3× and 1 s respectively.
The bonus flag signals a guaranteed boss bonus or a 20% optional bonus.

The validator checks six consecutive center-to-center jumps, including the
exit. It integrates the player's held jump at 60 Hz, allowing for opposing
vertical excursions (±3 px), downward launch carry, one lost input tick,
18 px/s adverse push, and 2 px aiming error. Horizontal sway (±10 px)
must leave a fixed landing strip wide enough for the entire 14 px player,
and the swept platforms must remain inside the tower and vertically separate.
Edge effects occupy only the farthest 20 px in the direction of travel.
Thus even an active beam or missing crumble edge is unnecessary for landing.
This assumes the runtime's one-way collision and ascent immunity; it does not
guarantee survival after a missed jump, partial jump or steering error.
