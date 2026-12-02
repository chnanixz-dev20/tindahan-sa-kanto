extends Node2D

const CUSTOMER = preload("res://scenes/customer.tscn")
const FOOD_ITEM = preload("res://scenes/food_item.tscn")

var student = preload("res://assets/character1.png")

var others = [
	preload("res://assets/character2.png"),
	preload("res://assets/character3.png"),
	preload("res://assets/character4.png"),
	preload("res://assets/character5.png"),
]

var spawn_points = [
	Vector2(400, 380),
	Vector2(600, 380),
	Vector2(800, 380),	
]

@onready var food_slots = [
	$FoodDisplay/slot1,
	$FoodDisplay/slot2,
	$FoodDisplay/slot3,
	$FoodDisplay/slot4,
	$FoodDisplay/slot5
]
@onready var drink_slots = [
	$DrinkDisplay/drinks1
]
@onready var dessert_slots = [
	$DessertDisplay/Dessert1,
	$DessertDisplay/dessert2
]

@onready var round_label: Label = $RoundLabel
@onready var customer_label: Label = $CustomerLabel
@onready var money_label: Label = $MoneyLabel

var food_index := 0
var drink_index := 0
var dessert_index := 0

var current_round := 1
var total_money := 0
var round_money := 0
var round_xp := 0
var customers_total := 5
var customers_arrived := 0
var customers_finished := 0
var customers_served := 0

var active_menu: Array = []
var active_customer: Node2D = null

var item_prices = {
	"fishball": 10,
	"tempura": 15,
	"kwekkwek": 20,
	"kikiam": 15,
	"isaw": 15,
	"chickenfeet": 20,
	"hotdogballs": 20,
	"bukojuice": 15,
	"bluelemonade": 15,
	"lemonadeblue": 15,
	"gulamanpalamig": 15,
	"turon": 15,
	"bananacue": 15,
	"kamotecue": 20,
	"lumpia": 20,
	"kutsinta": 15
}

func _ready() -> void:
	current_round = GameData.selected_round
	apply_difficulty_settings()
	
	if GameData.STALL_SKINS.has(GameData.equipped_stall_skin):
		$stall.texture = GameData.STALL_SKINS[GameData.equipped_stall_skin]["texture"]
		
	if GameData.SETTING_SKINS.has(GameData.equipped_setting_skin):
		var new_bg: Texture2D = GameData.SETTING_SKINS[GameData.equipped_setting_skin]["texture"]
		for child in get_children():
			if (child is Sprite2D or child is TextureRect) and child.name != "stall":
				if child.texture and child.texture.resource_path.to_lower().contains("background"):
					var old_size: Vector2 = child.texture.get_size()
					child.texture = new_bg
					if child is Sprite2D and new_bg.get_size() != Vector2.ZERO:
						child.scale *= old_size / new_bg.get_size()
					break
	
	$FoodSelection.item_selected.connect(_on_item_selected)
	$FoodSelection.hidden.connect($CustomerManager.start_spawning)
	$GameSetting.pressed.connect(_on_game_setting_pressed)
	$CashierUI.order_completed.connect(_on_order_completed)
	
	$RoundResult.next_round_pressed.connect(_on_next_round)
	$RoundResult.replay_pressed.connect(_on_replay_round)
	$RoundResult.menu_pressed.connect(_on_back_to_menu)
	
	$GameSettings.hide()
	update_hud()

func apply_difficulty_settings() -> void:
	match GameData.selected_difficulty:
		"easy":
			customers_total = mini(10, 5 + ((current_round - 1) / 10))
			$CustomerManager.spawn_interval = 4.5
		"medium":
			customers_total = mini(15, 6 + ((current_round - 1) / 10))
			$CustomerManager.spawn_interval = 3.5
		"hard":
			customers_total = mini(20, 7 + ((current_round - 1) / 8))
			$CustomerManager.spawn_interval = 2.5
			
	if $CustomerManager.spawn_timer:
		$CustomerManager.spawn_timer.wait_time = $CustomerManager.spawn_interval

func _on_game_setting_pressed() -> void:
	SoundManager.play_sfx("btn")
	get_tree().paused = true
	$GameSettings.load_settings()
	$GameSettings.show()

func _get_item_price(item_name: String, item_texture: Texture2D) -> int:
	var key = item_name.to_lower().replace(" ", "").replace("-", "").replace("_", "")
	if item_prices.has(key):
		return item_prices[key]
	for k in item_prices.keys():
		if key.contains(k):
			return item_prices[k]
	if item_texture and item_texture.resource_path != "":
		var file_key = item_texture.resource_path.get_file().get_basename().to_lower().replace("_", "").replace("-", "")
		for k in item_prices.keys():
			if file_key.contains(k):
				return item_prices[k]
	return 10

func _on_item_selected(category: String, item_name: String, item_texture: Texture2D) -> void:
	SoundManager.play_sfx("btn")
	var target_marker: Marker2D = null
	
	if category == "food" and food_index < food_slots.size():
		target_marker = food_slots[food_index]
		food_index += 1
	elif category == "drink" and drink_index < drink_slots.size():
		target_marker = drink_slots[drink_index]
		drink_index += 1
	elif category == "dessert" and dessert_index < dessert_slots.size():
		target_marker = dessert_slots[dessert_index]
		dessert_index += 1
		
	if target_marker != null:
		var item = FOOD_ITEM.instantiate()
		target_marker.add_child(item)
		var price = _get_item_price(item_name, item_texture)
		item.setup(item_name, item_texture, price)
		active_menu.append({"name": item_name, "price": price})

func select_customer(customer: Node2D) -> void:
	if not is_instance_valid(customer):
		return
	SoundManager.play_sfx("btn")
	active_customer = customer
	$CashierUI.start_order(customer.order_items, customer.payment_amount)

func clear_active_customer() -> void:
	active_customer = null
	$CashierUI.close_cashier()

func _on_order_completed(earned_amount: int, is_exact_change: bool = true) -> void:
	add_money(earned_amount)
	var xp_res: Dictionary = GameData.award_change_xp(is_exact_change)
	round_xp += xp_res.get("xp_gained", 0)
	
	var served_customer = active_customer
	active_customer = null
	if is_instance_valid(served_customer):
		if served_customer.has_method("set_mood"):
			served_customer.set_mood("happy" if is_exact_change else "angry")
		await get_tree().create_timer(0.65).timeout
		if is_instance_valid(served_customer):
			$CustomerManager.free_customer(served_customer, is_exact_change)

func update_hud() -> void:
	if not is_node_ready():
		return
	round_label.text = "Round " + str(current_round)
	customer_label.text = "Customers: " + str(customers_arrived) + "/" + str(customers_total)
	money_label.text = "₱" + str(total_money)

func add_money(amount: int) -> void:
	total_money += amount
	round_money += amount
	GameData.add_coins(amount)
	update_hud()

func on_customer_arrived() -> void:
	if customers_arrived < customers_total:
		customers_arrived += 1
		update_hud()

func on_customer_finished(was_served: bool = false) -> void:
	customers_finished += 1
	if was_served:
		customers_served += 1
		GameData.add_mission_progress("serve_customers", 1)
		
	if customers_finished >= customers_total:
		$CustomerManager.stop_spawning()
		clear_active_customer()
		
		var ratio = float(customers_served) / float(max(1, customers_total))
		var percent = int(round(ratio * 100.0))
		var stars := 0
		if ratio >= 1.0:
			stars = 3
		elif ratio >= 0.8:
			stars = 2
		elif ratio >= 0.5:
			stars = 1
			
		GameData.record_round_result(GameData.selected_difficulty, current_round, stars, percent)
		$RoundResult.show_result(customers_served, customers_total, round_money, round_xp)

func _on_next_round() -> void:
	SoundManager.play_sfx("btn")
	current_round += 1
	GameData.selected_round = current_round
	start_round()

func _on_replay_round() -> void:
	SoundManager.play_sfx("btn")
	total_money = max(0, total_money - round_money)
	start_round()

func _on_back_to_menu() -> void:
	SoundManager.play_sfx("btn")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func start_round() -> void:
	$CustomerManager.stop_spawning()
	clear_active_customer()
	active_menu.clear()
	round_money = 0
	round_xp = 0
	apply_difficulty_settings()
	customers_arrived = 0
	customers_finished = 0
	customers_served = 0
	update_hud()
	
	food_index = 0
	drink_index = 0
	dessert_index = 0
	for marker in food_slots + drink_slots + dessert_slots:
		for child in marker.get_children():
			child.queue_free()
			
	$FoodSelection.reset_selection()
