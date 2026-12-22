extends RefCounted

const Economy := preload("res://progression/economy.gd")
const Storage := preload("res://progression/storage.gd")
const Difficulty := preload("res://generation/difficulty_manager.gd")
const VERSION := 1

var data := {
	"version": VERSION, "balance": 0, "selected": "Rookie",
	"characters": {}, "upgrades": {}, "achievements": {},
	"stats": {"runs": 0, "deaths": 0, "highest": 1, "best_score": 0, "floors": 0,
		"perfect": 0, "near_misses": 0, "bosses": 0, "pickups": 0, "earned": 0},
	"daily": {"day": 0, "clears": 0, "claimed": false, "ad": false},
	"settings": {"Vibration": false, "Reduce motion": false, "High contrast": false},
	"next_shield": false,
}
var run_coins := 0
var shield := false
var ended := false
var doubled := false
var revived := false
var save_failed := false
var _floor := 1
var _start_bonus := 0
var _storage: Storage
var _clock: Callable


func _init(path := "user://progress.json", clock := Time.get_unix_time_from_system) -> void:
	_clock = clock
	for character in Economy.CHARACTERS:
		data.characters[character] = Economy.CHARACTERS[character] == 0
	for upgrade in Economy.UPGRADES:
		data.upgrades[upgrade] = 0
	for achievement in Economy.ACHIEVEMENTS:
		data.achievements[achievement] = false
	_storage = Storage.new(path)
	data = _storage.load_data(data, _valid)
	# Older version 1 saves predate audio. Keep Sound optional during validation.
	if not data.settings.get("Sound") is bool:
		data.settings.Sound = true
	refresh_daily()


func _valid(state: Dictionary) -> bool:
	if state.version != VERSION or state.stats.highest < 1:
		return false
	if not Economy.CHARACTERS.has(state.selected) or not state.characters[state.selected]:
		return false
	for character in Economy.CHARACTERS:
		if Economy.CHARACTERS[character] == 0 and not state.characters[character]:
			return false
	for upgrade in Economy.UPGRADES:
		if state.upgrades[upgrade] > Economy.UPGRADES[upgrade].size():
			return false
	var goal := _goal(state.daily.day)
	return state.daily.clears <= goal and state.daily.claimed == (state.daily.clears == goal)


func _save() -> void:
	save_failed = not _storage.save_data(data)
	if save_failed:
		push_warning("Progress could not be saved")


func _transact(amount: int) -> bool:
	if data.balance + amount < 0:
		return false
	data.balance += amount
	data.stats.earned += maxi(amount, 0)
	return true


func select(character: String) -> bool:
	if not Economy.CHARACTERS.has(character):
		return false
	if not data.characters[character]:
		if not _transact(-Economy.CHARACTERS[character]):
			return false
		data.characters[character] = true
	data.selected = character
	_save()
	return true


func buy(upgrade: String) -> bool:
	if not Economy.UPGRADES.has(upgrade):
		return false
	var costs: Array = Economy.UPGRADES[upgrade]
	var level: int = data.upgrades[upgrade]
	if level >= costs.size() or not _transact(-costs[level]):
		return false
	data.upgrades[upgrade] += 1
	_save()
	return true


func toggle(setting: String) -> void:
	if data.settings.has(setting):
		data.settings[setting] = not data.settings[setting]
		_save()


func theme_unlocked(index: int) -> bool:
	return index >= 0 and index < Difficulty.THEMES.size() and data.stats.highest > index * Difficulty.FLOORS_PER_THEME


func refresh_daily() -> void:
	var day := floori(_clock.call() / 86400.0)
	if day > data.daily.day:
		data.daily = {"day": day, "clears": 0, "claimed": false, "ad": false}


func _goal(day: int) -> int:
	return Economy.DAILY_GOALS[day % Economy.DAILY_GOALS.size()]


func daily_goal() -> int:
	return _goal(data.daily.day)


func begin_run(extra_start: int) -> void:
	run_coins = 0
	_floor = 1
	ended = false
	doubled = false
	revived = false
	shield = data.next_shield or data.upgrades["One-time shield"] > 0
	data.next_shield = false
	_start_bonus = data.upgrades["Starting bonus"] * Economy.START_STEP + extra_start
	data.stats.runs += 1
	_save()


func _earn(amount: int, points: int) -> void:
	_transact(amount)
	run_coins += amount
	data.stats.best_score = maxi(data.stats.best_score, points)
	_save()


func pickup(bonus: bool, points: int) -> void:
	if not ended:
		data.stats.pickups += 1
		_earn(Economy.BONUS if bonus else Economy.PICKUP, points)


func near_miss(points: int) -> void:
	if not ended:
		data.stats.near_misses += 1
		_earn(0, points)


func clear(number: int, perfect: bool, points: int) -> void:
	if ended or number != _floor:
		return
	_floor += 1
	var boss := number % Difficulty.BOSS_INTERVAL == 0
	data.stats.highest = maxi(data.stats.highest, _floor)
	data.stats.floors += 1
	data.stats.bosses += int(boss)
	data.stats.perfect += int(perfect)
	for title in Economy.ACHIEVEMENTS:
		var rule: Array = Economy.ACHIEVEMENTS[title]
		if not data.achievements[title] and data.stats[rule[0]] >= rule[1]:
			data.achievements[title] = true
			_transact(rule[2])
	refresh_daily()
	if not data.daily.claimed:
		data.daily.clears += 1
		if data.daily.clears == daily_goal():
			data.daily.claimed = true
			_transact(Economy.DAILY_REWARD)
	# Pay out on first clear rather than enabling a restart loop.
	var reward := Economy.BOSS if boss else Economy.CLEAR
	_earn(reward + _start_bonus, points)
	_start_bonus = 0


func end_run() -> void:
	if not ended:
		ended = true
		data.stats.deaths += 1
		_save()


func grant_ad_reward(kind: String, run_id: int) -> bool:
	if not ended or data.stats.runs != run_id:
		return false
	refresh_daily()
	match kind:
		"daily":
			if data.daily.ad:
				return false
			data.daily.ad = true
			_transact(Economy.DAILY_AD)
		"double":
			if doubled or run_coins == 0:
				return false
			doubled = true
			_transact(run_coins)
		"shield":
			if data.next_shield or data.upgrades["One-time shield"] > 0:
				return false
			data.next_shield = true
		"revive":
			if revived or doubled:
				return false
			revived = true
			ended = false
		_:
			return false
	_save()
	return true
