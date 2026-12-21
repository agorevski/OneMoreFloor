extends SceneTree

const Floor := preload("res://core/floor.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var game := preload("res://main.tscn").instantiate()
	game.tuning = true
	root.add_child(game)
	_check(game.hud.text.contains("Abandoned Tower"), "Opening theme missing")
	var first = game.floors[1]
	for ledge in first.platforms:
		if ledge.has_coin:
			game.player.reset_at(ledge.position)
			first.check_player(game.player)
	_check(game.coins == 5 and game.score.points == 50, "Regular pickups")
	first.near_miss.emit()
	_check(game.score.points == 75 and game.hud.text.contains("NEAR MISSES 1"), "Near miss")
	first.exited.emit()
	_check(game.score.points == 225 and game.score.combo == 2, "Perfect clear starts combo")
	game.floors[2].coin_collected.emit()
	game.floors[2].exited.emit()
	_check(game.score.points == 445 and game.score.combo == 1, "Incomplete clear ends combo")
	for number in range(3, 10):
		game.floors[number].exited.emit()
	var boss = game.floors[10]
	_check(boss.has_bonus and game.hud.text.contains("BOSS"), "Boss and guaranteed bonus")
	var before: int = game.score.points
	game.player.reset_at(boss.to_global(Floor.BONUS + Vector2.DOWN * 15))
	boss.check_player(game.player)
	boss.check_player(game.player)
	_check(game.coins == 7 and game.score.points == before + 50, "Bonus pays once")
	for i in 4:
		boss.coin_collected.emit()
	boss.exited.emit()
	_check(game.score.points == before + 390 and game.score.perfect_floors == 1, "Bonus cannot replace a missed coin")
	_check(game.hud.text.contains("Industrial Tower") and not game.hud.text.contains("BOSS"), "Theme transition")
	for number in range(11, 21):
		var level = game.floors[number]
		for step in level.config.steps:
			level.coin_collected.emit()
		level.exited.emit()
	_check(game.score.combo == 5 and game.score.perfect_floors == 11, "Combo cap; bonuses optional")
	game.player.die()
	_check(game.retry.text.contains("SCORE %d" % game.score.points), "Final score")
	game.restart()
	_check(game.score.points == 0 and game.coins == 0 and game.score.combo == 1, "Run reset")
	_check(game.score.near_misses == 0 and game.score.perfect_floors == 0, "Counters reset")
	print("Score tests: %d failures" % failures)
	quit(int(failures > 0))
