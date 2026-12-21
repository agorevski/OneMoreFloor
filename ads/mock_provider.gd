extends VBoxContainer

var _title := Label.new()
var complete := Button.new()
var cancel := Button.new()
var _callback: Callable


func _ready() -> void:
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", Color("ffda77"))
	add_child(_title)
	for button in [complete, cancel]:
		button.custom_minimum_size.y = 56
		add_child(button)
	complete.text = "Simulate completion"
	complete.pressed.connect(_finish.bind(true))
	cancel.pressed.connect(_finish.bind(false))
	hide()


func present(caption: String, rewarded: bool, callback: Callable) -> void:
	_callback = callback
	_title.text = "OFFLINE MOCK AD\n" + caption
	complete.visible = rewarded
	cancel.text = "Cancel • no reward" if rewarded else "Close interstitial"
	show()
	cancel.grab_focus()


func dismiss() -> void:
	_callback = Callable()
	hide()


func _finish(success: bool) -> void:
	var callback := _callback
	dismiss()
	if callback.is_valid():
		callback.call(success)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish(false)
