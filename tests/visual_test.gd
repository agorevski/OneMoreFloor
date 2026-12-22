extends SceneTree

const Backdrop := preload("res://core/backdrop.gd")
const Ledge := preload("res://core/obstacles.gd")
const Effects := preload("res://core/effects.gd")
const Difficulty := preload("res://generation/difficulty_manager.gd")
const Progress := preload("res://progression/progress.gd")
const PATH := "user://visual_test.json"

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _check_art() -> void:
	for texture in [Backdrop.SKIES, Backdrop.HORIZONS, Backdrop.BORDERS, Ledge.LEDGES]:
		var source: Image = texture.get_image()
		var silhouettes := {}
		for theme_name in Difficulty.THEMES.slice(1):
			var slot := Backdrop.Atlas.slot(theme_name)
			var region := Rect2i(Backdrop.Atlas.region(texture, slot))
			if texture == Ledge.LEDGES:
				region = Rect2i(0, slot * 20, 112, 20)
			var art := source.get_region(region)
			_check(not art.is_invisible(), "Empty art: " + theme_name)
			# Recolors must not pass as new scenery.
			var mask := BitMap.new()
			mask.create_from_image_alpha(art)
			var signature := hash(mask.convert_to_image().get_data())
			_check(not silhouettes.has(signature), "Repeated silhouette: " + theme_name)
			silhouettes[signature] = true


func _run() -> void:
	_check_art()
	var game := preload("res://main.tscn").instantiate()
	game.progress = Progress.new(PATH)
	game.progress.data.settings.Sound = false
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var wall: Backdrop
	var fx: Effects
	for child in game.get_children():
		if child is CanvasLayer and child.layer == -1:
			wall = child.get_child(0)
		if child is Effects:
			fx = child
	if not wall or not fx:
		push_error("Missing visual layers")
		quit(1)
		return
	var ledge: Ledge = game.floors[1].platforms[0]
	for theme_name in Difficulty.THEMES:
		game.floors[1].config.theme = theme_name
		ledge.queue_redraw()
		_check(ledge._skin_index() == Difficulty.THEMES.find(theme_name) - 1, "Ledge: " + theme_name)
		wall._process(0)
		_check(wall.tower == theme_name and wall.TOWERS.has(theme_name), "Missing " + theme_name)
		await process_frame
	var old_stars := wall.distant
	var old_wall := wall.near_wall
	game.camera.position.y -= 100
	wall._process(0)
	_check(wall.distant != old_stars and wall.near_wall - old_wall != wall.distant - old_stars, "Parallax")
	game.coin_collected.emit()
	game.floor_completed.emit(1)
	fx._process(0.016)
	_check(fx.bursts.size() == 2 and game.camera.offset != Vector2.ZERO, "Pickup and exit feedback")
	game.restart()
	fx._process(0)
	_check(fx.bursts.is_empty() and game.camera.offset == Vector2.ZERO, "Reset on retry")
	game.progress.data.settings["Reduce motion"] = true
	game.progress.shield = true
	fx._process(0)
	_check(fx.protected, "Active shield")
	game._take_hit()
	fx._process(0.016)
	_check(not fx.protected and fx.bursts.size() == 1, "Shield break")
	game.run_ended.emit()
	fx._process(0.016)
	wall._process(0)
	_check(game.camera.offset == Vector2.ZERO and wall.near_wall == 0 and wall.distant == 0, "Reduce motion")
	_check(wall.cloud_shift == 0 and wall.castle_shift == 0, "Fixed horizon")
	game.progress.data.settings["High contrast"] = true
	wall._process(0)
	_check(wall.modulate.get_luminance() < 0.5, "High contrast dims scenery")
	fx._process(1)
	_check(fx.bursts.is_empty(), "Particle expiry")
	game.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".new", ".bak.new"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))
	print("Visual tests: %d failures" % failures)
	quit(int(failures > 0))
