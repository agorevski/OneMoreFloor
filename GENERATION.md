# Tower generation and validation

Run from the project root (Godot 4.7.2 stable, Linux headless):

```sh
godot --headless --fixed-fps 60 -s tests/generation_test.gd
godot --headless --fixed-fps 60 -s tests/generation_simulation.gd
```

## Results

50 seeds × floors 1–200 = **10,000 floors**. Zero invalid configurations,
unreachable routes, immediate repeats or replay mismatches. All 61 layouts
appeared, including 2,000 boss encounters; 9,850 floors mixed mechanics.
Generation with validation took 120.27 µs/floor on the test host, excluding
replay, test assertions and scene creation.

A scripted player climbed **61/61** layouts with live Godot collision bodies
and obstacle clocks, using held jumps and digital steering at 60 Hz. This
tests one generated example per layout, not every seed or separate encounter
objective. The obstacle suite also passed. No physical device tested.

## Design and assumptions

Replay with `generate(floor_number, run_seed)` on the same engine and catalog.
A private RNG seeded by both inputs selects and mirrors a handcrafted route.
To prevent repeats without storing history, generation replays selection
since the latest boss and excludes already selected layouts. Every fifth
floor draws from the boss pool and guarantees a bonus; other floors have
a 20% bonus chance.

Each row in `generation/templates.gd` inherits doors at (180, 0) and
(180, −300), width 112, five −50 px rises and a coin 15 px above each
intermediate center. After normalizing mirror direction, every pair of
routes differs by at least 20 px at one or more steps. Floor 1 has broad,
safe landings. Subsequent floors use spans up to 70 px and narrower ledges
(50 px on ordinary gap steps; at least 60 px for added hazards).

Floor 2 introduces movement, floor 3 spikes, and floor 4 combinations.
Socket order sets priority. The maximum number of occupied sockets increases
to three on floor 8, four on 16 and five on 31. Speed and safe windows
cap at 1.3× and 1 s respectively. Themes change every three floors and
restart on floor 31. Minimum layout tiers use a separate difficulty budget
that rises every three floors and stays at tier 15 from floor 43 onward.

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
