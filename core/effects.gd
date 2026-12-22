extends Node2D

const FloorScene := preload("res://core/floor.gd")
const MINT := Color("74ffca")
const GOLD := Color("ffdd43")
const ICE := Color("8ceaff")
const LIFETIME := 0.34

@onready var game = get_parent()
@onready var run = game.score
var bursts: Array[Dictionary] = []
var shake := 0.0
var protected := false
var center := Vector2.ZERO


func _ready() -> void:
	z_index = 2
	game.coin_collected.connect(_pickup)
	game.floor_completed.connect(_gate)
	game.run_ended.connect(_death)


func _reduced() -> bool:
	return not game.tuning and game.progress.data.settings["Reduce motion"]


func _pickup() -> void:
	_burst(game.player.position + Vector2.UP * 12, GOLD, 6)


func _gate(number: int) -> void:
	_burst(game.floors[number].position + FloorScene.EXIT + Vector2.UP * 18, MINT, 16)
	if not _reduced():
		shake = 0.09


func _death() -> void:
	if not _reduced():
		shake = 0.16


func _burst(at: Vector2, color: Color, count: int) -> void:
	if bursts.size() >= 8:
		bursts.pop_front()
	bursts.append({"at": at, "color": color, "count": count, "age": 0.0})


func _process(delta: float) -> void:
	var redraw := protected or not bursts.is_empty()
	if run != game.score:
		run = game.score
		bursts.clear()
		shake = 0.0
		protected = false
	var shield: bool = not game.tuning and (game.progress.shield or game.aegis)
	if protected and not shield:
		_burst(center, ICE, 12)
		shake = 0.12
	protected = shield
	center = game.player.position + Vector2.UP * 11
	shake = 0.0 if _reduced() else maxf(shake - delta, 0.0)
	if shake > 0.0:
		game.camera.offset = Vector2(sin(shake * 130), cos(shake * 170)).round() * ceilf(shake * 16)
	elif game.camera.offset != Vector2.ZERO:
		game.camera.offset = Vector2.ZERO
	for i in range(bursts.size() - 1, -1, -1):
		bursts[i].age += delta
		if bursts[i].age >= LIFETIME:
			bursts.remove_at(i)
	if redraw or protected:
		queue_redraw()


func _draw() -> void:
	if protected:
		for i in 32:
			var pixel := (center + Vector2.from_angle(i * TAU / 32) * 16).round()
			draw_rect(Rect2(pixel - Vector2.ONE, Vector2(3, 3)), Color.WHITE if i in [21, 22] else ICE)
	for burst in bursts:
		var t: float = burst.age / LIFETIME
		var radius: float = 14.0 if _reduced() else 8.0 + (2.0 - t) * t * (burst.count * 2)
		for i in burst.count:
			var ray := Vector2.from_angle(i * TAU / burst.count)
			var point: Vector2 = burst.at + ray * radius * (1.0 if i % 2 else 0.75)
			var tint := Color(Color.WHITE if i % 3 == 0 else burst.color, 1.0 - t)
			draw_rect(Rect2(point.round(), Vector2(3, 3)), tint)
