extends AnimatableBody2D

const Atlas := preload("res://core/scenery/atlas.gd")
const LEDGES := preload("res://core/scenery/ledges.png")

const EDGE := 20.0
const CRACK_TIME := 1.2
const RESET_TIME := 2.0
const WARNING := 0.45
const DANGER := Color("ff4065")
const AMBER := Color("ffbc48")
const CYAN := Color("84f4de")
const INK := Color("100f29")
const STONE := [Color("423666"), Color("35315b"), Color("524677"), Color("383963")]
const MOSS := [Color("188476"), Color("30b687"), Color("419d79")]

var origin: Vector2
var width: int
var mechanic: String
var side: int
var speed: float
var window: float
var has_coin := false
var edge: Rect2
var active := false
var warning := false
var clock := 0.0
var crack_age := -1.0
var fragment: CollisionShape2D


func _init(top: Vector2, span: int, kind: String, direction: int, rate: float, safe: float) -> void:
	origin = top
	position = top
	if kind == "rotating":
		position.y += 3
	width = span
	mechanic = kind
	side = direction
	speed = rate
	window = safe
	edge = Rect2(Vector2(side * (width - EDGE) / 2, 0) - Vector2(EDGE / 2, 0), Vector2(EDGE, 12))
	var surface := Rect2(-width / 2.0, 0, width, 12)
	if mechanic == "crumbling":
		fragment = _collider(edge)
		surface.size.x -= EDGE
		if side < 0:
			surface.position.x += EDGE
	_collider(surface)
	process_physics_priority = -1


func _ready() -> void:
	set_physics_process(mechanic in ["moving", "rotating", "laser", "boss", "wind", "conveyor"])


func _collider(rect: Rect2) -> CollisionShape2D:
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.position = rect.get_center()
	collider.shape = shape
	collider.one_way_collision = true
	add_child(collider)
	return collider


func _physics_process(delta: float) -> void:
	clock += delta
	match mechanic:
		"moving", "rotating":
			var angle := clock * 2 * speed * side
			position = origin + Vector2(10 * sin(angle), 3 * cos(angle) if mechanic == "rotating" else 0.0)
		"crumbling":
			crack_age += delta
			if crack_age >= CRACK_TIME + RESET_TIME:
				crack_age = -1
				fragment.disabled = false
				set_physics_process(false)
			elif crack_age >= CRACK_TIME:
				fragment.disabled = true
			queue_redraw()
		"laser", "boss":
			var phase := fmod(clock, window + 0.65 / speed)
			active = phase >= window
			warning = not active and phase >= window - WARNING
			queue_redraw()
		"wind", "conveyor":
			queue_redraw()


func affect(player: CharacterBody2D, feet: Vector2) -> void:
	var local := feet - position
	if local.x < edge.position.x or local.x > edge.end.x:
		return
	var standing := player.is_on_floor() and absf(local.y) < 1
	if mechanic == "crumbling" and standing and crack_age < 0:
		crack_age = 0
		set_physics_process(true)
	var in_wind := mechanic == "wind" and local.y >= -28 and local.y <= 0
	if in_wind or (mechanic == "conveyor" and standing):
		var dx := side * minf(18, 14 * speed) * get_physics_process_delta_time()
		player.move_and_collide(Vector2(dx, 0))


func danger_zone() -> Rect2:
	return Rect2(position + edge.position - Vector2(0, 20), Vector2(EDGE, 20))


func _draw() -> void:
	var p := Rect2(-width / 2.0, 0, width, 12)
	if fragment and fragment.disabled:
		p.size.x -= EDGE
		if side < 0:
			p.position.x += EDGE
	_draw_island(p)
	var corner := edge.position
	match mechanic:
		"moving", "gap":
			for sign_x in [-1, 1]:
				var center := Vector2(sign_x * (width / 2.0 - 7), 7)
				draw_rect(Rect2(center - Vector2(5, 4), Vector2(10, 9)), INK)
				_arrow(center, sign_x)
		"rotating":
			draw_circle(Vector2(0, 6), 5, Color("21214b"))
			draw_line(Vector2(0, 6), Vector2(0, 6) + Vector2.from_angle(clock * 2 * speed * side) * 5, AMBER, 3)
		"wind", "conveyor":
			draw_rect(edge, Color("34306b"))
			var shift := side * (fmod(clock * 14 * speed, 6) - 3)
			for i in (3 if mechanic == "wind" else 1):
				_arrow(corner + Vector2(10 + shift, 6 - i * 14), side)
		"crumbling":
			if not fragment.disabled:
				draw_rect(edge, Color("b86742"))
				draw_rect(Rect2(corner, Vector2(EDGE, 3)), AMBER)
				for i in (1 if crack_age < 0 else 2 + int(crack_age * 2)):
					var start := corner + Vector2(3 + i * 4, 0)
					draw_line(start, start + Vector2(2, 5), Color("301f45"), 2)
					draw_line(start + Vector2(2, 5), start + Vector2(0, 11), Color("301f45"), 2)
		"laser", "boss":
			_draw_emitter(corner)
	if has_coin:
		_draw_coin()


func _skin_index() -> int:
	var floor_node := get_parent()
	if floor_node and "config" in floor_node and floor_node.config is Dictionary:
		return Atlas.slot(floor_node.config.get("theme", ""))
	return -1


func _draw_island(p: Rect2) -> void:
	var skin := _skin_index()
	if skin >= 0:
		# Crop rather than stretch the texels when a crumbling edge falls away.
		draw_rect(p.grow(1), INK)
		var start := p.position.x + width / 2.0
		var x := 0.0
		while x < p.size.x:
			var size := Vector2(minf(LEDGES.get_width() - start, p.size.x - x), 20)
			draw_texture_rect_region(LEDGES, Rect2(p.position + Vector2(x, 0), size),
					Rect2(Vector2(start, skin * 20), size))
			x += size.x
			start = 0
		return
	# Vary the masonry by spawn point, never by animation frame or world RNG.
	var seed_offset := absi(int(origin.x * 3 + origin.y / 5))
	var span := int(p.size.x)
	draw_set_transform(p.position)
	draw_rect(Rect2(-1, -1, span + 2, 11), INK)
	draw_rect(Rect2(1, 9, span - 2, 3), INK)
	var x := 1
	while x < span - 1:
		var pattern := (x * 7 + seed_offset) % 13
		var w := mini(9 + pattern % 7, span - 1 - x)
		var h := 6 + pattern % 4
		draw_rect(Rect2(x, 4, w, h + 1), INK)
		if w > 3:
			draw_rect(Rect2(x, 4, w - 1, h - 1), STONE[pattern % STONE.size()])
			draw_rect(Rect2(x, 5, 2, h - 3), Color("746397"))
			draw_rect(Rect2(x + 2, 4, w - 3, 2), Color("272749"))
			draw_rect(Rect2(x + 2, h + 2, w - 3, 2), Color("242142"))
		if w > 7 and pattern % 3 != 0:
			draw_rect(Rect2(x + 1, h + 4, w - 4, 3), INK)
			draw_rect(Rect2(x + 2, h + 3, w - 6, 2), Color("31294e"))
			draw_rect(Rect2(x + 3, h + 6, 2, 2), INK)
		x += w
	draw_rect(Rect2(0, 0, span, 4), Color("10505a"))
	for i in range(0, span, 5):
		var k := (seed_offset + i * 3) % 11
		var w := mini(5, span - i)
		draw_rect(Rect2(i, 1, w, 2 + k % 3), MOSS[k % 3])
		draw_rect(Rect2(i, 0, w, 1), Color("caffbe"))
		draw_rect(Rect2(i, 1, mini(w, 3), 1), Color("73f8aa"))
		if w < 5:
			continue
		if k < 3:
			draw_rect(Rect2(i + 1, 3, 3, 4), Color("10505a"))
			draw_rect(Rect2(i + 1, 3, 2, 3), MOSS[0])
		if k == 4 or k == 9:
			draw_rect(Rect2(i, -2, 2, 2), MOSS[1])
			draw_rect(Rect2(i + 2, -3, 1, 3), Color("88faaa"))
			draw_rect(Rect2(i + 3, -1, 2, 1), MOSS[1])
		if k == 6 and i + 6 < span:
			draw_rect(Rect2(i + 2, -3, 1, 3), MOSS[0])
			draw_rect(Rect2(i + 1, -4, 3, 2), AMBER)
			draw_rect(Rect2(i + 2, -5, 1, 2), Color("fff8bd"))
	for i in range(4 + seed_offset % 7, span - 4, 19):
		var length := 10 + (i + seed_offset) % 9
		draw_rect(Rect2(i, 3, 2, length), Color("10404a"))
		for j in range(4, length + 2, 3):
			var leaf := i - 2 if j % 2 == 0 else i + 1
			draw_rect(Rect2(leaf, j, 3, 3), Color("12535a"))
			draw_rect(Rect2(leaf, j, 2, 2), MOSS[int(j < 11)])
	draw_set_transform(Vector2.ZERO)


func _draw_coin() -> void:
	draw_circle(Vector2(0, -15), 14, Color("ffac2912"))
	draw_circle(Vector2(0, -15), 10, Color("ffac2928"))
	draw_rect(Rect2(-7, -20, 14, 10), INK)
	draw_rect(Rect2(-5, -22, 10, 14), INK)
	draw_rect(Rect2(-6, -19, 12, 8), Color("c05b26"))
	draw_rect(Rect2(-4, -21, 8, 12), Color("ff9f21"))
	draw_rect(Rect2(-6, -19, 10, 7), Color("ffdb44"))
	draw_rect(Rect2(-4, -21, 7, 11), Color("ffdb44"))
	draw_rect(Rect2(-3, -19, 6, 8), Color("e67b21"))
	draw_rect(Rect2(-1, -18, 2, 6), Color("fff3a1"))
	draw_rect(Rect2(-2, -16, 4, 2), Color("ffdc47"))
	draw_rect(Rect2(-5, -19, 2, 4), Color("fffbc9"))
	draw_rect(Rect2(-3, -21, 5, 2), Color("fffbc9"))
	draw_rect(Rect2(4, -24, 1, 5), Color.WHITE)
	draw_rect(Rect2(2, -22, 5, 1), Color.WHITE)


func _arrow(at: Vector2, direction: int) -> void:
	for i in 3:
		draw_rect(Rect2(at + Vector2((i - 1) * direction * 2, i - 3), Vector2(2, 7 - 2 * i)), CYAN)


func _draw_emitter(corner: Vector2) -> void:
	var color := DANGER if active else (AMBER if warning else Color("ac87f9"))
	draw_rect(edge, Color("301f45"))
	draw_rect(Rect2(corner, Vector2(EDGE, 3)), color)
	if active:
		draw_rect(Rect2(corner - Vector2(0, 20), Vector2(EDGE, 20)), DANGER)
		if mechanic == "boss":
			for i in 4:
				draw_rect(Rect2(corner + Vector2(1 + i * 5, -6), Vector2(3, 6)), Color.WHITE)
		else:
			for i in 3:
				draw_rect(Rect2(corner + Vector2(2 + i * 6, -18), Vector2(3, 18)), Color("fff3e0"))
	elif warning:
		draw_rect(Rect2(corner - Vector2(0, 20), Vector2(EDGE, 20)), AMBER, false, 2)
		draw_rect(Rect2(corner + Vector2(8, -16), Vector2(4, 8)), AMBER)
		draw_rect(Rect2(corner + Vector2(8, -6), Vector2(4, 3)), AMBER)
	if mechanic == "boss":
		var head := corner + Vector2(0, -18 if active else -30)
		draw_rect(Rect2(head, Vector2(20, 11)), Color("60275a"))
		for x in [1, 14]:
			draw_rect(Rect2(head + Vector2(x, -4), Vector2(5, 4)), AMBER)
			draw_rect(Rect2(head + Vector2(x, 3), Vector2(5, 4)), color)
		draw_rect(Rect2(head + Vector2(7, 8), Vector2(6, 3)), Color.WHITE)
