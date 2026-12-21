extends RefCounted

const DifficultyManager := preload("res://generation/difficulty_manager.gd")
const Templates := preload("res://generation/templates.gd")
const Validator := preload("res://generation/validator.gd")


static func generate(number: int, run_seed: int = 1) -> Dictionary:
	number = maxi(1, number)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, number])
	var choices := DifficultyManager.eligible(number)
	var start := rng.randi_range(0, choices.size() - 1)
	for offset in choices.size():
		var layout: Array = choices[(start + offset) % choices.size()]
		var result := _build(layout, number, rng)
		var error := Validator.validate(result)
		if error.is_empty():
			return result
		push_error("Invalid template %s on floor %d, seed %d: %s" % [layout[0], number, run_seed, error])
	return {}


static func _build(layout: Array, number: int, rng: RandomNumberGenerator) -> Dictionary:
	var steps := []
	var mirror := rng.randi_range(0, 1) * 2 - 1
	var previous := Templates.DOOR_X
	for i in layout[3].size():
		var x: int = Templates.DOOR_X + mirror * (layout[3][i] - Templates.DOOR_X)
		var slot: int = layout[5].find(i)
		var mechanic := "basic"
		if slot >= 0 and slot < DifficultyManager.obstacle_count(number):
			mechanic = DifficultyManager.mechanic(layout[1], slot, number, rng)
		steps.append({"x": x, "width": layout[4], "mechanic": mechanic, "side": signi(x - previous)})
		previous = x
	return {
		"id": layout[0], "theme": DifficultyManager.theme(number),
		"difficulty": DifficultyManager.budget(number), "kind": layout[1], "steps": steps,
		"speed": DifficultyManager.speed(number), "window": DifficultyManager.window(number),
		"bonus": DifficultyManager.bonus(number, rng),
	}
