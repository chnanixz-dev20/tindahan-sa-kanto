extends Control

signal popup_closed

const ITEM_ICONS = {
	"fishball":       preload("res://assets/fishball.png"),
	"tempura":        preload("res://assets/tempura.png"),
	"kwekkwek":       preload("res://assets/kwekkwek.png"),
	"kikiam":         preload("res://assets/kikiam.png"),
	"isaw":           preload("res://assets/isaw.png"),
	"chickenfeet":    preload("res://assets/chickenfeet.png"),
	"hotdogballs":    preload("res://assets/hotdogballs.png"),
	"bukojuice":      preload("res://assets/Buko Palamig.png"),
	"bluelemonade":   preload("res://assets/Blue Lemonade Palamig.png"),
	"gulamanpalamig": preload("res://assets/Gulaman Palamig.png"),
	"turon":          preload("res://assets/turon.png"),
	"bananacue":      preload("res://assets/bananacue.png"),
	"kamotecue":      preload("res://assets/kamotecue.png"),
	"kutsinta":       preload("res://assets/kutsinta.png"),
}

@onready var board: Control = find_child("Board")
@onready var title_label: Label = find_child("TitleLabel")
@onready var continue_btn: BaseButton = find_child("Continue_btn")
@onready var close_btn: BaseButton = find_child("Close_btn")
@onready var cards = [
	find_child("Card1"),
	find_child("Card2"),
	find_child("Card3")
]

func _ready() -> void:
	if continue_btn:
		continue_btn.pressed.connect(_on_continue_pressed)
	if close_btn:
		close_btn.pressed.connect(_on_continue_pressed)
	hide()

func show_unlocks(new_level: int, unlocks: Array) -> void:
	SoundManager.play_sfx("levelup")
	var header_lbl: Label = title_label
	if not header_lbl:
		for lbl in find_children("*", "Label", true, false):
			if lbl.text.to_upper().begins_with("LEVEL UP"):
				header_lbl = lbl
				break
	if header_lbl:
		header_lbl.text = "LEVEL UP! - LEVEL " + str(new_level)
		
	for i in cards.size():
		var card = cards[i]
		if not card:
			continue
		if i < unlocks.size():
			var item: Dictionary = unlocks[i]
			card.show()
			
			var badge_lbl: Label = card.find_child("Action_Label")
			if badge_lbl:
				badge_lbl.text = "NEW " + str(item.get("type", "ITEM")).to_upper()
				
			var name_lbl: Label = card.find_child("SkinLabel")
			if name_lbl:
				name_lbl.text = str(item.get("name", "")).to_upper()
				
			var icon_rect: TextureRect = card.find_child("ItemIcon")
			if icon_rect:
				if item.has("texture") and item["texture"] != null:
					icon_rect.texture = item["texture"]
				elif item.has("key") and ITEM_ICONS.has(item["key"]):
					icon_rect.texture = ITEM_ICONS[item["key"]]
		else:
			card.hide()
			
	show()
	if board:
		board.pivot_offset = board.size * 0.5
		board.scale = Vector2(0.8, 0.8)
		var tween = create_tween()
		tween.tween_property(board, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_continue_pressed() -> void:
	SoundManager.play_sfx("btn")
	hide()
	popup_closed.emit()
