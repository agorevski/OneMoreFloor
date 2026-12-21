extends RefCounted

const Templates := preload("res://generation/templates.gd")
const Player := preload("res://player/player.gd")
const TYPES := [
	"basic", "gap", "spikes", "moving", "crumbling", "laser",
	"conveyor", "wind", "rotating", "boss",
]
const FOOT_RADIUS := 7.0
const AIM_ERROR := 2.0
const EDGE := 20
const MAX_PUSH := 18
const TICK := 1.0 / 60.0


static func validate(config: Dictionary) -> String:
	if not config.get("steps") is Array or config.steps.size() != 5:
		return "expected five intermediate ledges"
	var speed: float = config.get("speed", 0)
	var window: float = config.get("window", 0)
	if not is_finite(speed) or speed < 1 or speed > 1.3 or not is_finite(window) or window < 1:
		return "unsafe timing"
	if config.get("kind") not in TYPES:
		return "unknown floor type"
	var previous := Templates.DOOR_X
	var rotating := false
	for i in range(6):
		if i < 5 and not config.steps[i] is Dictionary:
			return "invalid platform at %d" % i
		var step: Dictionary = config.steps[i] if i < 5 else {
			"x": Templates.DOOR_X, "width": Templates.DOOR_WIDTH, "mechanic": "basic", "side": 1,
		}
		if not step.get("x") is int or not step.get("width") is int or step.get("side") not in [-1, 1]:
			return "invalid platform at %d" % i
		var kind: String = step.get("mechanic", "")
		if kind not in TYPES:
			return "unknown obstacle at %d" % i
		var dx: int = step.x - previous
		var moving := kind in ["moving", "rotating"]
		var sway := 10 if moving else 0
		var half: float = step.width / 2.0
		if step.width <= 0 or step.x - half - sway < 0 or step.x + half + sway > 360:
			return "platform outside tower at %d" % i
		var edge := 0 if moving or kind in ["basic", "gap"] else EDGE
		if half - sway - edge < FOOT_RADIUS + AIM_ERROR:
			return "no permanent landing zone at %d" % i
		# Active edges must be beyond the center, never across the approach.
		if edge and dx * step.side <= 0:
			return "obstacle blocks approach at %d" % i
		var error := jump_error(dx, Templates.RISE, rotating, kind == "rotating", speed)
		if not error.is_empty():
			return "%s at %d" % [error, i]
		previous = step.x
		rotating = kind == "rotating"
	return ""


# Aim at the fixed world-space center, not the moving coin. Use the highest
# possible target and lowest launch point, and lose one input tick to takeoff.
static func jump_error(dx: int, rise: int, source_rotates: bool, target_rotates: bool, speed: float) -> String:
	var sweep := (3 if source_rotates else 0) + (3 if target_rotates else 0)
	if rise - sweep <= 12:
		return "swept platform overlap"
	var height := rise + sweep
	var up := -Player.JUMP_VELOCITY - (6 * speed if source_rotates else 0.0)
	var y := 0.0
	var ticks := 0
	while up > 0:
		y += up * TICK
		up -= Player.GRAVITY * TICK
		ticks += 1
	if y < height:
		return "unreachable rise"
	while y > height:
		y += up * TICK
		up -= Player.GRAVITY * TICK
		ticks += 1
	var reach := (ticks - 1) * TICK * (Player.SPEED * Player.AIR_CONTROL - MAX_PUSH)
	if absi(dx) + AIM_ERROR > reach:
		return "unreachable span"
	return ""
