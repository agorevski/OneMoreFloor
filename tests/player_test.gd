extends SceneTree

const Player := preload("res://player/player.gd")
const Controls := preload("res://player/controls.gd")
const Floor := preload("res://core/floor.gd")

var player := Player.new()
var controls := Controls.new()
var failures := 0
var deaths := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _step(count := 1) -> void:
	for i in count:
		player._physics_process(1.0 / 60)


func _spawn() -> void:
	player.reset_at(Vector2.ZERO)
	_step(2)
	_check(player.is_on_floor(), "Spawn should settle on the ledge")


func _run() -> void:
	var stage := Floor.new()
	stage.add_platform(Vector2.ZERO, 120)
	stage.add_platform(Vector2(85, -50), 64)
	stage.hazard_hit.connect(player.die)
	root.add_child(stage)
	root.add_child(player)
	player.set_physics_process(false)
	player.died.connect(func(): deaths += 1)
	controls.player = player
	root.add_child(controls)
	await physics_frame

	_spawn()
	player.jump_pressed()
	_step(23)
	_check(absf(player.position.y + 71) < 1, "Held jump apex: %s" % player.position)
	_step(25)
	_check(player.is_on_floor(), "Held jump should land without auto-repeat")
	player.jump_released()
	player.jump_pressed()
	player.jump_released()
	_step(11)
	_check(absf(player.position.y + 16) < 1, "A quick tap should cut the jump")

	_spawn()
	player.direction = 1
	_step(10)
	_check(is_equal_approx(player.position.x, 30), "Ground speed")
	player.jump_pressed()
	_step(21)
	_check(absf(player.position.x - 84) < 0.1, "Air steering speed")
	player.direction = 0
	_step(18)
	_check(player.is_on_floor() and absf(player.position.y + 50) < 1, "Land on upper ledge")

	for delay in [4, 9]:
		_spawn()
		player.direction = -1
		_step(24)
		_check(not player.is_on_floor(), "Walk off the edge")
		_step(delay)
		player.jump_pressed()
		_step()
		_check((player.velocity.y < 0) == (delay == 4), "Coyote delay %s" % delay)

	for height in [2, 30]:
		player.reset_at(Vector2(0, -height))
		player.jump_pressed()
		_step(17)
		_check((player.velocity.y < 0) == (height == 2), "Buffer from height %s" % height)

	_spawn()
	_touch(2, 150, true)
	_drag(2, 185)
	_touch(5, 280, true)
	_touch(5, 280, false)
	_step()
	_check(player.velocity.x > 0 and player.velocity.y < 0, "Two-finger jump")
	_step(17)
	_check(player.direction == 1 and player.position.y < -50, "Tap clears a ledge")
	_touch(2, 185, false)
	controls.clear()

	_spawn()
	_touch(3, 220, true)
	_drag(3, 180)
	_step()
	_check(player.velocity.x < 0 and player.velocity.y == 0, "Swipe without jump")
	_drag(3, 196)
	_check(player.direction == 1, "Reverse without crossing origin")
	_touch(3, 196, false)
	controls._physics_process(0.2)
	_step()
	_check(player.direction == 0 and player.velocity.y == 0, "Swipe ends without jumping")
	_touch(4, 100, true)
	controls.clear()
	_touch(4, 100, false)
	_step()
	_check(player.velocity.y == 0, "Interrupted tap ignored")

	_spawn()
	var key := InputEventKey.new()
	key.keycode = KEY_D
	key.pressed = true
	controls._unhandled_input(key)
	key.keycode = KEY_SPACE
	controls._unhandled_input(key)
	_step()
	_check(player.velocity.x > 0 and player.velocity.y < 0, "Keyboard jump while running")
	controls.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_step()
	_check(player.velocity.x == 0 and player.velocity.y > -180, "Focus loss releases inputs")

	_spawn()
	stage.spikes.append(Vector2.ZERO)
	stage.check_player(player)
	stage.check_player(player)
	_step()
	_check(player.dead and deaths == 1 and player.velocity == Vector2.ZERO, "Spike death once")
	_spawn()
	_check(not player.dead, "Respawn")
	print("Player tests: %d failures" % failures)
	quit(int(failures > 0))


func _touch(index: int, x: float, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = Vector2(x, 270)
	event.pressed = pressed
	controls._input(event)
	controls._unhandled_input(event)


func _drag(index: int, x: float) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = index
	drag.position = Vector2(x, 270)
	controls._input(drag)
