extends SceneTree

const FloorScene := preload("res://core/floor.gd")
const Encounter := preload("res://core/encounter.gd")
const Player := preload("res://player/player.gd")

var player := Player.new()
var level: FloorScene
var encounter: Encounter
var hits := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _take_hit() -> void:
	hits += 1


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _start(number: int) -> void:
	if level:
		level.free()
	hits = 0
	level = FloorScene.new()
	level.setup(number, 933)
	level.position.y = -FloorScene.RISE * (number - 1)
	root.add_child(level)
	encounter = Encounter.new()
	level.add_child(encounter)
	encounter.setup(self, level, number)
	player.reset_at(level.to_global(FloorScene.ENTRY))


func _step(feet: Vector2, seconds := 1.0 / 60) -> void:
	player.global_position = level.to_global(feet)
	encounter.tick(seconds)


func _run() -> void:
	root.add_child(player)
	player.set_physics_process(false)
	_start(1)
	_check(encounter.can_exit() and encounter.hint.is_empty(), "Ordinary floor stays clear")

	_start(2)
	encounter.tick(20)
	_step(Vector2(220, 0), 2)
	await process_frame
	paused = true
	encounter.tick(30)
	paused = false
	_check(hits == 0, "Spawn, grace period and pause must be safe")
	encounter.tick(2)
	encounter.tick(1)
	_check(hits == 1, "Rising lava should hit once")
	encounter.reset_after_hit()
	_step(FloorScene.ENTRY, 20)
	_step(FloorScene.EXIT, 10)
	_check(hits == 1 and encounter.can_exit(), "Respawn restores grace and permits escape")

	_start(3)
	_step(level.platforms[1].position)
	await process_frame
	_step(level.platforms[1].position)
	_check(not encounter.can_exit() and "1/2" in encounter.hint, "Runes are unique")
	encounter.reset_after_hit()
	_step(level.platforms[3].position)
	_check(encounter.can_exit(), "A shield save keeps the first rune")

	_start(4)
	var lane := Vector2(180, -100)
	_step(lane, 1)
	await process_frame
	_check(hits == 0, "Warning is harmless")
	_step(lane + Vector2.UP * 50, 0.9)
	_check(hits == 0, "Leaving the aimed lane dodges the sweep")
	_step(lane, 2)
	_step(lane, 1.9)
	_check(hits == 1, "The return sweep hits its marked lane")

	_start(5)
	_step(lane, 1.9)
	await process_frame
	_check(hits == 1 and not encounter.can_exit(), "Boss attacks before defeat")
	encounter.reset_after_hit()
	for i in [0, 2, 4]:
		_check(not encounter.can_exit(), "Each boss core is required")
		_step(level.platforms[i].position)
	_step(lane, 1.9)
	_check(encounter.can_exit() and hits == 1, "Defeated boss stops attacking")

	_start(10)
	_step(FloorScene.EXIT)
	_check(not encounter.can_exit(), "Missing cores keeps the gate closed")
	for x in [36, -36, 36]:
		_step(FloorScene.EXIT + Vector2(x, 0))
	_check(encounter.can_exit(), "Missed objectives are recoverable without descending")
	print("Encounter tests: %d failures" % failures)
	quit(int(failures > 0))
