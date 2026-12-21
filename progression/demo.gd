extends Control

const Rookie := preload("res://core/rookie.gd")
const MINT := Color("74ffca")
const GOLD := Color("ffce64")
const STEPS := [
	"Tap and lift to jump.",
	"Swipe right or left to steer.",
	"Hold to move. Drag back to turn.",
	"Still steering? Tap with a second\nfinger to jump again.",
]
const SECONDS := 2.0

var _hero := Rookie.new()
var _captions: Array[Label] = []
var _time := 0.0
var _still := false


func _ready() -> void:
	custom_minimum_size = Vector2(336, 426)
	_hero.scale = Vector2(2, 2)
	add_child(_hero)
	for i in STEPS.size():
		var label := Label.new()
		label.position = Vector2(6, 247 + i * 42)
		label.text = "%d.  %s" % [i + 1, STEPS[i]]
		label.add_theme_font_size_override("font_size", 15)
		add_child(label)
		_captions.append(label)


func play(character: String, reduced: bool) -> void:
	_hero.set_character(character)
	_hero.set_process(false)
	_still = reduced
	replay()


func replay() -> void:
	_time = 0
	set_process(not _still)
	_update_pose()


func _process(delta: float) -> void:
	_time = minf(_time + delta, SECONDS * STEPS.size())
	if _time >= SECONDS * STEPS.size():
		set_process(false)
	_update_pose()


func _update_pose() -> void:
	var step := int(_time / SECONDS)
	for i in _captions.size():
		var active := not _still and step == i
		_captions[i].self_modulate = MINT if active else Color.WHITE
	# Lift the tap before starting a fresh drag. Keep that drag held for the second jump.
	var jump := clampf((_time - 0.25) / 3.1, 0, 1)
	if _time >= 6:
		jump = clampf((_time - 6.25) / 1.65, 0, 1)
	var x := 110.0 + 55 * clampf(_time - 2.1, 0, 2.9) - 67 * maxf(_time - 5.1, 0)
	_hero.position = Vector2(x, 140 - 288 * jump * (1 - jump)).round()
	_hero.scale.x = -2 if _time >= 5.1 else 2
	if _still:
		_hero.position = Vector2(168, 80)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 336, 232), Color("272749"))
	for x in range(16, 320, 16):
		draw_rect(Rect2(x, 140, 15, 10), Color("746397"))
	draw_rect(Rect2(16, 140, 304, 4), MINT)
	if _still:
		_arrow(112, -1)
		_arrow(112, 1)
		_finger(112, MINT)
		_finger(260, GOLD)
	elif _time < 2:
		if _time < 0.25:
			_finger(168, MINT)
		else:
			draw_arc(Vector2(168, 194), 21, 0, TAU, 32, MINT, 2)
		draw_string(get_theme_default_font(), Vector2(201, 200), "TAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MINT)
	elif _time < 8:
		var x := 100.0 + 70 * smoothstep(2, 2.8, _time) - 70 * smoothstep(5, 5.8, _time)
		_arrow(x, 1 if _time < 5 else -1)
		_finger(x, MINT)
		if _time >= 6 and _time < 6.25:
			_finger(260, GOLD)
		elif _time >= 6.25:
			draw_arc(Vector2(260, 194), 20, 0, TAU, 32, GOLD, 2)


func _finger(x: float, tint: Color) -> void:
	draw_circle(Vector2(x, 194), 17, tint, false, 3)
	draw_circle(Vector2(x, 194), 10, tint)


func _arrow(x: float, direction: int) -> void:
	var tip := Vector2(x + direction * 68, 194)
	draw_line(Vector2(x + direction * 24, 194), tip, MINT, 4)
	var back := tip - Vector2(direction * 12, 0)
	draw_polyline(PackedVector2Array([back + Vector2.UP * 12, tip, back + Vector2.DOWN * 12]), MINT, 4)
