extends SceneTree

const Generator := preload("res://generation/generator.gd")
const Difficulty := preload("res://generation/difficulty_manager.gd")
const Templates := preload("res://generation/templates.gd")
const Validator := preload("res://generation/validator.gd")
const Player := preload("res://player/player.gd")
const Floor := preload("res://core/floor.gd")

var failures := 0
var pending := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var config := Generator.generate(10)
	_check(config == Generator.generate(10, 1), "Default seed")
	_check(config.kind == "boss" and config.bonus, "Boss reward")
	_check(Difficulty.theme(3) == "Abandoned Tower" and Difficulty.theme(4) == "Industrial Tower", "Theme crossover")
	_check(Difficulty.theme(30) == "The Summit" and Difficulty.theme(31) == Difficulty.theme(1), "Theme loop")
	_check(Difficulty.budget(31) > Difficulty.budget(30), "Difficulty does not reset")
	_check(not Validator.jump_error(10, 73, false, false, 1.0).is_empty(), "Excessive rise")
	_check(not Validator.jump_error(10, 18, true, true, 1.0).is_empty(), "Swept platform collision")
	_check(Validator.jump_error(75, 50, false, false, 1.3).is_empty(), "Ordinary jump")
	_check(not Validator.jump_error(75, 50, true, true, 1.3).is_empty(), "Opposed rotating extremes")
	var hazard: Dictionary = config.steps.filter(func(step): return step.mechanic == "boss")[0]
	hazard.side *= -1
	_check(not Validator.validate(config).is_empty(), "Approach edge blocked")
	hazard.side *= -1
	hazard.width = 48
	_check(not Validator.validate(config).is_empty(), "Insufficient hazard clearance")
	config = Generator.generate(1)
	config.steps[0].x = 290
	_check(not Validator.validate(config).is_empty(), "Excessive span")
	config = Generator.generate(1)
	config.steps[0].x = 54
	config.steps[0].mechanic = "moving"
	_check(Validator.validate(config).begins_with("platform outside"), "Motion through wall")
	config = Generator.generate(10)
	config.window = 0.9
	_check(not Validator.validate(config).is_empty(), "Timing too tight")
	var visited := {}
	var paths := {}
	for layout in Templates.CATALOG:
		var direction := signi(layout[3][0] - Templates.DOOR_X)
		var path := []
		for x in layout[3]:
			path.append(direction * (x - Templates.DOOR_X))
		for other in paths:
			var separation := 0
			for i in path.size():
				separation = maxi(separation, absi(path[i] - other[i]))
			_check(separation >= 20, "Near-duplicate routes: %s and %s" % [paths[other], layout[0]])
		paths[path] = layout[0]
	_check(paths.size() >= 55, "Too few distinct routes")
	for seed_value in range(1, 51):
		if visited.size() == Templates.CATALOG.size():
			break
		for n in range(1, 201):
			var floor_data := Generator.generate(n, seed_value)
			if visited.has(floor_data.id):
				continue
			visited[floor_data.id] = true
			pending += 1
			_climb(n, seed_value, floor_data, visited.size() * 400)
	_check(visited.size() == Templates.CATALOG.size(), "Missing routes")
	while pending:
		await physics_frame
	print("Generation tests: %d distinct live routes, %d failures" % [visited.size(), failures])
	quit(int(failures > 0))


func _climb(number: int, run_seed: int, data: Dictionary, offset: int) -> void:
	var stage := Floor.new()
	stage.setup(number, run_seed)
	stage.position.x = offset
	if number != 1:
		stage.add_platform(Floor.ENTRY, Templates.DOOR_WIDTH)
	var player := Player.new()
	stage.hazard_hit.connect(player.die)
	root.add_child(stage)
	root.add_child(player)
	player.set_physics_process(false)
	player.reset_at(stage.to_global(Floor.ENTRY))
	await physics_frame
	for i in 2:
		player._physics_process(1.0 / 60)
		await physics_frame
	for i in 6:
		var target: int = data.steps[i].x if i < 5 else Templates.DOOR_X
		player.jump_pressed()
		for tick in 45:
			var delta_x: float = target + offset - player.position.x
			player.direction = signf(delta_x) if absf(delta_x) > 1.5 else 0.0
			player._physics_process(1.0 / 60)
			stage.check_player(player)
			await physics_frame
			if player.is_on_floor() or player.dead:
				break
		player.jump_released()
		_check(player.is_on_floor() and absf(player.position.y + (i + 1) * Templates.RISE) < 4,
			"%s step %d: missed ledge at %s" % [data.id, i, player.position])
	_check(not player.dead and stage.cleared, "%s: exit not reached" % data.id)
	player.free()
	stage.free()
	pending -= 1
