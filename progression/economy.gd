extends RefCounted

const CHARACTERS := {
	"Rookie": 0, "Ninja": 0, "Robot": 0, "Ghost": 0,
	"Astronaut": 120, "Wizard": 240,
}
const UPGRADES := {
	"Jump power": [25, 60, 120],
	"Air control": [20, 45, 90],
	"Coin magnet": [30, 60, 120],
	"Starting bonus": [40, 90, 150],
	"One-time shield": [160],
}
const MAGNET_STEP := 6.0
const START_STEP := 1
const PICKUP := 1
const BONUS := 3
const CLEAR := 2
const BOSS := 10
const DAILY_GOALS := [3, 4, 5]
const DAILY_REWARD := 25
const DAILY_AD := 20
const ACHIEVEMENTS := {
	"First clear": ["floors", 1, 5],
	"Perfect five": ["perfect", 5, 15],
	"Boss breaker": ["bosses", 1, 25],
	"Century climb": ["highest", 100, 100],
}
