extends SceneTree

const Generator := preload("res://generation/generator.gd")
const Difficulty := preload("res://generation/difficulty_manager.gd")
const Templates := preload("res://generation/templates.gd")
const Validator := preload("res://generation/validator.gd")


func _initialize() -> void:
	var invalid := 0
	var unreachable := 0
	var usage := {}
	var tiers := {}
	var eligible := {}
	var generated_usec := 0
	var bosses := 0
	var mixed := 0
	var variants := {}
	for layout in Templates.CATALOG:
		usage[layout[0]] = 0
	for n in range(1, 201):
		eligible[n] = Difficulty.eligible(n).map(func(row): return row[0])
	for seed_value in range(1, 51):
		var previous := ""
		for n in range(1, 201):
			var start := Time.get_ticks_usec()
			var data := Generator.generate(n, seed_value)
			generated_usec += Time.get_ticks_usec() - start
			var error := Validator.validate(data)
			if not error.is_empty():
				unreachable += 1
			elif data != Generator.generate(n, seed_value):
				error = "seed mismatch"
			elif data.id == previous:
				error = "immediate repeat"
			elif data.theme != Difficulty.THEMES[floori((n - 1) / 3.0) % 10]:
				error = "incorrect theme"
			elif data.difficulty != mini(15, ceili(n / 3.0)):
				error = "incorrect difficulty"
			elif data.id not in eligible[n] or (data.kind == "boss") != (n % 5 == 0):
				error = "ineligible layout"
			elif n <= 3 and data.kind != ["basic", "moving", "spikes"][n - 1]:
				error = "incorrect introduction"
			else:
				if n == 100:
					variants[hash(data.steps)] = true
				var count := 0
				var combination := false
				for step in data.steps:
					if step.mechanic != "basic":
						count += 1
						combination = combination or step.mechanic != data.kind
				if count > Difficulty.obstacle_count(n):
					error = "over budget"
				elif n in [2, 3] and (count != 1 or combination):
					error = "missing introductory obstacle"
				elif n >= 4 and not combination:
					error = "missing mixed mechanics"
				usage[data.id] += 1
				tiers[data.difficulty] = tiers.get(data.difficulty, 0) + 1
				bosses += int(data.kind == "boss")
				mixed += int(combination)
			previous = data.id
			if not error.is_empty():
				invalid += 1
				if invalid <= 10:
					push_error("Floor %d seed %d: %s" % [n, seed_value, error])
	print("10,000 floors; invalid=%d unreachable=%d bosses=%d mixed=%d" % [invalid, unreachable, bosses, mixed])
	print("Tiers: ", tiers)
	print("Usage: ", usage)
	print("Generation only: %d us, %.2f us/floor" % [generated_usec, generated_usec / 10000.0])
	quit(int(invalid > 0 or 0 in usage.values() or bosses != 2000 or mixed != 9850 or variants.size() < 2))
