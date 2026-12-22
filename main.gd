extends Node2D

signal coin_collected
signal floor_completed(number: int)
signal run_ended

const FloorScene := preload("res://core/floor.gd")
const Backdrop := preload("res://core/backdrop.gd")
const Rookie := preload("res://core/rookie.gd")
const Score := preload("res://core/score.gd")
const Progress := preload("res://progression/progress.gd")
const Menu := preload("res://progression/menu.gd")
const AdManager := preload("res://ads/ad_manager.gd")
const Sounds := preload("res://audio/sounds.gd")
const Encounter := preload("res://core/encounter.gd")
const Relics := preload("res://core/relics.gd")

@export var tuning := false

var player
var controls
var camera := Camera2D.new()
var floors := {}
var current_floor := 1
var run_seed := 1
var coins := 0
var score: Score
var hud := Label.new()
var retry := Button.new()
var hero := Rookie.new()
var camera_target := 0.0
var launch_y := 0.0
var jump_height := 0.0
var was_grounded := false
var progress: Progress
var menu: Menu
var menu_button: Button
var ads: AdManager
var sounds: Sounds
var magnet := 0.0
var encounter: Encounter
var relics: Relics
var relic := ""
var aegis := false
var ui := CanvasLayer.new()
var bar := ColorRect.new()
var banner: Node2D


func _ready() -> void:
	var background := CanvasLayer.new()
	background.layer = -1
	add_child(background)
	background.add_child(Backdrop.new())
	add_child(camera)
	player = load("res://player/player.gd").new()
	add_child(player)
	player.add_child(hero)
	player.died.connect(_on_death)
	# Check contacts after the player's move_and_slide.
	process_physics_priority = 1

	add_child(ui)
	controls = load("res://player/controls.gd").new()
	controls.player = player
	ui.add_child(controls)
	bar.color = Color("171433e6")
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = Vector2(360, 98 if tuning else 76)
	ui.add_child(bar)
	hud.position = Vector2(10, 5)
	hud.size = Vector2(340 if tuning else 284, bar.size.y - 5)
	hud.add_theme_font_size_override("font_size", 14)
	ui.add_child(hud)
	retry.position = Vector2(60, 266)
	retry.size = Vector2(240, 108)
	retry.add_theme_font_size_override("font_size", 20)
	retry.pressed.connect(restart)
	ui.add_child(retry)
	if not tuning:
		if progress == null:
			progress = Progress.new()
		sounds = Sounds.new()
		add_child(sounds)
		sounds.setup(self)
		hud.hide()
		bar.hide()
		banner = preload("res://core/banner.gd").new()
		banner.game = self
		ui.add_child(banner)
		menu_button = Button.new()
		menu_button.flat = true
		menu_button.accessibility_name = "Pause and open menu"
		menu_button.position = Vector2(300, 8)
		menu_button.size = Vector2(52, 52)
		menu_button.add_theme_font_size_override("font_size", 14)
		menu_button.pressed.connect(_open_menu)
		ui.add_child(menu_button)
		ads = AdManager.new()
		ads.game = self
		ui.add_child(ads)
		menu = Menu.new()
		menu.progress = progress
		menu.closed.connect(_close_menu)
		ui.add_child(menu)
		relics = Relics.new()
		relics.chosen.connect(_equip)
		ui.add_child(relics)
		retry.position.y = 136
	restart()


func restart() -> void:
	if relics and relics.visible:
		relics.hide()
		get_tree().paused = false
		menu_button.show()
	relic = ""
	aegis = false
	for level in floors.values():
		remove_child(level)
		level.queue_free()
	floors.clear()
	current_floor = 1
	run_seed = 1 if tuning else randi()
	coins = 0
	score = Score.new()
	if not tuning:
		sounds.stop()
		ads.dismiss()
		var data := progress.data
		player.configure(data.selected, data.upgrades["Jump power"], data.upgrades["Air control"])
		hero.set_character(data.selected)
		magnet = player.extra_magnet + data.upgrades["Coin magnet"] * Progress.Economy.MAGNET_STEP
		progress.begin_run(player.extra_start)
	_stream_floors()
	player.reset_at(FloorScene.ENTRY)
	hero.scale.x = 1
	camera_target = -112
	camera.position = Vector2(180, camera_target)
	retry.hide()
	controls.process_mode = Node.PROCESS_MODE_INHERIT
	controls.show()
	launch_y = 0
	jump_height = 0
	was_grounded = false
	_update_hud()


func _stream_floors() -> void:
	for number in floors.keys():
		if number < current_floor - 1:
			floors[number].queue_free()
			floors.erase(number)
	for number in range(current_floor, current_floor + 3):
		if floors.has(number):
			continue
		var level := FloorScene.new()
		level.position.y = -(number - 1) * FloorScene.RISE
		level.setup(number, run_seed)
		level.magnet = magnet
		# Do not let players climb past a gate without activating it.
		level.process_mode = Node.PROCESS_MODE_DISABLED
		level.hide()
		level.coin_collected.connect(_on_coin)
		level.bonus_collected.connect(_on_coin.bind(true))
		level.near_miss.connect(_on_near_miss)
		level.hazard_hit.connect(_take_hit)
		level.exited.connect(_on_exit.bind(number))
		floors[number] = level
		add_child(level)
	floors[current_floor].process_mode = Node.PROCESS_MODE_INHERIT
	floors[current_floor].show()
	if not tuning:
		var room: FloorScene = floors[current_floor]
		encounter = Encounter.new()
		room.add_child(encounter)
		encounter.setup(self, room, current_floor)
		room.locked = not encounter.can_exit()
		_apply_relic()
	player.z_index = 1


func _apply_relic() -> void:
	player.air_jump = relic == "Feather"
	floors[current_floor].magnet = magnet + (20 if relic == "Lodestone" else 0)


func _equip(choice: String) -> void:
	relic = choice
	aegis = relic == "Aegis"
	_apply_relic()
	menu_button.show()
	controls.show()
	get_tree().paused = false
	_update_hud()


func _on_exit(number: int) -> void:
	if player.dead or number != current_floor:
		return
	var config: Dictionary = floors[current_floor].config
	var previous := score.perfect_floors
	score.complete_floor(config.steps.size(), config.kind == "boss")
	if not tuning:
		progress.clear(number, score.perfect_floors > previous, score.points)
		coins = progress.run_coins
	floor_completed.emit(current_floor)
	if not tuning:
		encounter.queue_free()
	current_floor += 1
	_stream_floors()
	if not tuning and number % Progress.Difficulty.FLOORS_PER_THEME == 0:
		controls.hide()
		menu_button.hide()
		relics.offer()
		get_tree().paused = true
	_update_hud()


func _on_near_miss() -> void:
	score.near_miss()
	if not tuning:
		progress.near_miss(score.points)
	_update_hud()


func _on_coin(bonus := false) -> void:
	coins += 1
	var before := score.points
	score.collect_coin(bonus)
	if relic == "Lodestone":
		score.points += score.points - before
	if not tuning:
		progress.pickup(bonus, score.points)
		coins = progress.run_coins
	coin_collected.emit()
	_update_hud()


func _on_death() -> void:
	if not tuning:
		progress.end_run()
		if progress.data.settings.Vibration:
			Input.vibrate_handheld(80)
	controls.process_mode = Node.PROCESS_MODE_DISABLED
	controls.hide()
	update_results()
	retry.show()
	retry.grab_focus()
	run_ended.emit()


func update_results() -> void:
	retry.text = "FLOOR %d   •   %d COINS\nSCORE %d" % [current_floor, coins, score.points]
	if not tuning:
		retry.add_theme_font_size_override("font_size", 16)
		retry.text += "\nBEST %d   •   BANK %d" % [progress.data.stats.highest, progress.data.balance]
	retry.text += "\nPLAY AGAIN"


func _take_hit() -> void:
	if aegis:
		aegis = false
		_respawn()
	elif not tuning and progress.shield:
		progress.shield = false
		_respawn()
	else:
		player.die()


func revive(run_id := -1) -> bool:
	if tuning or not player.dead or menu.visible:
		return false
	if run_id == -1:
		run_id = progress.data.stats.runs
	if not progress.grant_ad_reward("revive", run_id):
		return false
	_respawn()
	return true


func _respawn() -> void:
	ads.dismiss()
	encounter.reset_after_hit()
	controls.clear()
	player.reset_at(floors[current_floor].to_global(FloorScene.ENTRY))
	camera_target = player.position.y - 112
	camera.position.y = camera_target
	retry.hide()
	controls.process_mode = Node.PROCESS_MODE_INHERIT
	controls.show()
	_update_hud()


func _open_menu() -> void:
	sounds.stop()
	ads.dismiss()
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	controls.hide()
	menu_button.hide()
	retry.hide()
	menu.open()


func _close_menu() -> void:
	get_tree().paused = false
	menu_button.show()
	if player.dead:
		update_results()
		retry.show()
		retry.grab_focus()
		ads.show_results()
	else:
		controls.show()
	_update_hud()


func _update_hud() -> void:
	var config: Dictionary = floors[current_floor].config
	hud.text = "FLOOR %02d   %s%s" % [current_floor, config.theme, "   BOSS" if config.kind == "boss" else ""]
	if tuning:
		hud.text += "\nSCORE %d    COINS %d    COMBO ×%d" % [score.points, coins, score.combo]
		hud.text += "\nNEAR MISSES %d    PERFECT FLOORS %d" % [score.near_misses, score.perfect_floors]
		hud.text += "\nvx %4d    vy %4d    peak %4.1f px" % [player.velocity.x, player.velocity.y, jump_height]
	else:
		banner.queue_redraw()


func _physics_process(delta: float) -> void:
	if player.dead:
		return
	player.position.x = clampf(player.position.x, 7, 353)
	if player.velocity.x != 0:
		hero.scale.x = signf(player.velocity.x)
	camera_target = minf(camera_target, player.position.y - 118)
	var rate := 4.0 if not tuning and progress.data.settings["Reduce motion"] else 6.0
	camera.position.y = lerpf(camera.position.y, camera_target, 1.0 - exp(-rate * delta))
	if player.position.y > camera.position.y + 252:
		_take_hit()
		return
	var room: FloorScene = floors[current_floor]
	if not tuning:
		var hint := encounter.hint
		encounter.tick(delta)
		if player.dead:
			return
		if hint != encounter.hint:
			banner.queue_redraw()
		if room.locked and encounter.can_exit():
			room.locked = false
			sounds.unlock()
	room.check_player(player)
	if tuning:
		if player.is_on_floor():
			launch_y = player.position.y
		elif was_grounded:
			jump_height = 0
		was_grounded = player.is_on_floor()
		jump_height = maxf(jump_height, launch_y - player.position.y)
		_update_hud()
