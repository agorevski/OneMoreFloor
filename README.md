# One More Floor

An offline, portrait arcade platformer built with Godot 4 and GDScript. Climb an endless tower with 37 handcrafted floor layouts, ten themes and six playable heroes.

## Getting started

Clone the project and import its textures before the first headless run:

```sh
git clone git@github.com:agorevski/OneMoreFloor.git
cd OneMoreFloor
godot --headless --import
godot
```

Use Godot 4.7.2 stable. Alternatively, import `project.godot` in the editor and press F5.

## Controls

Tap anywhere on the playfield to jump, then swipe left or right to steer. Keep your finger down to keep moving, reverse the drag to turn, or tap with a second finger while steering. Keyboard: arrows and Space (hold for height). Climb through the mint gate.

**Pause > Settings > Controls Demo** shows an eight-second replayable guide with your selected hero. Reduce motion shows a still guide instead. Toggle **Sound** in the same menu to mute or restore jump, coin, floor-clear and game-over effects. Sound defaults to on and your choice is saved.

## Android debug build

Use Godot 4.7.2 stable with matching Android export templates, JDK 17 and Android SDK with platform-tools, build-tools and emulator installed. Set ANDROID_HOME and JAVA_HOME if not auto-detected. On Linux run `tools/android.sh build` for the debug-signed arm64/x86_64 APK at `build/OneMoreFloor.apk`. Create an API 35 AVD named `agame_api35`, then run `tools/android.sh headless` (or `emulator` for a window) in a second terminal. Run `tools/android.sh run` to install and launch on emulator-5580. The read-only emulator discards changes on shutdown. This is not a Play Store signing configuration.

## Testing

Run all checks with `bash tools/test.sh` on Linux (uses isolated save data). See [generation results](GENERATION.md) and [development notes](DEVELOPMENT.md).

Run `godot physics_tuning.tscn` for live velocity and jump measurements. Run `godot --headless -s tests/player_test.gd` for movement checks.

Each run rolls a new tower seed. The tuning scene uses seed 1. Run `godot --headless --fixed-fps 60 -s tests/stream.gd` to exercise 500 gate transitions and monitor object and memory growth.

## Difficulty and scoring

The HUD names the theme and marks each tenth floor as a boss. Earn 10 points per coin, 25 per near miss and 100 per gate (300 for a boss). The optional gold diamond to the right of the gate gives three coins and 50 points. Collect all five regular coins for a perfect floor (+50) and increase the next floor's multiplier by one, up to ×5. Missing a regular coin resets the multiplier after the gate. Multipliers affect points only. Restarting clears the run's score and coin counter, not your bank.

## Progression

Four climbers start unlocked. Rookie buffers jumps longer, Ninja steers faster, Robot attracts coins and Ghost gets extra ledge grace. Unlock Astronaut for higher jumps and Wizard for a starting coin.

Tap the pause icon to choose your next hero, upgrade abilities, view records and daily goals or change accessibility settings. See [economy tuning](ECONOMY.md).

The ten tower themes change every ten floors. Offline mock ads are labeled simulations, not a live advertising service. Complete a mock ad after a run to claim a reward or skip it and play normally.
