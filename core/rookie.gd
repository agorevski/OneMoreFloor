extends Node2D

const Characters := preload("res://player/characters.gd")
const Player := preload("res://player/player.gd")

enum Pose { IDLE, RUN, JUMP, FALL, DEATH }

var _style := Characters.definition("Rookie")
var _pose := Pose.IDLE
var _frame := 0
var _elapsed := 0.0
@onready var _player := get_parent() as Player


func set_character(character: String) -> void:
	_style = Characters.definition(character)
	_elapsed = 0
	_frame = 0
	queue_redraw()


func _current_pose() -> Pose:
	if not _player:
		return Pose.IDLE
	if _player.dead:
		return Pose.DEATH
	if not _player.is_on_floor():
		return Pose.JUMP if _player.velocity.y < 0 else Pose.FALL
	return Pose.RUN if _player.velocity.x != 0 else Pose.IDLE


func _process(delta: float) -> void:
	var pose := _current_pose()
	if pose != _pose:
		_pose = pose
		_elapsed = 0
		_frame = 0
		queue_redraw()
	_elapsed += delta
	var frame := int(_elapsed * (2 if pose == Pose.IDLE else 10))
	frame = mini(frame, 4) if pose == Pose.DEATH else frame % 4
	if frame != _frame:
		_frame = frame
		queue_redraw()


func _draw() -> void:
	var bob := 0
	var left := Vector2i(0, 7)
	var right := Vector2i(8, 7)
	var back := Vector2i(1, 10)
	var front := Vector2i(5, 10)
	var beat := _frame % 2
	match _pose:
		Pose.IDLE:
			bob = beat
			left.y += beat
			right.y += beat
		Pose.RUN:
			bob = -beat
			var stride := 1 if _frame < 2 else -1
			left.y += stride
			right.y -= stride
			back += Vector2i(-stride, -beat)
			front += Vector2i(stride, beat - 1)
		Pose.JUMP:
			right.y = 3 + beat
			back += Vector2i(-1, -1)
			front += Vector2i(1, -2)
		Pose.FALL:
			left.y = 4 + beat
			right.y = 4 - beat
			back.x -= 1
			front.x += 1
		Pose.DEATH:
			bob = _frame * 2
			left.y = mini(7 + _frame, 10)
			right.y = left.y

	# Ink the silhouette before filling it so adjoining pixels share one contour.
	for outline in [true, false]:
		_scarf(mini(6 + bob, 9), outline)
		for y in _style.pixels.size():
			var row: String = _style.pixels[y]
			for x in row.length():
				if row[x] != ".":
					_pixel(Vector2i(x, mini(y + bob, 9)), row[x], outline)
		for hand in [left, right]:
			_pixel(hand, _style.hand, outline)
			_pixel(hand + Vector2i.DOWN, "n", outline)
		for boot in [back, front]:
			_pixel(boot + Vector2i.UP, "d", outline, 2)
			_pixel(boot, _style.foot, outline, 3)
			_pixel(boot, "n", outline)


func _scarf(neck: int, outline: bool) -> void:
	var length := 8 if _pose in [Pose.RUN, Pose.JUMP, Pose.FALL] else 6
	var wave := [0, -1, -1, 0, 0, 1, 1, 0]
	for i in length:
		var y := neck + int(wave[(i + _frame * 2) % wave.size()])
		if _pose == Pose.FALL:
			y -= i / 2
		elif _pose == Pose.IDLE or _pose == Pose.JUMP:
			y += i / 3
		var tip := Vector2i(1 - i, mini(y, 9))
		_pixel(tip, "h" if i == length - 2 else "r", outline)
		if i < length - 1:
			_pixel(tip + Vector2i.DOWN, "c", outline)


func _pixel(at: Vector2i, color: String, outline: bool, width := 1) -> void:
	var rect := Rect2(at.x * 2 - 9, at.y * 2 - 22, width * 2, 2)
	if outline:
		draw_rect(rect.grow(1), Characters.PALETTE.d)
	else:
		draw_rect(rect, Characters.PALETTE[color])
