extends ColorRect

const MockProvider := preload("res://ads/mock_provider.gd")
const Economy := preload("res://progression/economy.gd")
const RUN_INTERVAL := 3
const COOLDOWN_MS := 90000

var game
# Providers are Controls with present(caption, rewarded, callback) and dismiss().
var provider
var clock := Time.get_ticks_msec
var buttons := {}
var _offers := VBoxContainer.new()
var _serial := 0
var _pending := 0
var _last_run := -1
var _runs_since_ad := 0
var _next_time := 0


func _ready() -> void:
	if provider == null:
		provider = MockProvider.new()
	position = Vector2(24, 260)
	size = Vector2(312, 304)
	color = Color("161533f8")
	for panel in [_offers, provider]:
		panel.position = Vector2(12, 12)
		panel.size.x = 288
		panel.add_theme_constant_override("separation", 8)
		add_child(panel)
	var title := Label.new()
	title.text = "OFFLINE MOCK ADS • OPTIONAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("74ffca"))
	_offers.add_child(title)
	var captions := {
		"revive": "Revive on this floor",
		"double": "Double run coins • ends revive",
		"daily": "Daily bonus • +%d coins" % Economy.DAILY_AD,
		"shield": "Shield for next run",
	}
	for kind in captions:
		var button := Button.new()
		button.text = captions[kind]
		button.custom_minimum_size.y = 54
		button.pressed.connect(request_reward.bind(kind))
		buttons[kind] = button
		_offers.add_child(button)
	game.run_ended.connect(show_results)
	hide()


func _at_results() -> bool:
	return game.progress.ended and game.player.dead and not game.menu.visible


func show_results() -> void:
	if not _at_results() or _pending:
		return
	show()
	_refresh()
	var run_id: int = game.progress.data.stats.runs
	if run_id == _last_run:
		return
	_last_run = run_id
	_runs_since_ad += 1
	var now: int = clock.call()
	if _runs_since_ad >= RUN_INTERVAL and now >= _next_time:
		_runs_since_ad = 0
		_next_time = now + COOLDOWN_MS
		_present("interstitial")


func _refresh() -> void:
	var progress = game.progress
	progress.refresh_daily()
	buttons.revive.disabled = progress.revived or progress.doubled
	buttons.double.disabled = progress.doubled or progress.run_coins == 0
	buttons.daily.disabled = progress.data.daily.ad
	buttons.shield.disabled = progress.data.next_shield or progress.data.upgrades["One-time shield"] > 0
	_offers.show()


func request_reward(kind: String) -> void:
	if not _at_results() or _pending or not buttons.has(kind):
		return
	_refresh()
	if not buttons[kind].disabled:
		_present(kind)


func _present(kind: String) -> void:
	_serial += 1
	_pending = _serial
	_offers.hide()
	var rewarded := kind != "interstitial"
	var caption: String = buttons[kind].text if rewarded else "Interstitial • no reward"
	provider.present(caption, rewarded, _finished.bind(_serial, kind, game.progress.data.stats.runs))


func _finished(success: bool, ticket: int, kind: String, run_id: int) -> void:
	if ticket != _pending:
		return
	_pending = 0
	if not _at_results() or run_id != game.progress.data.stats.runs:
		return
	if success and kind != "interstitial":
		if kind == "revive":
			if game.revive(run_id):
				return
		elif game.progress.grant_ad_reward(kind, run_id):
			game.update_results()
	_refresh()
	game.retry.grab_focus()


func dismiss() -> void:
	_pending = 0
	provider.dismiss()
	hide()
