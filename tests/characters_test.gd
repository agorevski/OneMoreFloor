extends SceneTree

const Player := preload("res://player/player.gd")
const Hero := preload("res://core/rookie.gd")
const Floor := preload("res://core/floor.gd")
const Characters := preload("res://player/characters.gd")

var player := Player.new()
var hero := Hero.new()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _step(count := 1) -> void:
	for i in count:
		player._physics_process(1.0 / 60)
		hero._process(1.0 / 60)


func _spawn(character: String, jump := 0, air := 0) -> void:
	player.configure(character, jump, air)
	hero.set_character(character)
	player.reset_at(Vector2.ZERO)
	_step(2)


func _run() -> void:
	var floor_node := Floor.new()
	floor_node.add_platform(Vector2.ZERO, 120)
	root.add_child(floor_node)
	root.add_child(player)
	player.add_child(hero)
	player.set_physics_process(false)
	hero.set_process(false)
	await physics_frame

	var sprites := []
	for character in ["Rookie", "Ninja", "Robot", "Ghost", "Astronaut", "Wizard"]:
		_spawn(character)
		var pixels: Array = hero._style.pixels
		_check(not sprites.has(pixels), "Distinct silhouette: " + character)
		sprites.append(pixels)
		for row in pixels:
			_check(row.length() == 9, "Sprite width: " + character)
			for pixel in row:
				_check(pixel == "." or Characters.PALETTE.has(pixel), "Missing color: " + pixel)
		_check(hero._pose == Hero.Pose.IDLE, "Idle after respawn")
		player.direction = 1
		_step(8)
		_check(hero._pose == Hero.Pose.RUN and hero._frame != 0, "Running animation")
		player.jump_pressed()
		_step()
		_check(hero._pose == Hero.Pose.JUMP, "Rising animation")
		var launch := -366 if character == "Astronaut" else -360
		_check(player.velocity.y == launch, "Launch: " + character)
		_step(25)
		_check(hero._pose == Hero.Pose.FALL, "Falling animation")
		var air := 0.89 if character == "Ninja" else 0.85
		_check(is_equal_approx(player.velocity.x, Player.SPEED * air), "Air: " + character)
		_check(player.extra_magnet == (5 if character == "Robot" else 0), "Magnet: " + character)
		_check(player.extra_start == (1 if character == "Wizard" else 0), "Start: " + character)
		player.die()
		_step(30)
		_check(hero._pose == Hero.Pose.DEATH and hero._frame > 0, "Death animation")

	for character in ["Ghost", "Rookie"]:
		_spawn(character)
		player.position.x = 100
		_step(8)
		player.jump_pressed()
		_step()
		_check((player.velocity.y < 0) == (character == "Ghost"), "Ledge grace: " + character)
		player.reset_at(Vector2(0, -9))
		player.jump_pressed()
		_step(9)
		_check((player.velocity.y < 0) == (character == "Rookie"), "Input buffer: " + character)

	_spawn("Astronaut", 3, 3)
	player.direction = 1
	player.jump_pressed()
	_step(2)
	_check(player.velocity.y < -359, "Jump upgrade stacks with passive")
	_check(is_equal_approx(player.velocity.x, Player.SPEED * 0.91), "Air upgrade")
	_spawn("unknown", -1, -1)
	_check(hero._style == Characters.definition("Rookie"), "Unknown character fallback")
	player.jump_pressed()
	_step()
	_check(player.velocity.y == Player.JUMP_VELOCITY, "Configuration resets on switch")
	print("Character tests: %d failures" % failures)
	quit(int(failures > 0))
