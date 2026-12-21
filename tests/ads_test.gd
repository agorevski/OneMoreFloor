extends SceneTree

const Progress := preload("res://progression/progress.gd")
const PATH := "user://test_ads.json"

var failures := 0
var now := 0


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


func _run() -> void:
	_cleanup()
	var game := preload("res://main.tscn").instantiate()
	var progress := Progress.new(PATH, func(): return 300 * 86400)
	game.progress = progress
	root.add_child(game)
	var ads = game.ads
	var mock = ads.provider
	ads.clock = func(): return now
	ads.request_reward("daily")
	_check(not ads.visible and not mock.visible, "No ads in active play")
	game.floors[1].coin_collected.emit()
	game.player.die()
	await process_frame
	await process_frame
	_check(ads.visible and not mock.visible, "First death offers optional rewards only")
	_check(ads.get_global_rect().encloses(ads.buttons.shield.get_global_rect()), "Offers fit panel")
	ads.buttons.daily.pressed.emit()
	var cancelled: Callable = mock._callback
	_check(mock.visible and progress.data.balance == 1, "Request pays nothing")
	mock.cancel.pressed.emit()
	ads.request_reward("revive")
	cancelled.call(true)
	_check(not progress.data.daily.ad and game.player.dead, "Late success cannot replace pending revive")
	mock.complete.pressed.emit()
	_check(not game.player.dead and not ads.visible and game.coins == 1, "Completion revives in place")
	game.player.die()
	_check(ads.buttons.revive.disabled and not mock.visible, "Revive death is not a new run")
	ads.request_reward("daily")
	var completed: Callable = mock._callback
	mock.complete.pressed.emit()
	ads.request_reward("double")
	completed.call(true)
	_check(progress.data.balance == 1 + Progress.Economy.DAILY_AD and not progress.doubled, "Duplicate success cannot complete another reward")
	mock.complete.pressed.emit()
	_check(progress.data.balance == 2 + Progress.Economy.DAILY_AD and ads.buttons.double.disabled, "Double only run coins")
	ads.request_reward("shield")
	var stale: Callable = mock._callback
	game.retry.pressed.emit()
	_check(not progress.shield and not mock.visible, "Restart bypasses pending mock")
	game.player.die()
	stale.call(true)
	_check(not progress.data.next_shield and not mock.visible, "Stale callback cannot affect next run")
	ads.request_reward("shield")
	mock.complete.pressed.emit()
	_check(progress.data.next_shield and ads.buttons.shield.disabled, "Shield on completion")
	game.restart()
	_check(progress.shield and not ads.visible, "Shield applied next run")
	game.player.die()
	_check(mock.visible and not mock.complete.visible, "Third distinct result shows interstitial")
	var balance: int = progress.data.balance
	mock.cancel.pressed.emit()
	game.menu_button.pressed.emit()
	game.menu._close()
	_check(not mock.visible and progress.data.balance == balance, "Dismissible and not repeated on menu close")
	for i in 3:
		game.restart()
		game.player.die()
		_check(not mock.visible, "Cooldown suppresses rapid interstitials")
	now += ads.COOLDOWN_MS
	game.restart()
	_check(not mock.visible, "Cooldown expiry does not interrupt play")
	game.player.die()
	_check(mock.visible, "Next eligible result shows interstitial")
	game.retry.pressed.emit()
	_check(not ads.visible and not game.player.dead, "Play again bypasses interstitial")
	game.queue_free()
	await process_frame
	_cleanup()
	print("Offline ads: %d failures" % failures)
	quit(int(failures > 0))
