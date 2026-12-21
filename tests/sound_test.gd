extends SceneTree

const Game := preload("res://main.tscn")
const Progress := preload("res://progression/progress.gd")
const PATH := "user://sound_test.json"

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _run() -> void:
	var game := Game.instantiate()
	game.progress = Progress.new(PATH)
	root.add_child(game)
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	await physics_frame
	var sounds = game.sounds
	for enabled in [true, false]:
		game.progress.data.settings.Sound = enabled
		game.player.jump_pressed()
		_check(not sounds.jump.playing, "Buffered input should not make a sound")
		for i in 3:
			game.player._physics_process(1.0 / 60)
		_check(game.player.velocity.y < 0 and sounds.jump.playing == enabled, "Jump launch")
		sounds.stop()
		game.player.jump_pressed()
		game.player._physics_process(1.0 / 60)
		_check(not sounds.jump.playing, "Rejected midair jump")
		game.floors[1].coin_collected.emit()
		_check(sounds.coin.playing == enabled, "Coin pickup")
		game.floors[1].exited.emit()
		_check(sounds.clear.playing == enabled, "Floor clear")
		game.player.die()
		_check(sounds.death.playing == enabled and not sounds.clear.playing, "Death takes priority")
		game.restart()
		_check(not sounds.death.playing, "Retry silences previous run")
	game.progress.data.settings.Sound = true
	game.coin_collected.emit()
	_check(sounds.coin.playing, "Unmute without recreating game")
	game._open_menu()
	_check(not sounds.coin.playing, "No stale sounds after changing settings")
	game._close_menu()
	# Let the dummy audio driver retire stopped playbacks before teardown.
	await create_timer(0.5).timeout
	game.free()
	var tuning := Game.instantiate()
	tuning.tuning = true
	root.add_child(tuning)
	_check(tuning.sounds == null, "No audio in tuning scene")
	tuning.free()
	for suffix in ["", ".bak", ".new", ".bak.new"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))
	print("Sound tests: %d failures" % failures)
	quit(int(failures > 0))
