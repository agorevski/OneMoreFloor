extends SceneTree

const Progress := preload("res://progression/progress.gd")
const PATH := "user://adventure_test.json"
var failures := 0
var game


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	if not ok:
		push_error(reason)
		failures += 1


func _land(point: Vector2) -> void:
	var room = game.floors[game.current_floor]
	game.player.reset_at(room.to_global(point))
	game.camera.position.y = game.player.position.y - 112
	game.camera_target = game.camera.position.y
	for frame in 3:
		await physics_frame


func _run() -> void:
	game = preload("res://main.tscn").instantiate()
	game.progress = Progress.new(PATH)
	game.progress.data.settings.Sound = false
	root.add_child(game)
	await physics_frame
	for number in range(1, 10):
		var room = game.floors[number]
		if room.locked:
			await _land(room.EXIT)
			_check(game.current_floor == number and not room.cleared, "Closed gate advanced")
			var count := 3 if number == 5 else 2
			for i in range(count, 0, -1):
				await _land(room.EXIT + Vector2(36 if i % 2 else -36, 0))
			_check(not room.locked, "Gate did not open")
		await _land(room.EXIT + Vector2(23 if number == 1 else 0, 0))
		_check(game.current_floor == number + 1, "Gate did not advance")
		if number % 3:
			continue
		_check(paused and game.relics.visible and not game.controls.visible, "Relic choice must pause")
		var cards = game.relics.get_child(0)
		cards.get_child(1 + int(number / 3.0)).pressed.emit()
		_check(not paused and game.controls.visible, "Choice must resume")
		match number:
			3:
				game.player.jump_pressed()
				await physics_frame
				_check(game.player.air_jump, "Ground jump spent Feather")
				game.player.jump_pressed()
				await physics_frame
				_check(not game.player.air_jump and game.player.velocity.y < 0, "Feather not consumed")
			6:
				game._take_hit()
				_check(not game.aegis and not game.player.dead and not game.player.air_jump, "Aegis did not replace Feather")
			9:
				var before: int = game.score.points
				game._on_coin()
				_check(game.score.points - before == 20 and game.floors[10].magnet >= 20, "Lodestone bonus")
	game.restart()
	_check(game.relic.is_empty() and game.floors[1].magnet == 0, "Relic survived restart")
	game.free()
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))
	print("Adventure tests: %d failures" % failures)
	quit(int(failures > 0))
