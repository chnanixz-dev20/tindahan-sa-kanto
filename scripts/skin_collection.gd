extends Control

const CARD_UNLOCKED = preload("res://assets/skin_card_unlocked.png")
const CARD_EQUIPPED = preload("res://assets/skin_card_equipped.png")
const CARD_LOCKED   = preload("res://assets/skin_card_locked.png")

@onready var round_label: Label = find_child("RoundBadge").get_child(0)
@onready var close_btn: BaseButton = find_child("Close_btn")
@onready var stall_tab: BaseButton = find_child("StallTab_btn")
@onready var calc_tab: BaseButton = find_child("CalcTab_btn")
@onready var setting_tab: BaseButton = find_child("SettingTab_btn")

@onready var cards = [
	find_child("Card1"),
	find_child("Card2"),
	find_child("Card3")
]

var current_category: String = "stall"
var green_btn_tex: Texture2D
var yellow_btn_tex: Texture2D

func _ready() -> void:
	close_btn.pressed.connect(hide)
	stall_tab.pressed.connect(_on_tab_selected.bind("stall"))
	calc_tab.pressed.connect(_on_tab_selected.bind("calc"))
	if setting_tab:
		setting_tab.pressed.connect(_on_tab_selected.bind("setting"))
	
	var sample_btn: TextureButton = cards[0].get_node("Action_btn")
	green_btn_tex = sample_btn.texture_normal
	yellow_btn_tex = sample_btn.texture_pressed
	
	for i in cards.size():
		var action_btn: TextureButton = cards[i].get_node("Action_btn")
		action_btn.toggle_mode = false
		action_btn.pressed.connect(_on_card_action_pressed.bind(i))
		
	visibility_changed.connect(func():
		if visible:
			refresh_ui()
	)
	hide()

func _on_tab_selected(category: String) -> void:
	SoundManager.play_sfx("btn")
	current_category = category
	refresh_ui()

func refresh_ui() -> void:
	round_label.text = "Round: " + str(GameData.total_rounds_completed)
	
	stall_tab.set_pressed_no_signal(current_category == "stall")
	calc_tab.set_pressed_no_signal(current_category == "calc")
	if setting_tab:
		setting_tab.set_pressed_no_signal(current_category == "setting")
	
	var order = GameData.STALL_SKIN_ORDER if current_category == "stall" else (GameData.CALC_SKIN_ORDER if current_category == "calc" else GameData.SETTING_SKIN_ORDER)
	var catalog = GameData.STALL_SKINS if current_category == "stall" else (GameData.CALCULATOR_SKINS if current_category == "calc" else GameData.SETTING_SKINS)
	var equipped_id = GameData.equipped_stall_skin if current_category == "stall" else (GameData.equipped_calc_skin if current_category == "calc" else GameData.equipped_setting_skin)
	
	for i in cards.size():
		var card: TextureRect = cards[i]
		if i >= order.size():
			card.hide()
			continue
		card.show()
		
		var skin_id: String = order[i]
		var info: Dictionary = catalog[skin_id]
		var unlocked: bool = GameData.is_skin_unlocked(current_category, skin_id)
		var is_equipped: bool = (skin_id == equipped_id)
		
		var preview: TextureRect = card.get_node("SkinPreview")
		var lock_icon: TextureRect = card.get_node("LockIcon")
		var name_label: Label = card.get_node("SkinLabel")
		var action_btn: TextureButton = card.get_node("Action_btn")
		var action_label: Label = action_btn.get_node("Action_Label")
		
		preview.texture = info["texture"]
		name_label.text = info["name"]
		
		if is_equipped:
			card.texture = CARD_EQUIPPED
			lock_icon.hide()
			action_btn.disabled = true
			action_btn.texture_normal = green_btn_tex
			action_btn.texture_disabled = green_btn_tex
			action_btn.modulate = Color.WHITE
			action_label.text = "EQUIPPED"
		elif unlocked:
			card.texture = CARD_UNLOCKED
			lock_icon.hide()
			action_btn.disabled = false
			action_btn.texture_normal = yellow_btn_tex
			action_btn.modulate = Color.WHITE
			action_label.text = "EQUIP"
		else:
			card.texture = CARD_LOCKED
			lock_icon.show()
			action_btn.disabled = true
			action_btn.texture_normal = yellow_btn_tex
			action_btn.texture_disabled = yellow_btn_tex
			action_btn.modulate = Color(0.75, 0.75, 0.75, 1.0)
			action_label.text = "ROUND " + str(info["unlock_round"])

func _on_card_action_pressed(slot_index: int) -> void:
	SoundManager.play_sfx("btn")
	var order = GameData.STALL_SKIN_ORDER if current_category == "stall" else (GameData.CALC_SKIN_ORDER if current_category == "calc" else GameData.SETTING_SKIN_ORDER)
	if slot_index >= order.size():
		return
	var skin_id: String = order[slot_index]
	GameData.equip_skin(current_category, skin_id)
	refresh_ui()
