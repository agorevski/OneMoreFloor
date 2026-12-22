extends RefCounted

const Templates := preload("res://generation/templates.gd")
const THEMES := [
	"Abandoned Tower", "Industrial Tower", "Neon Tower", "Frozen Tower",
	"Haunted Tower", "Sky Tower", "Volcano Tower", "Clockwork Tower",
	"Space Tower", "The Summit",
]
const BOSS_INTERVAL := 5
const FLOORS_PER_THEME := 3


static func budget(number: int) -> int:
	return mini(15, ceili(number / 3.0))


static func theme_index(number: int) -> int:
	return floori((number - 1) / float(FLOORS_PER_THEME)) % THEMES.size()


static func theme(number: int) -> String:
	return THEMES[theme_index(number)]


static func eligible(number: int) -> Array:
	var tier := budget(number)
	var boss := number % BOSS_INTERVAL == 0
	var choices := []
	var intro := ["basic", "moving", "spikes"]
	for layout in Templates.CATALOG:
		if (layout[1] == "boss") != boss or layout[2] > tier:
			continue
		if number <= 3 and layout[1] != intro[number - 1]:
			continue
		if number > 3 and (layout[1] == "basic" or layout[2] < mini(5, tier - 6)):
			continue
		choices.append(layout)
	return choices


static func obstacle_count(number: int) -> int:
	if number == 1:
		return 0
	if number >= 31:
		return 5
	if number >= 16:
		return 4
	if number >= 8:
		return 3
	return 2 if number >= 4 else 1


static func speed(number: int) -> float:
	return 1.0 + minf((number - 1) * 0.01, 0.30)


static func window(number: int) -> float:
	return maxf(1.0, 1.6 - (number - 1) * 0.02)


static func bonus(number: int, rng: RandomNumberGenerator) -> bool:
	return number % BOSS_INTERVAL == 0 or rng.randf() < 0.20


static func mechanic(primary: String, slot: int, number: int, rng: RandomNumberGenerator) -> String:
	if slot == 0:
		return primary
	var mix := ["moving", "spikes", "crumbling", "laser", "conveyor", "wind", "rotating"]
	mix.resize(mini(mix.size(), budget(number) + 1))
	mix.erase(primary)
	return mix[rng.randi_range(0, mix.size() - 1)]
