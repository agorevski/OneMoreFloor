extends SceneTree

const Progress := preload("res://progression/progress.gd")
const PATH := "user://test_progress.json"

var failures := 0
var day := 300


func _initialize() -> void:
	_run.call_deferred()


func _check(result: bool, message: String) -> void:
	if not result:
		failures += 1
		push_error(message)


func _cleanup() -> void:
	for suffix in ["", ".bak", ".new", ".bak.new"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))


func _fresh() -> Progress:
	return Progress.new(PATH, func(): return day * 86400)


func _run() -> void:
	_cleanup()
	var p := _fresh()
	p.begin_run(0)
	_check(not p.buy("Air control") and not p.select("Wizard") and p.data.balance == 0, "Prevent overdraft")
	_check(not p.buy("Invalid") and not p.select("Invalid"), "Unknown purchases")
	p.pickup(false, 10)
	p.pickup(true, 60)
	_check(p.data.balance == 4, "Pickup amounts")
	p.clear(1, true, 210)
	p.clear(1, true, 210)
	_check(p.data.balance == 11 and p.data.stats.floors == 1, "First clear pays once")
	p.clear(2, false, 410)
	_check(not p.theme_unlocked(1), "Industrial not unlocked early")
	p.clear(3, false, 510)
	_check(p.theme_unlocked(1), "Industrial unlocked at floor four")
	_check(p.data.balance == 40 and p.data.daily.claimed, "Three-floor daily")
	_check(p.buy("Jump power") and p.data.balance == 15 and not p.buy("Jump power"), "Tiered prices")
	for i in range(4, 10):
		p.clear(i, true, 1000)
	_check(p.data.stats.bosses == 1, "First boss cleared on floor five")
	p.clear(10, true, 1200)
	_check(p.theme_unlocked(3) and p.data.stats.bosses == 2 and p.data.stats.highest == 11, "Boss milestone")
	_check(p.data.achievements["Perfect five"] and p.data.achievements["Boss breaker"], "Achievements")
	p.end_run()
	var initial: int = p.data.balance
	_check(p.grant_ad_reward("double", 1) and not p.grant_ad_reward("double", 1), "Only one multiplier")
	_check(p.data.balance == initial + p.run_coins and not p.grant_ad_reward("revive", 1), "Double run coins only")
	_check(p.grant_ad_reward("daily", 1) and p.grant_ad_reward("shield", 1), "Daily and next shield")
	_check(p.select("Astronaut"), "Character unlock")
	initial = p.data.balance
	p.select("Rookie")
	p.select("Astronaut")
	_check(p.data.balance == initial, "No duplicate charge")
	p.toggle("High contrast")
	p.data.settings.erase("Sound")
	p._save()
	p = _fresh()
	_check(p.data.settings.Sound and p.data.balance == initial, "Legacy saves retain balance with sound on")
	p.toggle("Sound")
	p = _fresh()
	_check(not p.data.settings.Sound, "Mute survives reload")
	_check(p.data.balance == initial and p.data.selected == "Astronaut" and p.data.settings["High contrast"], "Reload purchases")
	_check(p.data.daily.claimed and p.data.daily.ad and p.data.upgrades["Jump power"] == 1, "Reload daily and upgrades")
	p.begin_run(1)
	_check(p.shield and not p.data.next_shield, "Temporary shield consumption")
	p.end_run()
	_check(not p.grant_ad_reward("daily", 2) and not p.grant_ad_reward("revive", 1), "Duplicate daily and stale callback")
	day += 1
	_check(p.grant_ad_reward("daily", 2) and p.data.daily.clears == 0 and p.daily_goal() == 4, "Day rollover")
	p.begin_run(1)
	_check(not p.shield and p.run_coins == 0, "Restart cannot farm coins")
	p.clear(1, false, 100)
	_check(p.run_coins == 3, "Start bonus applied")
	p.toggle("Vibration")
	var broken := FileAccess.open(PATH, FileAccess.WRITE)
	broken.store_string("{broken")
	broken.close()
	p = _fresh()
	_check(p.data.stats.highest == 11 and not p.data.settings.Vibration, "Backup recovery")
	p.toggle("Vibration")
	_check(_fresh().data.settings.Vibration, "Recovered save writable")
	var invalid := p.data.duplicate(true)
	invalid.balance = -10
	for path in [PATH, PATH + ".bak"]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(invalid))
		file.close()
	_check(_fresh().data.balance == 0, "Invalid backup and primary safely reset")
	_cleanup()
	p = _fresh()
	p.begin_run(0)
	for number in range(1, 101):
		p.clear(number, false, number * 100)
	_check(p.theme_unlocked(9) and p.data.stats.bosses == 20, "All themes and boss cadence")
	for i in 3:
		_check(p.buy("Air control"), "Reach max upgrade")
	initial = p.data.balance
	_check(not p.buy("Air control") and p.data.balance == initial, "Max level cannot charge")
	_check(p.buy("One-time shield"), "Permanent shield purchase")
	p.begin_run(0)
	_check(p.shield, "Permanent shield available next run")
	_cleanup()
	await _integration()
	_cleanup()
	print("Progression tests: %d failures" % failures)
	quit(int(failures > 0))


func _integration() -> void:
	var game := preload("res://main.tscn").instantiate()
	var p := _fresh()
	game.progress = p
	root.add_child(game)
	await process_frame
	game.menu_button.pressed.emit()
	_check(paused and game.menu.visible and not game.controls.visible, "Pause for menu")
	for page in 4:
		game.menu.open(page)
		await process_frame
		await process_frame
		var rows: VBoxContainer = game.menu._rows
		_check(rows.get_global_rect().end.x <= 360 and rows.get_global_rect().end.y <= 640, "Menu page %d fits viewport: %s" % [page, rows.get_global_rect()])
	game.menu.open(0)
	game.menu._rows.get_child(5).pressed.emit()
	game.menu._rows.get_child(-1).pressed.emit()
	_check(not paused and game.controls.visible and p.data.selected == "Robot", "Select and resume")
	game.floors[1].coin_collected.emit()
	game.player.die()
	_check(game.retry.visible and p.data.balance == 1, "Death banks earnings")
	_check(game.revive() and not game.player.dead and game.coins == 1, "Revive preserves coins")
	game.player.die()
	_check(not game.revive(), "Revive once")
	p.grant_ad_reward("shield", 1)
	game.restart()
	_check(game.floors[2].magnet == 5.0, "Character magnet applied")
	game.floors[1].hazard_hit.emit()
	_check(not game.player.dead and not p.shield, "Shield protects once")
	game.floors[1].hazard_hit.emit()
	_check(game.player.dead, "Second hit ends run")
	game.queue_free()
	await process_frame
