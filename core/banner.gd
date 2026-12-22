extends Node2D

var game
const GOLD := Color("ffda75")
const MINT := Color("88ffe0")
const PAPER := Color("fff5e0")


func _draw() -> void:
	var config: Dictionary = game.floors[game.current_floor].config
	var ink := Color.BLACK if game.progress.data.settings["High contrast"] else Color("15122bf5")
	for box in [Rect2(10, 12, 282, 52), Rect2(304, 12, 46, 46)]:
		draw_rect(box.grow(2), Color("0f0e25"))
		draw_rect(box, ink)
		draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), Color("69598c"))
	draw_rect(Rect2(10, 14, 3, 50), MINT)
	var face := ThemeDB.fallback_font
	draw_string(face, Vector2(22, 34), "%02d" % game.current_floor, 0, -1, 18, MINT)
	var title: String = config.theme.to_upper() + ("  /  BOSS" if config.kind == "boss" else "")
	draw_string(face, Vector2(66, 33), title, 0, -1, 12, PAPER)
	draw_string(face, Vector2(22, 54), "%06d" % game.score.points, 0, -1, 14, PAPER)
	draw_rect(Rect2(107, 43, 10, 10), Color("e88234"))
	draw_rect(Rect2(109, 41, 6, 12), GOLD)
	draw_string(face, Vector2(123, 53), str(game.coins), 0, -1, 13, GOLD)
	var power: String = game.relic if game.relic != "Aegis" or game.aegis else ""
	draw_string(face, Vector2(173, 53), "x%d  %s" % [game.score.combo, power], 0, -1, 12, MINT)
	if game.progress.shield:
		draw_rect(Rect2(274, 42, 10, 9), MINT)
		draw_rect(Rect2(276, 51, 6, 3), MINT)
	var hint: String = game.encounter.hint
	if hint.is_empty():
		hint = "Tap to jump, swipe to steer" if game.current_floor == 1 else "Climb to the gate"
	var caption := "%s  /  %s" % [str(config.id).capitalize(), hint]
	draw_rect(Rect2(10, 69, 340, 24), ink)
	draw_string(face, Vector2(15, 86), caption, HORIZONTAL_ALIGNMENT_CENTER, 330, 13, GOLD)
	for x in [319, 330]:
		draw_rect(Rect2(x, 26, 6, 18), PAPER)
