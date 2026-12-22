extends ColorRect

signal chosen(relic: String)

const OPTIONS := {
	"Feather": "Tap again in midair for a second jump.\nOne charge per room.",
	"Aegis": "Survive one hit or fall.\nReturn to the room entrance.",
	"Lodestone": "Pull in coins from farther away.\nEach pickup scores double.",
}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color("0e0b25ed")
	var rows := VBoxContainer.new()
	rows.position = Vector2(22, 120)
	rows.size.x = 316
	rows.add_theme_constant_override("separation", 12)
	add_child(rows)
	var title := Label.new()
	title.text = "CHOOSE A RELIC"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("ffda75"))
	title.add_theme_font_size_override("font_size", 22)
	rows.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "For the next three rooms"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(subtitle)
	for relic in OPTIONS:
		var card := Button.new()
		card.text = relic.to_upper() + "\n" + OPTIONS[relic]
		card.add_theme_font_size_override("font_size", 15)
		card.add_theme_color_override("font_color", Color("a6ffe5"))
		card.custom_minimum_size.y = 90
		card.pressed.connect(_choose.bind(relic))
		rows.add_child(card)
	hide()


func offer() -> void:
	show()
	get_child(0).get_child(2).grab_focus()


func _choose(relic: String) -> void:
	if visible:
		hide()
		chosen.emit(relic)
