extends ColorRect

signal closed

const Progress := preload("res://progression/progress.gd")
const Characters := preload("res://player/characters.gd")
const Demo := preload("res://progression/demo.gd")
const Economy := Progress.Economy
const PAGES := ["Heroes", "Upgrades", "Records", "Settings"]

var progress: Progress
var _page := 0
var _rows := VBoxContainer.new()
var _guide: VBoxContainer
var _demo_button: Button
var _quit_on_back: bool


func _ready() -> void:
	color = Color("161533")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rows.position = Vector2(12, 12)
	_rows.size.x = 336
	_rows.add_theme_constant_override("separation", 6)
	add_child(_rows)
	hide()


func open(page := 0) -> void:
	if _guide:
		_dismiss_demo()
	_page = page
	show()
	progress.refresh_daily()
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var data := progress.data
	var wallet := "SAVE FAILED" if progress.save_failed else "%d COINS" % data.balance
	_label("%s    •    BEST FLOOR %d" % [wallet, data.stats.highest], 18)
	var tabs := HBoxContainer.new()
	_rows.add_child(tabs)
	for i in PAGES.size():
		var tab := _button(PAGES[i], open.bind(i), tabs)
		tab.disabled = i == page
	match PAGES[page]:
		"Heroes":
			_label("Select for next run • prices in coins")
			for character in Economy.CHARACTERS:
				var action := "Selected" if data.selected == character else "Select"
				var cost: int = Economy.CHARACTERS[character]
				var locked: bool = not data.characters[character]
				if locked:
					action = "Unlock + select: %d" % cost
				var caption := "%s   •   %s\n%s" % [character, action, Characters.definition(character).description]
				var button := _button(caption, _select.bind(character))
				button.disabled = data.selected == character or (locked and data.balance < cost)
		"Upgrades":
			_label("Permanent • active next run")
			for upgrade in Economy.UPGRADES:
				var costs: Array = Economy.UPGRADES[upgrade]
				var level: int = data.upgrades[upgrade]
				var full := level == costs.size()
				var price := "MAX" if full else "Buy: %d" % costs[level]
				var caption := "%s   %d/%d   •   %s" % [upgrade, level, costs.size(), price]
				_button(caption, _buy.bind(upgrade)).disabled = full or data.balance < costs[level]
			_label("Starting bonus pays on first clear.\nShield saves you once per run.")
		"Records":
			_records()
		"Settings":
			for setting in data.settings:
				var status := "ON" if data.settings[setting] else "OFF"
				_button("%s   •   %s" % [setting, status], _toggle.bind(setting))
			_label("Vibration requires device support.")
			_demo_button = _button("CONTROLS DEMO", _show_demo)
	var back := _button("BACK" if progress.ended else "RESUME", _close)
	back.grab_focus()


func _show_demo() -> void:
	_quit_on_back = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = false
	_rows.hide()
	_guide = VBoxContainer.new()
	_guide.position = _rows.position
	_guide.size.x = _rows.size.x
	_guide.add_theme_constant_override("separation", 10)
	add_child(_guide)
	var demo := Demo.new()
	_guide.add_child(demo)
	demo.play(progress.data.selected, progress.data.settings["Reduce motion"])
	if not progress.data.settings["Reduce motion"]:
		_button("REPLAY", demo.replay, _guide)
	_button("BACK TO SETTINGS", _dismiss_demo, _guide).grab_focus()


func _dismiss_demo() -> void:
	if not _guide:
		return
	get_tree().quit_on_go_back = _quit_on_back
	remove_child(_guide)
	_guide.queue_free()
	_guide = null
	_rows.show()
	_demo_button.grab_focus()


func _exit_tree() -> void:
	if _guide:
		get_tree().quit_on_go_back = _quit_on_back


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _guide:
		_dismiss_demo.call_deferred()


func _records() -> void:
	var stats: Dictionary = progress.data.stats
	var daily: Dictionary = progress.data.daily
	var status := "Paid" if daily.claimed else "Earn"
	_label("Daily • clear %d/%d   %s %d coins (UTC)" % [daily.clears, progress.daily_goal(), status, Economy.DAILY_REWARD])
	_label("Best score %d   •   %d runs   •   %d deaths\n%d clears   •   %d perfect   •   %d bosses\n%d near misses   •   %d pickups\n%d lifetime coins earned" % [
		stats.best_score, stats.runs, stats.deaths, stats.floors, stats.perfect, stats.bosses,
		stats.near_misses, stats.pickups, stats.earned])
	_label("ACHIEVEMENTS", 16)
	for title in Economy.ACHIEVEMENTS:
		var rule: Array = Economy.ACHIEVEMENTS[title]
		var mark := "Paid" if progress.data.achievements[title] else "%d/%d" % [stats[rule[0]], rule[1]]
		_label("%s   •   %s   •   +%d" % [title, mark, rule[2]])
	_label("THEMES • reach floor to unlock", 16)
	var names := PackedStringArray()
	for i in Progress.Difficulty.THEMES.size():
		names.append(Progress.Difficulty.THEMES[i] if progress.theme_unlocked(i) else "Locked: %d" % (1 + i * Progress.Difficulty.FLOORS_PER_THEME))
	for i in range(0, names.size(), 2):
		_label(names[i] + "   /   " + names[i + 1])


func _label(caption: String, font_size := 14) -> void:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("74ffca") if font_size > 14 else Color.WHITE)
	_rows.add_child(label)


func _button(caption: String, action: Callable, parent: Container = _rows) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 14 if parent != _rows else 16)
	button.add_theme_color_override("font_disabled_color", Color("c2c4e0"))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _select(character: String) -> void:
	progress.select(character)
	open(_page)


func _buy(upgrade: String) -> void:
	progress.buy(upgrade)
	open(_page)


func _toggle(setting: String) -> void:
	progress.toggle(setting)
	open(_page)


func _close() -> void:
	if _guide:
		_dismiss_demo()
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
