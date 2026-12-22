extends Node2D

const Ledge := preload("res://core/obstacles.gd")
const FloorScene := preload("res://core/floor.gd")
const BOSS := 0
const FLOOD := 2
const RUNES := 3
const SWEEP := 4
const GRACE := 2.5
const AIM_TIME := 1.2
const FLIGHT := 1.4
const REST := 1.1
const EYE := [
	"##...........##",
	"#v#...###...#v#",
	"#pv###vgv###vp#",
	".#pgvvvvvvvgp#.",
	".#vvpppppppvv#.",
	"##p#########p##",
	"#vp#rrwwwrr#pv#",
	"#gp#rwrr#wr#pg#",
	"#vp#rrwwwrr#pv#",
	".#vp#######pv#.",
	"..#gppvvvppg#..",
	".#p##pgpgp##p#.",
	".##..##g##..##.",
	".......#.......",
]

var hint: String = ""
var _game
var _level: FloorScene
var _kind: int
var _targets: Array[Ledge] = []
var _recalled := false
var _warden: Sprite2D
var _started := false
var _hit := false
var _time := 0.0
var _lane := 0.0
var _from_left := true


func setup(game, level: FloorScene, number: int) -> void:
	_game = game
	_level = level
	_kind = number % 5
	if _kind == RUNES:
		_targets.assign([level.platforms[1], level.platforms[3]])
	elif _kind == BOSS:
		_targets.assign([level.platforms[0], level.platforms[2], level.platforms[4]])
		_warden = _make_warden()
		add_child(_warden)
	reset_after_hit()


func can_exit() -> bool:
	return _targets.is_empty()


func reset_after_hit() -> void:
	# Keep earned objectives, but never resume an attack in progress.
	_started = false
	_hit = false
	_recalled = false
	_time = 0
	_from_left = true
	if _warden:
		_warden.position = Vector2(20, -110)
	_update_hint()
	queue_redraw()


func tick(delta: float) -> void:
	if not can_process() or _hit or _game.player.dead or _level.cleared:
		return
	var feet := _level.to_local(_game.player.global_position)
	if not can_exit():
		# The camera only climbs. Recover missed targets at alternating gate posts.
		_recalled = _recalled or feet.y <= FloorScene.EXIT.y + 2
		var body := Rect2(feet - Vector2(7, 22), Vector2(14, 22))
		for i in _visible_count():
			if body.grow(10).has_point(_target_position(i)):
				_targets.remove_at(i)
				if _warden:
					_warden.visible = not can_exit()
				break
		_update_hint()
		queue_redraw()
	if _kind == SWEEP or (_kind == BOSS and not can_exit()) or _kind == FLOOD:
		if not _started:
			if feet.distance_to(FloorScene.ENTRY) < 32:
				return
			_started = true
			_aim(feet)
		var pace := 1.0 if _level.config.difficulty <= 2 else float(_level.config.speed)
		_time += delta * pace
		var danger := feet.y >= _surface() if _kind == FLOOD else _sweep(feet)
		_update_hint()
		queue_redraw()
		if danger:
			_hit = true
			_game._take_hit()


func _visible_count() -> int:
	return mini(1, _targets.size()) if _recalled else _targets.size()


func _target_position(i: int) -> Vector2:
	if _recalled:
		return FloorScene.EXIT + Vector2(36 if _targets.size() % 2 else -36, -14)
	return _targets[i].position + Vector2.UP * 15


func _surface() -> float:
	return 24.0 - maxf(0, _time - GRACE) * 26


func _aim(feet: Vector2) -> void:
	_lane = clampf(snappedf(feet.y, 50), -300, 0) - 11
	if _warden:
		_warden.position.y = _lane


func _shot_x() -> float:
	var x := lerpf(20, 340, (_time - AIM_TIME) / FLIGHT)
	return x if _from_left else 360 - x


func _sweep(feet: Vector2) -> bool:
	if _time >= AIM_TIME + FLIGHT + REST:
		_time = 0
		if not _warden:
			_from_left = not _from_left
		_aim(feet)
	if _time < AIM_TIME or _time >= AIM_TIME + FLIGHT:
		return false
	return absf(feet.x - _shot_x()) < 15 and absf(feet.y - 11 - _lane) < 18


func _update_hint() -> void:
	match _kind:
		FLOOD:
			hint = "Lava rises after you move"
			if _started:
				hint = "Lava incoming!" if _time < GRACE else "Lava rising! Climb!"
		RUNES, BOSS:
			if can_exit():
				hint = "Boss down! Gate open" if _warden else "Gate open!"
			elif _recalled:
				hint = "Touch the gate marks: %d left" % _targets.size()
			elif _warden:
				hint = "Dodge & hit red cores %d/3" % (3 - _targets.size())
			else:
				hint = "Touch blue runes %d/2" % (2 - _targets.size())
		SWEEP:
			hint = "Jump over the fireball!"
			if _started and _time < AIM_TIME:
				hint = "Leave the marked lane!"


func _make_warden() -> Sprite2D:
	var colors := {"#": Ledge.INK, "v": Color("b08cff"), "p": Color("65389c"),
			"g": Ledge.AMBER, "r": Ledge.DANGER, "w": Color.WHITE}
	var pixels := Image.create(15, EYE.size(), false, Image.FORMAT_RGBA8)
	for y in EYE.size():
		for x in EYE[y].length():
			pixels.set_pixel(x, y, colors.get(EYE[y][x], Color.TRANSPARENT))
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(pixels)
	sprite.scale = Vector2(2, 2)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


func _draw() -> void:
	if not can_exit():
		var lock := FloorScene.EXIT + Vector2.UP * 15
		draw_rect(Rect2(lock - Vector2(9, 8), Vector2(18, 16)), Ledge.INK)
		draw_rect(Rect2(lock - Vector2(4, 11), Vector2(8, 9)), Ledge.AMBER, false, 2)
		draw_rect(Rect2(lock - Vector2(7, 4), Vector2(14, 10)), Ledge.AMBER)
		draw_rect(Rect2(lock - Vector2(1, 2), Vector2(3, 6)), Ledge.INK)
		for i in _visible_count():
			_draw_target(_target_position(i))
	if _kind == FLOOD:
		_draw_lava()
	elif _started and (_kind == SWEEP or (_warden and not can_exit())):
		_draw_attack()


func _draw_target(center: Vector2) -> void:
	var color := Ledge.DANGER if _warden else Color("58ceff")
	draw_circle(center, 15, Color(color, 0.24))
	# Leave the coin at the center visible.
	for side in [-1, 1]:
		for j in 6:
			var offset := Vector2(side * (11 - 2 * j), 2 * j)
			for point in [center + offset, center + offset * Vector2(1, -1)]:
				draw_rect(Rect2(point - Vector2(2, 2), Vector2(5, 5)), Ledge.INK)
				draw_rect(Rect2(point - Vector2.ONE, Vector2(3, 3)), color)
		draw_rect(Rect2(center + Vector2(side * 11 - 1, -2), Vector2(2, 4)), Color.WHITE)
	if _warden or _recalled:
		draw_circle(center, 6, color)
		draw_circle(center, 3, Color.WHITE)


func _draw_lava() -> void:
	var y := roundf(_surface())
	draw_rect(Rect2(0, y, 360, 520 - y), Color("c72c51ca"))
	draw_rect(Rect2(0, y, 360, 6), Ledge.AMBER)
	for x in range(0, 360, 12):
		var wave := roundf(2 * sin(x + _time * 6))
		draw_rect(Rect2(x, y + wave, 12, 3), Color("fff79b"))
		draw_rect(Rect2(x + 2, y + 8 - wave, 7, 4), Color("ff673e"))


func _draw_attack() -> void:
	if _time < AIM_TIME:
		draw_rect(Rect2(0, _lane - 8, 360, 16), Color("ff406542"))
		var direction := 1 if _from_left else -1
		for x in range(12, 360, 24):
			for j in 4:
				for side in [-1, 1]:
					draw_rect(Rect2(x - direction * 2 * j, _lane + side * j - 1, 3, 2), Ledge.AMBER)
	elif _time < AIM_TIME + FLIGHT:
		var center := Vector2(_shot_x(), _lane)
		draw_circle(center, 12, Color("ff406552"))
		draw_circle(center, 8, Ledge.DANGER)
		draw_circle(center, 6, Ledge.AMBER)
		draw_circle(center, 4, Color.WHITE)
