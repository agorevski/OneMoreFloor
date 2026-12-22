extends Node2D

signal coin_collected
signal bonus_collected
signal hazard_hit
signal near_miss
signal exited

const Ledge := preload("res://core/obstacles.gd")
const Generator := preload("res://generation/generator.gd")
const RISE := 300
const ENTRY := Vector2(180, 0)
const EXIT := Vector2(180, -RISE)
const BONUS := EXIT + Vector2(40, -15)

var config: Dictionary
var magnet := 0.0
var platforms: Array[Ledge] = []
var spikes: Array[Vector2] = []
var cleared := false
var locked := false
var has_bonus := false
var _near_misses := {}


func setup(number: int, run_seed: int = 1) -> void:
	config = Generator.generate(number, run_seed)
	has_bonus = config.bonus
	# Each exit doubles as the following floor's starting platform.
	if number == 1:
		add_platform(ENTRY, 112)
	for i in config.steps.size():
		var step: Dictionary = config.steps[i]
		var top := Vector2(step.x, -50 * (i + 1))
		var ledge := add_platform(top, step.width, step.mechanic, step.side)
		ledge.has_coin = true
	add_platform(EXIT, 112)


func add_platform(top: Vector2, width: int, mechanic := "basic", side := 1) -> Ledge:
	var body := Ledge.new(top, width, mechanic, side, config.get("speed", 1.0), config.get("window", 1.0))
	platforms.append(body)
	add_child(body)
	if mechanic == "spikes":
		spikes.append(top + Vector2(body.edge.get_center().x, 0))
	return body


func check_player(player: CharacterBody2D) -> void:
	if cleared:
		return
	var feet := to_local(player.global_position)
	for ledge in platforms:
		ledge.affect(player, feet)
	feet = to_local(player.global_position)
	var hitbox := Rect2(feet - Vector2(7, 22), Vector2(14, 22))
	# One-way ledges are safe to pass through from underneath.
	if player.velocity.y >= 0:
		for spike in spikes:
			if _hit(hitbox, Rect2(spike - Vector2(8, 10), Vector2(16, 10))):
				return
		for ledge in platforms:
			if ledge.active and _hit(hitbox, ledge.danger_zone()):
				return
	var pickup := hitbox.grow(6 + magnet)
	if has_bonus and pickup.has_point(BONUS):
		has_bonus = false
		queue_redraw()
		bonus_collected.emit()
	for ledge in platforms:
		if ledge.has_coin and pickup.has_point(ledge.position + Vector2.UP * 15):
			ledge.has_coin = false
			ledge.queue_redraw()
			coin_collected.emit()
	# Count contact with the portal frame, not just the player's center.
	if not locked and player.is_on_floor() and absf(feet.y - EXIT.y) < 1 and absf(feet.x - EXIT.x) < 27:
		cleared = true
		has_bonus = false
		for ledge in platforms:
			ledge.has_coin = false
			ledge.set_physics_process(false)
			ledge.queue_redraw()
		queue_redraw()
		exited.emit()


func _hit(hitbox: Rect2, zone: Rect2) -> bool:
	if hitbox.end.y > zone.end.y + 1:
		return false
	if hitbox.intersects(zone):
		hazard_hit.emit()
		return true
	if hitbox.intersects(zone.grow(5)) and not _near_misses.has(zone):
		_near_misses[zone] = true
		near_miss.emit()
	return false


func _draw() -> void:
	if not cleared:
		if has_bonus:
			draw_circle(BONUS, 14, Color("ffb34130"))
			_gem(BONUS, 8)
		_draw_portal()
		for s in spikes:
			for x in [-5, 5]:
				for i in 3:
					draw_rect(Rect2(s + Vector2(x - 5 + 2 * i, -4 * (i + 1)), Vector2(10 - 4 * i, 4)), Color("ff4065"))
					draw_rect(Rect2(s + Vector2(x - 4 + 2 * i, -4 * (i + 1)), Vector2(2, 4)), Color("ffac86"))
				draw_rect(Rect2(s + Vector2(x - 1, -12), Vector2(2, 4)), Color.WHITE)


func _gem(center: Vector2, radius: int) -> void:
	for y in range(-radius, radius + 1, 2):
		var w := radius + 1 - absi(y)
		draw_rect(Rect2(center + Vector2(-w - 1, y - 1), Vector2(w * 2 + 2, 2)), Ledge.INK)
		draw_rect(Rect2(center + Vector2(-w, y - 1), Vector2(w, 2)), Color("fff5ab") if y < 0 else Color("ffcc37"))
		draw_rect(Rect2(center + Vector2(0, y - 1), Vector2(w, 2)), Color("ffb02e") if y < 0 else Color("df5a2c"))
	draw_rect(Rect2(center - Vector2(1, 3), Vector2(2, 5)), Color.WHITE)


func _draw_portal() -> void:
	draw_set_transform(EXIT)
	draw_circle(Vector2(0, -21), 31, Color("54ffd116"))
	draw_circle(Vector2(0, -21), 25, Color("54ffd122"))
	var bands := [Ledge.INK, Color("685080"), Color("ffc866"), Ledge.INK,
			Color("aeffdc"), Color("38e7bc"), Color("158f94"), Color("20537a"), Color("192b58")]
	for i in bands.size():
		var r := 20 - i
		draw_rect(Rect2(-r, -24, r * 2, 24), bands[i])
		for j in 4:
			var w := r - int([2, 4, 7, 11][j])
			var height := 28 + j * 3 - i
			draw_rect(Rect2(-w, -height, w * 2, height), bands[i])
	for side in [-1, 1]:
		var x: int = side * 18
		draw_rect(Rect2(x - 2, -24, 4, 22), Color("544070"))
		draw_rect(Rect2(x - 2, -24, 1, 22), Color("b4909a"))
		draw_rect(Rect2(x, -20, 1, 13), Ledge.INK)
		for y in [-25, -5]:
			draw_rect(Rect2(x - 4, y, 8, 5), Ledge.INK)
			draw_rect(Rect2(x - 3, y + 1, 6, 2), Ledge.AMBER)
			draw_rect(Rect2(x - 3, y + 1, 3, 1), Color("fff3a0"))
		draw_rect(Rect2(x - 1, -16, 2, 4), Ledge.CYAN)
		for j in 4:
			draw_rect(Rect2(side * j * 2 - 2, -23 + j * 2, 4, 4), Color("91ffcf"))
			draw_rect(Rect2(side * j * 2 - 2, -23 + j * 2, 4, 1), Color.WHITE)
		for j in 3:
			draw_rect(Rect2(side * (8 + j % 2 * 2), -13 + j * 4, 1, 2), Ledge.CYAN)
		draw_rect(Rect2(side * 24 - 2, -30, 5, 1), Ledge.CYAN)
		draw_rect(Rect2(side * 24, -32, 1, 5), Color.WHITE)
	draw_rect(Rect2(-2, -18, 4, 7), Color("91ffcf"))
	draw_rect(Rect2(-1, -9, 2, 2), Color.WHITE)
	draw_rect(Rect2(-14, -3, 28, 3), Color("46dda9"))
	draw_rect(Rect2(-10, -2, 20, 2), Color("dcffcf"))
	_gem(Vector2(0, -35), 5)
	draw_set_transform(Vector2.ZERO)
