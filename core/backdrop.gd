extends Node2D

const Effects := preload("res://core/effects.gd")
const MOON := preload("res://core/scenery/moon.png")
const STARS := preload("res://core/scenery/stars.png")
const CLOUDS := preload("res://core/scenery/clouds.png")
const KINGDOM := preload("res://core/scenery/kingdom.png")
const GROVE := preload("res://core/scenery/grove.png")

const Atlas := preload("res://core/scenery/atlas.gd")
const SKIES := preload("res://core/scenery/skies.png")
const HORIZONS := preload("res://core/scenery/horizons.png")
const BORDERS := preload("res://core/scenery/borders.png")
const TOWERS := Atlas.TOWERS
const CREST := ["..###..", ".###...", "###....", "###....", "###...#", ".#####.", "..###.."]

@onready var game = get_parent().get_parent()
var tower := ""
var distant := 0
var near_wall := 0
var cloud_shift := 0
var castle_shift := 0


func _ready() -> void:
	_attach.call_deferred()


func _attach() -> void:
	if is_inside_tree():
		game.add_child(Effects.new())
		_process(0)


func _process(_delta: float) -> void:
	var theme_name: String = game.floors[game.current_floor].config.theme
	var reduced: bool = not game.tuning and game.progress.data.settings["Reduce motion"]
	var height: float = 0.0 if reduced else -game.camera.position.y
	var stars := posmod(roundi(height * 0.08), STARS.get_height())
	var wall := posmod(roundi(height * 0.32), GROVE.get_height())
	# Keep the horizon in view even after hundreds of floors.
	var clouds := roundi(22.0 * tanh(height / 950.0))
	var castle := roundi(58.0 * tanh(height / 1100.0))
	var dim: bool = not game.tuning and game.progress.data.settings["High contrast"]
	modulate = Color("686878") if dim else Color.WHITE
	if (theme_name != tower or stars != distant or wall != near_wall
			or clouds != cloud_shift or castle != castle_shift):
		tower = theme_name
		distant = stars
		near_wall = wall
		cloud_shift = clouds
		castle_shift = castle
		queue_redraw()


func _draw() -> void:
	if tower.is_empty():
		return
	var art: Array = TOWERS.get(tower, TOWERS["Abandoned Tower"])
	var slot: int = art[0]
	var sky := Color(art[1])
	var dusk := Color(art[2])
	draw_rect(Rect2(0, 0, 360, 901), dusk)
	for y in range(0, 360, 4):
		var f := y / 360.0
		draw_rect(Rect2(0, y, 360, 4), sky.lerp(dusk, f * f))
	for y in range(distant - STARS.get_height(), 270, STARS.get_height()):
		var region := Rect2(0, 0, 360, mini(STARS.get_height(), 270 - y))
		draw_texture_rect_region(STARS, Rect2(Vector2(0, y), region.size), region, Color(1, 1, 1, 0.8))
	if slot >= 0:
		_draw_layer(SKIES, slot, cloud_shift)
		_draw_layer(HORIZONS, slot, castle_shift)
		for y in range(near_wall - GROVE.get_height(), 901, GROVE.get_height()):
			_draw_layer(BORDERS, slot, y)
		return
	draw_texture(MOON, Vector2.ZERO)
	draw_texture(CLOUDS, Vector2(0, cloud_shift))
	draw_texture(KINGDOM, Vector2(0, castle_shift))
	var trim := Color("c798ba")
	var top := 266 + castle_shift
	draw_rect(Rect2(37, top, 18, 21), Color("281d42"))
	draw_rect(Rect2(36, top, 20, 2), trim)
	for row in 7:
		for col in 7:
			if CREST[row][col] == "#":
				draw_rect(Rect2(39 + col * 2, top + 4 + row * 2, 2, 2), trim)
	for y in range(near_wall - GROVE.get_height(), 901, GROVE.get_height()):
		draw_texture(GROVE, Vector2(0, y))


func _draw_layer(texture: Texture2D, slot: int, y: int) -> void:
	var source := Atlas.region(texture, slot)
	draw_texture_rect_region(texture, Rect2(Vector2(0, y), source.size), source)
