extends SceneTree

const Progress := preload("res://progression/progress.gd")
const Demo := preload("res://progression/demo.gd")
const PATH := "user://demo_test.json"

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(result: bool, message: String) -> void:
	if not result:
		failures += 1
		push_error(message)


func _layout(panel: Control) -> void:
	var screen := Rect2(0, 0, 360, 640)
	for node in panel.find_children("*", "Control", true, false):
		if node.is_visible_in_tree():
			_check(screen.encloses(node.get_global_rect()), "Offscreen: %s" % node)


func _run() -> void:
	var game := preload("res://main.tscn").instantiate()
	var progress := Progress.new(PATH)
	progress.data.settings["Sound"] = false
	game.progress = progress
	root.add_child(game)
	await process_frame
	game.menu_button.pressed.emit()
	var menu = game.menu
	menu.open(menu.PAGES.find("Settings"))
	await process_frame
	await process_frame
	_layout(menu)
	var before := progress.data.duplicate(true)
	var feet: Vector2 = game.player.position
	var quit_before := quit_on_go_back
	menu._demo_button.pressed.emit()
	var demo: Demo = menu._guide.get_child(0)
	await process_frame
	await process_frame
	_layout(menu)
	_check(paused and not game.controls.visible and not menu._rows.visible, "Demo isolates gameplay")
	_check(demo._time > 0, "Demo runs while paused")
	demo._process(9)
	_check(not demo.is_processing(), "Stops after one pass")
	menu._guide.get_child(1).pressed.emit()
	_check(demo.is_processing() and demo._time == 0, "Replay starts from the tap")
	demo._process(1)
	_check(demo._hero.position.y < 140, "Tap launches preview")
	demo._process(4)
	var turn := demo._hero.position
	demo._process(2)
	_check(demo._hero.position.x < turn.x and demo._hero.position.y < turn.y, "Reverse and second jump")
	menu._guide.get_child(-1).pressed.emit()
	_check(paused and menu._demo_button.has_focus(), "Back returns to settings")
	_check(progress.data == before and game.player.position == feet, "No run or progress changes")
	progress.data.settings["Reduce motion"] = true
	menu._demo_button.pressed.emit()
	demo = menu._guide.get_child(0)
	await process_frame
	await process_frame
	_check(demo._time == 0 and not demo._hero.is_processing(), "Reduced motion freezes preview")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	root.push_input(cancel)
	_check(paused and menu._rows.visible and not menu._guide, "Cancel dismisses only the demo")
	menu._demo_button.pressed.emit()
	_check(not quit_on_go_back, "Android back must not quit during demo")
	menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	_check(paused and menu._rows.visible and quit_on_go_back == quit_before, "Android back restores settings")
	menu._rows.get_child(-1).pressed.emit()
	_check(not paused and game.controls.visible, "Resume restores controls")
	game.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".new", ".bak.new"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))
	print("Demo tests: %d failures" % failures)
	quit(int(failures > 0))
