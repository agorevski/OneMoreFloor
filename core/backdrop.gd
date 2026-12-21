extends Node2D

const Effects := preload("res://core/effects.gd")
const MOON := preload("res://core/scenery/moon.png")
const STARS := preload("res://core/scenery/stars.png")
const CLOUDS := preload("res://core/scenery/clouds.png")
const KINGDOM := preload("res://core/scenery/kingdom.png")
const GROVE := preload("res://core/scenery/grove.png")

# Zenith, dusk, landscape tint, pennant trim and pixel crest.
const TOWERS := {
	"Abandoned Tower": ["151349", "f58986", "ffffff", "c798ba", [
		"..###..", ".###...", "###....", "###....", "###...#", ".#####.", "..###.."]],
	"Industrial Tower": ["181f39", "ec8c56", "ffc7a2", "976853", [
		".....##", "....#..", "..#..#.", "..#....", "#.#..##", "#.#####", "#######"]],
	"Neon Tower": ["1c1049", "e445b1", "f298ff", "765adb", [
		"...#...", "..###..", ".##.##.", "##...##", ".##.##.", "..###..", "...#..."]],
	"Frozen Tower": ["11295a", "79c8e6", "bbeaff", "608caf", [
		"...#...", ".#.#.#.", "..###..", "#######", "..###..", ".#.#.#.", "...#..."]],
	"Haunted Tower": ["10132d", "5ea996", "97ffda", "578578", [
		"..###..", ".#####.", "##.#.##", "##.#.##", "#######", "#######", "#.###.#"]],
	"Sky Tower": ["294584", "f5b1aa", "fffafa", "878bb6", [
		".......", "..###..", ".#####.", ".######", "#######", ".#####.", "......."]],
	"Volcano Tower": ["301240", "f96238", "ff957d", "a55244", [
		"...#...", "...##..", ".#.##..", ".#####.", "###.###", "##...##", ".##.##."]],
	"Clockwork Tower": ["30203e", "ec9850", "ffce85", "ad7955", [
		"..###..", ".#.#.#.", "#..#..#", "#..##.#", "#.....#", ".#...#.", "..###.."]],
	"Space Tower": ["080c30", "8e59ca", "b0acff", "61599a", [
		".......", "..###.#", ".#####.", ".#####.", "#####..", "..###..", "......."]],
	"The Summit": ["341759", "f4b664", "ffdcaf", "b89164", [
		"...#...", "#..#..#", "##.#.##", "#######", ".#####.", ".......", ".#####."]],
}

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
	var art: Array = TOWERS[tower]
	var sky := Color(art[0])
	var dusk := Color(art[1])
	var tint := Color(art[2])
	var trim := Color(art[3])
	draw_rect(Rect2(0, 0, 360, 901), dusk)
	for y in range(0, 360, 4):
		var f := y / 360.0
		draw_rect(Rect2(0, y, 360, 4), sky.lerp(dusk, f * f))
	for y in range(distant - STARS.get_height(), 270, STARS.get_height()):
		var region := Rect2(0, 0, 360, mini(STARS.get_height(), 270 - y))
		draw_texture_rect_region(STARS, Rect2(Vector2(0, y), region.size), region, Color(1, 1, 1, 0.8))
	draw_texture(MOON, Vector2.ZERO)
	draw_texture(CLOUDS, Vector2(0, cloud_shift), tint)
	draw_texture(KINGDOM, Vector2(0, castle_shift), tint)
	# A tower-specific sigil on the pennant under the west spire.
	var top := 266 + castle_shift
	draw_rect(Rect2(37, top, 18, 21), Color("281d42"))
	draw_rect(Rect2(36, top, 20, 2), trim)
	for row in 7:
		for col in 7:
			if art[4][row][col] == "#":
				draw_rect(Rect2(39 + col * 2, top + 4 + row * 2, 2, 2), trim)
	for y in range(near_wall - GROVE.get_height(), 901, GROVE.get_height()):
		draw_texture(GROVE, Vector2(0, y))
