# One More Floor — GitHub Copilot Development Instructions

## 1. Role

Act as the lead Godot game engineer, gameplay physics engineer, procedural generation engineer, pixel-art pipeline engineer, and QA engineer.

Build a complete, production-quality Android MVP of One More Floor.

Work autonomously. Inspect the repository and development environment before making changes.

Implement actual functionality, run the project, test it, identify problems, and fix them.

Do not merely generate plans, pseudocode, or placeholder implementations.

Make sensible decisions independently and document them.

## 2. Product specification

Game: One More Floor

Genre: Hyper-casual vertical arcade platformer.

Platform: Android first.

Engine: Godot 4.x stable.

Language: GDScript.

Rendering: 2D pixel art.

Orientation: Portrait.

Art direction: Colorful 16-bit-inspired arcade aesthetic.

Audience: Young adults, approximately 16–30.

Monetization: Free-to-play with rewarded advertisements and occasional interstitials.

Connectivity: Core gameplay must work offline.

Primary objective: Create an extremely replayable vertical platformer with simple one-finger controls, satisfying physics, progressively difficult floors, and permanent progression.

## 3. Core gameplay

The player climbs an endless tower.

Each floor is a short platforming challenge.

The player must navigate platforms, avoid obstacles, and reach the exit to advance.

Falling ends the current run.

Players retain permanent progression, including coins, unlocks, achievements, and highest-floor records.

Core controls:

- Tap/hold left to move left.
- Tap/hold right to move right.
- Tap jump to jump.
- Support simultaneous directional movement and jumping.
- Support multitouch.
- No virtual joystick.

The controls must be responsive and intuitive.

## 4. Physics requirements

Use CharacterBody2D.

Initial physics targets:

- Horizontal movement: 180 px/sec.
- Jump velocity: -360 px/sec.
- Gravity: 950 px/sec².
- Maximum fall velocity: 600 px/sec.
- Air control: approximately 85%.
- Coyote time: 120 ms.
- Jump buffering: 120 ms.
- Variable jump height: enabled.

Treat these as initial balancing values.

Implement:
- Coyote time.
- Jump buffering.
- Variable jump height.
- Reliable collision detection.
- Hazard collision.
- Death state.
- Respawn handling.
- Smooth camera tracking.

Do not proceed to extensive content production until movement feels good on a physical Android device.

Create a physics tuning/debug scene.

## 5. Floor generation

Implement a data-driven procedural floor generator using handcrafted floor templates.

Do not randomly generate arbitrary platform coordinates without reachability validation.

Each floor template must define:

- Floor type.
- Difficulty.
- Starting platform.
- Intermediate platforms.
- Obstacles.
- Exit platform.
- Coin locations.
- Special mechanics.
- Theme requirements.

Create at least 30 original floor templates.

Supported floor types:

- Basic jumps.
- Gaps.
- Spikes.
- Moving platforms.
- Crumbling platforms.
- Lasers.
- Conveyors.
- Wind zones.
- Rotating platforms.
- Boss encounters.

The generator must select templates appropriate to the current difficulty.

It must guarantee that generated floors are traversable within the supported movement envelope.

Implement a floor validation system.

Validation should consider:
- Jump height.
- Horizontal jump distance.
- Platform width.
- Landing zones.
- Obstacle collision areas.
- Timing windows.
- Moving platform behavior.

Use deterministic random seeds so bugs can be reproduced.

Build a test tool that generates thousands of floors and reports invalid configurations.

## 6. Difficulty system

Implement a controlled difficulty curve.

Use a difficulty budget rather than blindly increasing obstacle speed.

Introduce new mechanics gradually.

Every 10 floors should introduce a themed progression milestone.

Initial themes:

1–10: Abandoned Tower.
11–20: Industrial Tower.
21–30: Neon Tower.
31–40: Frozen Tower.
41–50: Haunted Tower.
51–60: Sky Tower.
61–70: Volcano Tower.
71–80: Clockwork Tower.
81–90: Space Tower.
91–100: The Summit.

Continue with increasingly difficult combinations after floor 100.

Create a DifficultyManager that determines:
- Eligible floor templates.
- Obstacle count.
- Obstacle speed.
- Timing windows.
- Optional bonus placements.
- Boss frequency.

Avoid sudden, unfair difficulty spikes.

## 7. Gameplay features

Implement:

- Floor completion.
- Coins.
- Score.
- Personal best.
- Near-miss bonuses.
- Perfect-floor bonuses.
- Combo multipliers.
- Boss floors.
- Character unlocks.
- Permanent upgrades.
- Daily challenges.
- Game-over screen.
- Restart functionality.

The player should receive rewards for successful gameplay.

Failure must not erase permanent progression.

## 8. Characters

Create four initial playable characters:

- Rookie.
- Ninja.
- Robot.
- Ghost.

Add two additional unlockable characters:

- Astronaut.
- Wizard.

Use reusable pixel-art animations and character definitions.

Support character-specific abilities without compromising game balance.

All characters should have consistent collision dimensions unless a gameplay mechanic explicitly requires otherwise.

## 9. Progression and economy

Implement:
- Persistent coin balance.
- Character unlocks.
- Character selection.
- Permanent upgrades.
- Tower theme unlocks.
- Achievements.
- Highest-floor record.
- Run statistics.

Initial upgrades:

- Jump power.
- Air control.
- Coin magnet.
- Starting bonus.
- One-time shield.

Use integer currency.

Centralize all transactions.

Prevent negative balances and duplicate rewards.

Make economy values configurable through data files rather than hardcoding them throughout gameplay scripts.

## 10. Visual requirements

Use a colorful 16-bit-inspired pixel-art style.

Reference resolution: 360x640.

Use nearest-neighbor texture filtering.

Create original artwork for:
- Six player characters.
- Tower backgrounds.
- Platforms.
- Spikes.
- Lasers.
- Moving obstacles.
- Coins.
- Power-ups.
- Boss encounters.
- UI elements.

Implement:
- Character idle animation.
- Running animation.
- Jump animation.
- Falling animation.
- Death animation.
- Pickup effects.
- Floor completion effects.
- Camera shake.
- Parallax backgrounds.

Use limited, consistent color palettes.

Do not use copyrighted game characters or assets.

Prioritize visual clarity: hazards must be immediately distinguishable from safe platforms.

## 11. Camera and performance

Implement a smooth upward-following camera.

Keep upcoming obstacles visible.

Do not move the camera so quickly that it hides upcoming hazards.

Use floor streaming.

Maintain only:
- Current floor.
- Next two floors.
- Previous floor when needed.

Remove old floor nodes outside the camera's relevant region.

Target stable 60 FPS on mid-range Android devices.

Profile before introducing complex optimizations.

## 12. Architecture

Use modular scenes and scripts.

Separate:
- Player physics.
- Input.
- Camera.
- Floor generation.
- Floor validation.
- Difficulty.
- Obstacles.
- Scoring.
- Progression.
- Persistence.
- Advertising.
- UI.

Use signals for inter-system communication.

Use autoloads only for genuinely global services.

Do not couple gameplay physics to UI or monetization.

## 13. Advertising

Create an AdManager abstraction.

Support:
- Rewarded revive.
- Rewarded coin multiplier.
- Daily bonus.
- Optional rewarded power-up.
- Frequency-capped interstitials.

Implement a mock ad provider for editor testing.

Integrate an Android-compatible Google Mobile Ads solution if practical.

Use test advertisements during development.

Never grant an ad reward before receiving a successful completion callback.

The game must remain completely playable without advertisements or connectivity.

Do not interrupt active gameplay with advertisements.

## 14. Persistence

Implement versioned save data.

Persist:
- Coin balance.
- Highest floor.
- Character unlocks.
- Selected character.
- Upgrades.
- Achievements.
- Daily challenge state.
- Settings.
- Lifetime statistics.

Handle corrupted saves gracefully.

Use atomic save operations and backup recovery.

## 15. Automated testing

Create automated tests for:

### Player physics
- Jump height.
- Horizontal movement.
- Coyote time.
- Jump buffering.
- Landing detection.
- Hazard collision.

### Floor generation
- Template selection.
- Difficulty constraints.
- Reachability.
- Obstacle placement.
- Platform collision.
- Deterministic seeds.

### Economy
- Coin rewards.
- Upgrade costs.
- Character unlocks.
- Negative balance prevention.

### Progression
- Floor milestones.
- Boss frequency.
- Unlock conditions.
- Save/load integrity.

### Performance
- Floor cleanup.
- Memory usage.
- Object creation.
- Long-session stability.

Create a simulation tool that generates at least 10,000 floor configurations and reports:
- Invalid floor count.
- Reachability failures.
- Difficulty distribution.
- Template usage.
- Generation performance.

## 16. Development milestones

Work sequentially.

Milestone 1: Core platformer.
Milestone 2: Floor templates and generation.
Milestone 3: Difficulty and scoring.
Milestone 4: Progression and characters.
Milestone 5: Visual polish and advertising.
Milestone 6: Android release preparation.

After every milestone:
- Run the project.
- Run automated tests.
- Fix all critical issues.
- Update README.md.
- Update DEVELOPMENT.md.
- Document architectural decisions.
- Record outstanding problems.

Do not move to the next milestone with broken core functionality.

## 17. Development environment

First inspect:
- Installed Godot version.
- Android SDK.
- Java/JDK.
- Android export templates.
- Available asset tools.
- Repository structure.
- Existing build scripts.

Do not assume dependencies are installed.

Prefer free, open-source tools.

Do not introduce paid services unless absolutely necessary.

## 18. Final deliverables

Produce:

1. Complete Godot project.
2. Working Android APK.
3. Source code.
4. Automated test suite.
5. At least 30 floor templates.
6. Six playable character definitions.
7. Pixel-art assets.
8. README.md.
9. DEVELOPMENT.md.
10. Android export instructions.
11. Physics tuning report.
12. Procedural generation validation report.
13. Economy balancing report.
14. Known limitations.

## 19. Final instruction

Begin by inspecting the environment and repository.

Then initialize the Godot project and implement Milestone 1.

Prioritize excellent movement physics and responsive touch controls over content quantity.

The first playable prototype should be fun even with only one character, one background, three obstacle types, and ten floor templates.

Do not stop after writing documentation. Build the game, test it, and produce the actual Android APK.

Maintain a working project throughout development.
