extends RefCounted

const MAX_COMBO := 5

var points := 0
var combo := 1
var near_misses := 0
var perfect_floors := 0
var _floor_coins := 0


func collect_coin(bonus := false) -> void:
	if not bonus:
		_floor_coins += 1
	points += (50 if bonus else 10) * combo


func near_miss() -> void:
	near_misses += 1
	points += 25 * combo


func complete_floor(required_coins: int, boss: bool) -> void:
	var perfect := _floor_coins == required_coins
	var reward := 300 if boss else 100
	if perfect:
		reward += 50
		perfect_floors += 1
	points += reward * combo
	combo = mini(combo + 1, MAX_COMBO) if perfect else 1
	_floor_coins = 0
