extends CharacterBody2D

signal died
signal jumped

const Characters := preload("res://player/characters.gd")

const SPEED := 180.0
const AIR_CONTROL := 0.85
const JUMP_VELOCITY := -360.0
const GRAVITY := 950.0
const MAX_FALL_SPEED := 600.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.12
const CUT_VELOCITY := -165.0

var direction := 0.0
var dead := false
var extra_magnet := 0.0
var extra_start := 0
var air_jump := false
var _jump := JUMP_VELOCITY
var _air := AIR_CONTROL
var _coyote_time := COYOTE_TIME
var _jump_buffer := JUMP_BUFFER
var _grounded := false
var _grace := 0.0
var _buffer := 0.0
var _held := false


func _init() -> void:
	collision_layer = 2
	collision_mask = 1
	var box := RectangleShape2D.new()
	box.size = Vector2(14, 22)
	var collider := CollisionShape2D.new()
	collider.shape = box
	collider.position.y = -11
	add_child(collider)


func configure(character: String, jump_level: int, air_level: int) -> void:
	var stats := Characters.definition(character)
	_jump = JUMP_VELOCITY - 3.0 * clampi(jump_level, 0, 3) - stats.get("jump", 0.0)
	_air = AIR_CONTROL + 0.02 * clampi(air_level, 0, 3) + stats.get("air", 0.0)
	_coyote_time = COYOTE_TIME + stats.get("grace", 0.0)
	_jump_buffer = JUMP_BUFFER + stats.get("buffer", 0.0)
	extra_magnet = stats.get("magnet", 0.0)
	extra_start = stats.get("start", 0)


func jump_pressed() -> void:
	if not dead:
		_buffer = _jump_buffer
		_held = true


func jump_released() -> void:
	_held = false


func _physics_process(delta: float) -> void:
	if dead:
		return
	velocity.x = clampf(direction, -1, 1) * SPEED * (1.0 if _grounded else _air)
	if _buffer > 0 and (_grace > 0 or air_jump):
		if _grace <= 0:
			air_jump = false
		velocity.y = _jump
		_buffer = 0
		_grace = 0
		jumped.emit()
	else:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	if not _held:
		velocity.y = maxf(velocity.y, CUT_VELOCITY)
	move_and_slide()
	_grounded = is_on_floor()
	_grace = _coyote_time if _grounded else maxf(0, _grace - delta)
	_buffer = maxf(0, _buffer - delta)


func die() -> void:
	if dead:
		return
	dead = true
	velocity = Vector2.ZERO
	died.emit()


func reset_at(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	direction = 0
	dead = false
	_grounded = false
	_grace = 0
	_buffer = 0
	_held = false
	reset_physics_interpolation()
