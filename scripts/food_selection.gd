extends Control

signal item_selected(category: String, item_name: String, item_texture: Texture2D)

const MAX_FOODS := 5
const MAX_DRINKS := 1
const MAX_DESSERTS := 2

@onready var level_label: Label = find_child("LevelLabel")
@onready var slot_count_label: Label = find_child("SlotCountLabel")
@onready var start_btn: BaseButton = find_child("Start_btn") if find_child("Start_btn") else find_child("StartButton")

@onready var food_container: Node = find_child("FoodContainer")
@onready var drink_container: Node = find_child("DrinkContainer")
@onready var dessert_container: Node = find_child("DessertContainer")

func _ready() -> void:
	if start_btn:
		start_btn.pressed.connect(_on_start_pressed)
		
	for btn in _get_all_slot_buttons():
		btn.toggle_mode = true
		btn.toggled.connect(_on_slot_toggled.bind(btn))
		
	refresh_slots()

func _get_all_slot_buttons() -> Array[TextureButton]:
	var list: Array[TextureButton] = []
	for container in [food_container, drink_container, dessert_container]:
		if container:
			for child in container.get_children():
				if child is TextureButton:
					list.append(child)
	return list

func _normalize_key(raw_name: String) -> String:
	return raw_name.to_lower().replace(" ", "").replace("-", "").replace("_", "")

func _get_item_info(btn: TextureButton) -> Dictionary:
	var key = _normalize_key(btn.name)
	if GameData.FOOD_CATALOG.has(key):
		return GameData.FOOD_CATALOG[key]
	for k in GameData.FOOD_CATALOG.keys():
		if key.contains(k):
			return GameData.FOOD_CATALOG[k]
			
	if btn.texture_normal and btn.texture_normal.resource_path != "":
		var file_key = _normalize_key(btn.texture_normal.resource_path.get_file().get_basename())
		if GameData.FOOD_CATALOG.has(file_key):
			return GameData.FOOD_CATALOG[file_key]
		for k in GameData.FOOD_CATALOG.keys():
			if file_key.contains(k):
				return GameData.FOOD_CATALOG[k]
				
	return {"name": btn.name, "category": "food", "price": 10, "unlock_level": 2}

func refresh_slots() -> void:
	GameData.recalculate_player_level()
	if level_label:
		level_label.text = "LVL " + str(GameData.player_level)
		
	for btn in _get_all_slot_buttons():
		var info = _get_item_info(btn)
		var req_lvl: int = info["unlock_level"]
		var is_locked: bool = GameData.player_level < req_lvl
		
		btn.disabled = is_locked
		if is_locked:
			btn.set_pressed_no_signal(false)
			btn.self_modulate = Color(0.45, 0.45, 0.45, 1.0)
		else:
			btn.self_modulate = Color.WHITE
			
		if btn.has_node("LockOverlay"):
			var overlay = btn.get_node("LockOverlay")
			overlay.visible = is_locked
			var lvl_lbl = overlay.find_child("ReqLevelLabel")
			if lvl_lbl:
				lvl_lbl.text = "LVL " + str(req_lvl)
				
		if btn.has_node("PriceBadge"):
			btn.get_node("PriceBadge").visible = not is_locked
			var price_lbl = btn.find_child("PriceLabel")
			if price_lbl:
				price_lbl.text = "₱" + str(info["price"])
				
		_update_selection_visuals(btn)
		
	_update_header_counters()

func _on_slot_toggled(pressed_state: bool, btn: TextureButton) -> void:
	if pressed_state:
		var parent = btn.get_parent()
		var max_allowed := MAX_FOODS
		if parent == drink_container:
			max_allowed = MAX_DRINKS
		elif parent == dessert_container:
			max_allowed = MAX_DESSERTS
			
		var count := 0
		for sibling in parent.get_children():
			if sibling is TextureButton and sibling.button_pressed:
				count += 1
		if count > max_allowed:
			btn.set_pressed_no_signal(false)
			
	_update_selection_visuals(btn)
	_update_header_counters()

func _update_selection_visuals(btn: TextureButton) -> void:
	var selected: bool = btn.button_pressed and not btn.disabled
	if btn.has_node("GlowBorder"):
		btn.get_node("GlowBorder").visible = selected
	if btn.has_node("CheckBadge"):
		btn.get_node("CheckBadge").visible = selected

func _update_header_counters() -> void:
	var total_selected := 0
	for btn in _get_all_slot_buttons():
		if btn.button_pressed and not btn.disabled:
			total_selected += 1
			
	if slot_count_label:
		slot_count_label.text = "SELECTED: %d" % total_selected
	if start_btn:
		start_btn.disabled = (total_selected == 0)

func _on_start_pressed() -> void:
	for container_pair in [
		[food_container, "food"],
		[drink_container, "drink"],
		[dessert_container, "dessert"]
	]:
		var container = container_pair[0]
		var cat: String = container_pair[1]

		if not container:
			continue
		for child in container.get_children():
			if child is TextureButton and child.button_pressed and not child.disabled:
				var info = _get_item_info(child)
				item_selected.emit(cat, info["name"], child.texture_normal)
	hide()

func reset_selection() -> void:
	for btn in _get_all_slot_buttons():
		btn.set_pressed_no_signal(false)
	refresh_slots()
	show()
