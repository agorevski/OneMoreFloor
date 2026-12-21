extends RefCounted

const Templates := preload("res://generation/templates.gd")
const THEMES := [
	"Abandoned Tower", "Industrial Tower", "Neon Tower", "Frozen Tower",
	"Haunted Tower", "Sky Tower", "Volcano Tower", "Clockwork Tower",
	"Space Tower", "The Summit",
]
const BOSS_INTERVAL := 10


static func budget(number: int) -> int:
	return mini(15, 1 + floori((number - 1) / 10.0))


static func theme(number: int) -> String:
	return THEMES[mini(budget(number), THEMES.size()) - 1]


static func eligible(number: int) -> Array:
	var tier := budget(number)
	var boss := number % BOSS_INTERVAL == 0
	var choices := []
	for layout in Templates.CATALOG:
		if (layout[1] == "boss") != boss or layout[2] > tier:
			continue
		if number <= 3 and layout[1] != "basic":
			continue
		if layout[2] < maxi(1, mini(9, tier - 4)):
			continue
		choices.append(layout)
	return choices


static func obstacle_count(number: int) -> int:
	if number <= 3:
		return 0
	if number > 130:
		return 5
	if number > 90:
		return 4
	if number > 50:
		return 3
	return 2 if number > 20 else 1


static func speed(number: int) -> float:
	return 1.0 + minf((number - 1) * 0.002, 0.30)


static func window(number: int) -> float:
	return maxf(1.0, 1.6 - (number - 1) * 0.004)


static func bonus(number: int, rng: RandomNumberGenerator) -> bool:
	return number % BOSS_INTERVAL == 0 or rng.randf() < 0.20


static func mechanic(primary: String, slot: int, number: int, rng: RandomNumberGenerator) -> String:
	if slot == 0 or number <= 100:
		return primary
	var mix := ["spikes", "crumbling", "laser", "conveyor", "wind", "moving", "rotating"]
	var options := mini(mix.size(), 2 + budget(number) - 10)
	return mix[rng.randi_range(0, options - 1)]
