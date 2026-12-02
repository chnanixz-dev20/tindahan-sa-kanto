extends Node

const SAVE_PATH = "user://tindahan_progress.cfg"

var selected_difficulty: String = "easy"
var selected_round: int = 1

var medium_unlocked: bool = false
var hard_unlocked: bool = false
var total_rounds_completed: int = 0
var total_coins: int = 0
var player_level: int = 1
var player_xp: int = 0

var pending_unlocks: Array = []

var highest_round: Dictionary = {
	"easy": 1,
	"medium": 1,
	"hard": 1
}
var round_records: Dictionary = {
	"easy": {},
	"medium": {},
	"hard": {}
}

# Level-based Food, Drink & Dessert Unlocks
const FOOD_CATALOG = {
	# TUSOK-TUSOK (Foods)
	"fishball":       {"name": "Fish Ball",     "category": "food",    "price": 10, "unlock_level": 1},
	"tempura":        {"name": "Tempura",       "category": "food",    "price": 15, "unlock_level": 2},
	"kwekkwek":       {"name": "Kwek-Kwek",     "category": "food",    "price": 20, "unlock_level": 5},
	"kikiam":         {"name": "Kikiam",        "category": "food",    "price": 15, "unlock_level": 10},
	"isaw":           {"name": "Isaw",          "category": "food",    "price": 15, "unlock_level": 15},
	"chickenfeet":    {"name": "Chicken Feet",  "category": "food",    "price": 20, "unlock_level": 20},
	"hotdogballs":    {"name": "Hotdog Balls",  "category": "food",    "price": 20, "unlock_level": 25},
	# PALAMIG (Drinks)
	"bukojuice":      {"name": "Buko Juice",    "category": "drink",   "price": 15, "unlock_level": 3},
	"bluelemonade":   {"name": "Blue Lemonade", "category": "drink",   "price": 15, "unlock_level": 14},
	"gulamanpalamig": {"name": "Gulaman",       "category": "drink",   "price": 15, "unlock_level": 19},
	# DESSERTS
	"turon":          {"name": "Turon",         "category": "dessert", "price": 15, "unlock_level": 7},
	"bananacue":      {"name": "Banana Cue",    "category": "dessert", "price": 15, "unlock_level": 12},
	"kamotecue":      {"name": "Kamote Cue",    "category": "dessert", "price": 20, "unlock_level": 17},
	"lumpia":         {"name": "Lumpia",        "category": "dessert", "price": 20, "unlock_level": 21},
	"kutsinta":       {"name": "Kutsinta",      "category": "dessert", "price": 15, "unlock_level": 24},
}

# Daily Missions
var mission_date: String = ""
var daily_missions: Array = [
	{"id": "serve_customers", "title": "Serve 10 Customers", "target": 10, "progress": 0, "reward": 100, "claimed": false},
	{"id": "win_rounds",      "title": "Complete 3 Rounds",  "target": 3,  "progress": 0, "reward": 150, "claimed": false},
	{"id": "earn_coins",      "title": "Earn ₱200 in Sales", "target": 200,"progress": 0, "reward": 200, "claimed": false},
]

# 5-Tier Tindero Rank System
const RANKS = [
	{"title": "Baguhang Tindero", "min_coins": 0},
	{"title": "Suki Sa Kanto", "min_coins": 500},
	{"title": "Batikang Kusinero", "min_coins": 1500},
	{"title": "Hari ng Tusok-Tusok", "min_coins": 3500},
	{"title": "Alamat ng Kanto", "min_coins": 7500},
]

# Stall Skins
const STALL_SKIN_ORDER = ["default", "friday13", "christmas"]
const STALL_SKINS = {
	"default": {
		"name": "Classic Kahoy",
		"unlock_round": 0,
		"texture": preload("res://assets/stall_default.png")
	},
	"friday13": {
		"name": "Friday The 13th",
		"unlock_round": 10,
		"texture": preload("res://assets/stall_friday13.png")
	},
	"christmas": {
		"name": "Christmas Season",
		"unlock_round": 20,
		"texture": preload("res://assets/stall_christmas.png")
	}
}

# Calculator Skins
const CALC_SKIN_ORDER = ["default", "friday13", "christmas"]
const CALCULATOR_SKINS = {
	"default": {
		"name": "Classic Kahoy Calc",
		"unlock_round": 0,
		"texture": preload("res://assets/skin1_calcu.png")
	},
	"friday13": {
		"name": "Friday The 13th Calc",
		"unlock_round": 10,
		"texture": preload("res://assets/skin2_calcu.png")
	},
	"christmas": {
		"name": "Christmas Calc",
		"unlock_round": 20,
		"texture": preload("res://assets/skin3_calcu.png")
	}
}

# Place / Background Skins
const SETTING_SKIN_ORDER = ["default", "colon", "fuente"]
const SETTING_SKINS = {
	"default": {
		"name": "School Street",
		"unlock_round": 0,
		"texture": preload("res://assets/backgroundgame.png")
	},
	"colon": {
		"name": "Colon Night Market",
		"unlock_round": 10,
		"texture": preload("res://assets/colon_night_market.png")
	},
	"fuente": {
		"name": "Fuente Osmeña Circle",
		"unlock_round": 20,
		"texture": preload("res://assets/FuenteOsmeniaCircle.png")
	}
}

var equipped_stall_skin: String = "default"
var equipped_calc_skin: String = "default"
var equipped_setting_skin: String = "default"

func _ready() -> void:
	load_progress()
	recalculate_player_level()
	check_daily_reset()

func get_xp_for_next_level() -> int:
	return roundi(100.0 * pow(1.4, player_level - 1))

func recalculate_player_level() -> int:
	while player_xp >= get_xp_for_next_level():
		player_xp -= get_xp_for_next_level()
		player_level += 1
	return player_level

func add_xp(amount: int) -> Array:
	var old_level := player_level
	player_xp += amount
	var new_level := recalculate_player_level()
	save_progress()
	
	var unlocks: Array = []
	for lvl in range(old_level + 1, new_level + 1):
		unlocks.append_array(get_unlocks_for_level(lvl))
	pending_unlocks.append_array(unlocks)
	return unlocks

func award_change_xp(is_correct: bool) -> Dictionary:
	var required_xp: int = get_xp_for_next_level()
	var pct: float = randf_range(0.08, 0.10) if is_correct else randf_range(0.03, 0.05)
	var gained_xp: int = max(1, roundi(required_xp * pct))
	var unlocks: Array = add_xp(gained_xp)
	return {
		"xp_gained": gained_xp,
		"unlocks": unlocks
	}

func get_unlocks_for_level(lvl: int) -> Array:
	var unlocks: Array = []
	for key in FOOD_CATALOG.keys():
		var item = FOOD_CATALOG[key]
		if item["unlock_level"] == lvl:
			unlocks.append({"type": "FOOD", "name": item["name"], "key": key})
	return unlocks

func get_unlocks_for_round(round_count: int) -> Array:
	var unlocks: Array = []
	for skin_id in STALL_SKIN_ORDER:
		var skin = STALL_SKINS[skin_id]
		if skin["unlock_round"] == round_count and round_count > 0:
			unlocks.append({"type": "STALL SKIN", "name": skin["name"], "texture": skin["texture"]})
	for calc_id in CALC_SKIN_ORDER:
		var calc = CALCULATOR_SKINS[calc_id]
		if calc["unlock_round"] == round_count and round_count > 0:
			unlocks.append({"type": "CALCULATOR", "name": calc["name"], "texture": calc["texture"]})
	for place_id in SETTING_SKIN_ORDER:
		var place = SETTING_SKINS[place_id]
		if place["unlock_round"] == round_count and round_count > 0:
			unlocks.append({"type": "PLACE", "name": place["name"], "texture": place["texture"]})
	return unlocks

func check_daily_reset() -> void:
	var today = Time.get_date_string_from_system()
	if mission_date != today:
		mission_date = today
		for m in daily_missions:
			m["progress"] = 0
			m["claimed"] = false
		save_progress()

func add_mission_progress(mission_id: String, amount: int) -> void:
	check_daily_reset()
	for m in daily_missions:
		if m["id"] == mission_id and not m["claimed"]:
			m["progress"] = min(m["target"], m["progress"] + amount)
	save_progress()

func claim_mission_reward(index: int) -> int:
	if index < 0 or index >= daily_missions.size():
		return 0
	var m = daily_missions[index]
	if m["progress"] >= m["target"] and not m["claimed"]:
		m["claimed"] = true
		var reward: int = m["reward"]
		add_coins(reward)
		return reward
	return 0

func get_current_rank() -> Dictionary:
	var current_idx := 0
	for i in RANKS.size():
		if total_coins >= RANKS[i]["min_coins"]:
			current_idx = i
	var current = RANKS[current_idx]
	var is_max = (current_idx == RANKS.size() - 1)
	var next_tier = current if is_max else RANKS[current_idx + 1]
	return {
		"index": current_idx,
		"title": current["title"],
		"min_coins": current["min_coins"],
		"next_coins": next_tier["min_coins"],
		"next_title": next_tier["title"],
		"is_max": is_max
	}

func is_skin_unlocked(category: String, skin_id: String) -> bool:
	var catalog = STALL_SKINS if category == "stall" else (CALCULATOR_SKINS if category == "calc" else SETTING_SKINS)
	if not catalog.has(skin_id):
		return false
	return total_rounds_completed >= catalog[skin_id]["unlock_round"]

func equip_skin(category: String, skin_id: String) -> void:
	if not is_skin_unlocked(category, skin_id):
		return
	if category == "stall":
		equipped_stall_skin = skin_id
	elif category == "calc":
		equipped_calc_skin = skin_id
	else:
		equipped_setting_skin = skin_id
	save_progress()

func add_coins(amount: int) -> Array:
	total_coins += amount
	add_mission_progress("earn_coins", amount)
	save_progress()
	return []

func record_round_result(diff: String, round_num: int, stars: int, percent: int) -> Array:
	var new_unlocks: Array = []
	if stars < 1:
		return new_unlocks
		
	total_rounds_completed += 1
	add_mission_progress("win_rounds", 1)
	var round_skin_unlocks = get_unlocks_for_round(total_rounds_completed)
	new_unlocks.append_array(round_skin_unlocks)
	pending_unlocks.append_array(round_skin_unlocks)
	
	var records: Dictionary = round_records.get(diff, {})
	var prev = records.get(round_num, {"stars": 0, "percent": 0})
	if stars > prev["stars"] or percent > prev["percent"]:
		records[round_num] = {
			"stars": max(stars, prev["stars"]),
			"percent": max(percent, prev["percent"])
		}
		round_records[diff] = records
		
	if round_num + 1 > highest_round.get(diff, 1):
		highest_round[diff] = round_num + 1
		
	if diff == "easy" and round_num >= 5:
		medium_unlocked = true
	elif diff == "medium" and round_num >= 5:
		hard_unlocked = true
		
	save_progress()
	return new_unlocks

func save_progress() -> void:
	var config = ConfigFile.new()
	config.set_value("progress", "medium_unlocked", medium_unlocked)
	config.set_value("progress", "hard_unlocked", hard_unlocked)
	config.set_value("progress", "total_rounds_completed", total_rounds_completed)
	config.set_value("progress", "total_coins", total_coins)
	config.set_value("progress", "player_level", player_level)
	config.set_value("progress", "player_xp", player_xp)
	config.set_value("progress", "highest_round", highest_round)
	config.set_value("progress", "round_records", round_records)
	config.set_value("skins", "equipped_stall", equipped_stall_skin)
	config.set_value("skins", "equipped_calc", equipped_calc_skin)
	config.set_value("skins", "equipped_setting", equipped_setting_skin)
	config.set_value("missions", "date", mission_date)
	config.set_value("missions", "list", daily_missions)
	config.save(SAVE_PATH)

func load_progress() -> void:
	var config = ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		medium_unlocked = config.get_value("progress", "medium_unlocked", false)
		hard_unlocked = config.get_value("progress", "hard_unlocked", false)
		total_rounds_completed = config.get_value("progress", "total_rounds_completed", 0)
		total_coins = config.get_value("progress", "total_coins", 0)
		player_level = config.get_value("progress", "player_level", 1)
		player_xp = config.get_value("progress", "player_xp", 0)
		highest_round = config.get_value("progress", "highest_round", {"easy": 1, "medium": 1, "hard": 1})
		round_records = config.get_value("progress", "round_records", {"easy": {}, "medium": {}, "hard": {}})
		equipped_stall_skin = config.get_value("skins", "equipped_stall", "default")
		equipped_calc_skin = config.get_value("skins", "equipped_calc", "default")
		equipped_setting_skin = config.get_value("skins", "equipped_setting", "default")
		mission_date = config.get_value("missions", "date", "")
		var saved_missions = config.get_value("missions", "list", [])
		if saved_missions.size() == daily_missions.size():
			daily_missions = saved_missions
