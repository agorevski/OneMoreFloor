# Development log

## Physics tuning report

At 60 physics ticks/s, horizontal speed is 180 px/s on land and 153 in air before upgrades. Gravity is 950 px/s², capped at 600 px/s. Launch at -360 px/s; keyboard release caps ascent at -165 px/s. Touch taps launch a full jump, clearing a 50 px step with ~21 px spare. Base grace and buffering are 120 ms. A 9 px horizontal drag steers; short flicks get up to 160 ms of movement. Hero visuals share one 14x22 collider.

## Milestones

1. Core: CharacterBody2D uses feet coordinates and one-way ledges. Each 300 px climb shares its exit with the next entry. Simulation exercised three climbs, death and restart. Full jump ~71 px; tap ~16 px. Emulator testing replaces the first content gate by request; physical feel remains unsigned.

2. Generation: one seed per run; platform positions come from authored routes. The gate stress test places the player immediately above each door, so it tests landing, signals and cleanup, not autonomous play. The first APK registered a one-thumb jump and coin pickup on agame_api35.

3. Difficulty and scoring: generated theme, boss and bonus flags drive the HUD and optional pickup. Floor signals update score, combo, near misses and perfect floors separately from currency. HUD transitions and restart passed.

4. Progression: the bank, upgrades, achievements, daily state and settings live in a versioned local save with backup recovery. The tuning scene bypasses persistence. Progression, character and streaming tests pass with isolated user data. No cloud sync.

5. Polish: themed backgrounds and feedback are independent of collisions. Offline ad callbacks are scoped to the requesting run. Cancellation, duplicate and stale callback tests passed. The 500-gate test ended with two more objects and 5,432 additional static bytes compared to gate 50.

6. Android: debug APK installed on agame_api35 (1080x2400). Verified touch jumping, movement, coin pickup, falling, retry, menu, and daily mock reward (bank 1 to 21). Fixed clipped HUD rows and confirmed all three on re-export. Three startup SurfaceSyncGroup timeouts did not prevent gameplay. Other ad paths tested headlessly only. Physical-device multitouch feel, sustained 60 FPS on mid-range hardware, live ads and production signing remain unverified or out of scope.
