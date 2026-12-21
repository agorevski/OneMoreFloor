extends Control

const Player := preload("res://player/player.gd")
const SLOP := 9.0
const TAP_MS := 320
const KEYS := {KEY_LEFT: -1, KEY_A: -1, KEY_RIGHT: 1, KEY_D: 1}
const JUMP_KEYS := [KEY_SPACE, KEY_UP, KEY_W]

var player: Player
var _touches := {}
var _keys := {}
var _coast := 0.0
var _flick := 0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	player.died.connect(clear)
	visibility_changed.connect(clear)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_PAUSED:
		clear()


func clear() -> void:
	_touches.clear()
	_keys.clear()
	_coast = 0
	if is_instance_valid(player):
		player.direction = 0
		player.jump_released()


func _physics_process(delta: float) -> void:
	if _coast > 0:
		_coast -= delta
		if _coast <= 0:
			_steer()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or player.dead:
		return
	if event is InputEventKey:
		if event.echo:
			return
		if event.keycode in JUMP_KEYS:
			if event.pressed:
				player.jump_pressed()
			else:
				player.jump_released()
		elif KEYS.has(event.keycode):
			_keys[event.keycode] = KEYS[event.keycode] if event.pressed else 0
			_coast = 0
			_steer()
	elif event is InputEventScreenTouch and event.pressed and not event.canceled:
		_touches[event.index] = {start = event.position, anchor = event.position.x,
			time = Time.get_ticks_msec(), direction = 0, tap = true}


# Finish captured gestures even if the finger ends over the menu button.
func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenDrag or event is InputEventScreenTouch):
		return
	if not _touches.has(event.index):
		return
	var touch: Dictionary = _touches[event.index]
	var offset: Vector2 = event.position - touch.start
	if offset.length() >= SLOP:
		touch.tap = false
	var dx: float = event.position.x - touch.anchor
	if absf(dx) >= SLOP and (touch.direction != 0 or absf(offset.x) > absf(offset.y)):
		touch.direction = signi(int(dx))
		_coast = 0
	if dx * touch.direction > 0:
		touch.anchor = event.position.x
	if event is InputEventScreenTouch and (not event.pressed or event.canceled):
		_touches.erase(event.index)
		var elapsed := Time.get_ticks_msec() - int(touch.time)
		if not event.canceled:
			if touch.tap and elapsed <= TAP_MS:
				player.jump_pressed()
			elif touch.direction != 0 and elapsed < 160:
				# Give a short flick enough travel to register between physics ticks.
				_flick = touch.direction
				_coast = 0.16 - elapsed / 1000.0
	_steer()


func _steer() -> void:
	var direction := _flick if _coast > 0 else 0
	for touch in _touches.values():
		if touch.direction != 0:
			direction = touch.direction
	for key in _keys.values():
		direction += key
	player.direction = clampi(direction, -1, 1)
