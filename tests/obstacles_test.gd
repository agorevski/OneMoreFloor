extends SceneTree

const Floor := preload("res://core/floor.gd")
const Player := preload("res://player/player.gd")

var stage := Floor.new()
var player := Player.new()
var failures := 0
var hits := 0
var misses := 0
var coins := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	stage.config = {"speed": 1.3, "window": 1.2}
	stage.hazard_hit.connect(func(): hits += 1)
	stage.near_miss.connect(func(): misses += 1)
	stage.coin_collected.connect(func(): coins += 1)
	var laser := stage.add_platform(Vector2.ZERO, 80, "laser")
	var boss := stage.add_platform(Vector2(100, 0), 80, "boss", -1)
	stage.add_platform(Vector2(200, 0), 80, "spikes")
	stage.add_platform(Vector2(300, 0), 80, "wind", -1)
	stage.add_platform(Vector2(400, 0), 80, "conveyor")
	var moving := stage.add_platform(Vector2(500, 0), 80, "moving")
	var rotating := stage.add_platform(Vector2(600, 0), 80, "rotating")
	var crumble := stage.add_platform(Vector2(700, 0), 80, "crumbling")
	moving.has_coin = true
	root.add_child(stage)
	root.add_child(player)
	player.set_physics_process(false)
	await physics_frame

	player.reset_at(Vector2(213, 0))
	stage.check_player(player)
	stage.check_player(player)
	_check(misses == 1 and hits == 0, "Near miss should pay once per hazard")
	player.reset_at(Vector2(230, 0))
	player.velocity.y = -120
	stage.check_player(player)
	_check(hits == 0, "Upward passage through spikes")
	player.velocity.y = 0
	stage.check_player(player)
	_check(hits == 1, "Spikes should hurt on landing")
	for zone in [laser, boss]:
		player.reset_at(zone.danger_zone().get_center())
		zone._physics_process(1.0)
		stage.check_player(player)
		_check(zone.warning and hits == 1, "Safe warning before discharge")
		zone._physics_process(0.3)
		player.reset_at(zone.position)
		stage.check_player(player)
		_check(hits == 1, "Center must stay safe")
	for zone in [laser, boss]:
		player.reset_at(zone.danger_zone().get_center())
		stage.check_player(player)
		zone._physics_process(0.5)
		stage.check_player(player)
	_check(hits == 3, "Timed edges must damage only during discharge")

	player.reset_at(Vector2(270, -16))
	stage.check_player(player)
	_check(is_equal_approx(player.position.x, 269.7), "Wind pushes in air at capped speed")
	player.reset_at(Vector2(430, -16))
	stage.check_player(player)
	_check(player.position.x == 430, "Belt cannot push in air")
	player.reset_at(Vector2(430, 0))
	player._physics_process(1.0 / 60)
	stage.check_player(player)
	_check(is_equal_approx(player.position.x, 430.3), "Belt pushes grounded rider")

	player.reset_at(Vector2(530, 0))
	stage.check_player(player)
	_check(coins == 0, "Ordinary pickup range")
	stage.magnet = 22
	stage.check_player(player)
	stage.check_player(player)
	_check(coins == 1, "Magnet extends radius and collects once")
	player.reset_at(moving.position)
	player.set_physics_process(true)
	for frame in 32:
		await physics_frame
	_check(moving.position.x > 508 and player.is_on_floor() and absf(player.position.x - moving.position.x) < 1, "Moving platform carries rider")
	player.reset_at(rotating.position)
	for frame in 60:
		await physics_frame
	_check(player.is_on_floor() and player.position.y < -1 and absf(player.position.y - rotating.position.y) < 1, "Orbiting ledge moves collision vertically")

	player.reset_at(Vector2(730, 0))
	await physics_frame
	stage.check_player(player)
	for frame in 68:
		await physics_frame
	_check(player.is_on_floor(), "Cracked edge survives initial landing")
	for frame in 16:
		await physics_frame
	_check(crumble.fragment.disabled and player.position.y > 5, "Cracked edge drops rider")
	player.reset_at(Vector2(700, 0))
	for frame in 112:
		await physics_frame
	_check(player.is_on_floor() and not crumble.fragment.disabled, "Safe center remains and edge restores")
	player.reset_at(Vector2(730, 0))
	await physics_frame
	_check(player.is_on_floor(), "Restored edge supports rider")

	var generated := Floor.new()
	generated.position.y = -2700
	generated.setup(10, 933)
	root.add_child(generated)
	generated.hazard_hit.connect(func(): hits += 1)
	player.set_physics_process(false)
	var encountered := false
	for ledge in generated.platforms:
		if ledge.mechanic == "boss":
			encountered = true
			ledge._physics_process(generated.config.window + 0.01)
			player.reset_at(generated.to_global(ledge.danger_zone().get_center()))
			generated.check_player(player)
			_check(hits == 4, "Generated boss damage respects floor offset")
			break
	_check(encountered, "Boss floor instantiates its encounter")
	print("Obstacle tests: %d failures" % failures)
	quit(int(failures > 0))
