extends Control

const STAR_GOLD = preload("res://assets/GoldStar.png")
const STAR_EMPTY = preload("res://assets/EmptyStar.png")

signal next_round_pressed
signal replay_pressed
signal menu_pressed

@onready var title_label: Label = find_child("BannerLabel")
@onready var stars = [
	find_child("Star1"),
	find_child("Star2"),
	find_child("Star3")
]
@onready var earnings_value: Label = find_child("TotalEarningsLabel")
@onready var served_value: Label = find_child("TotalServedLabel")
@onready var xp_value: Label = find_child("XPEarnedLabel")

@onready var next_btn: BaseButton = find_child("NextRound_btn")
@onready var replay_btn: BaseButton = find_child("Replay_btn")
@onready var menu_btn: BaseButton = find_child("Menu_btn")

func _ready() -> void:
	next_btn.pressed.connect(func():
		SoundManager.play_sfx("btn")
		hide()
		get_tree().paused = false
		next_round_pressed.emit()
	)
	replay_btn.pressed.connect(func():
		SoundManager.play_sfx("btn")
		hide()
		get_tree().paused = false
		replay_pressed.emit()
	)
	menu_btn.pressed.connect(func():
		SoundManager.play_sfx("btn")
		get_tree().paused = false
		menu_pressed.emit()
	)
	hide()

func show_result(served: int, total_cust: int, round_earnings: int, round_xp: int = 0) -> void:
	var ratio = float(served) / float(max(1, total_cust))
	var star_count := 0
	if ratio >= 1.0:
		star_count = 3
	elif ratio >= 0.8:
		star_count = 2
	elif ratio >= 0.5:
		star_count = 1
		
	var is_success = star_count >= 1
	
	for i in stars.size():
		if stars[i]:
			stars[i].texture = STAR_GOLD if i < star_count else STAR_EMPTY
		
	earnings_value.text = "₱" + str(round_earnings)
	served_value.text = str(served) + "/" + str(total_cust)
	xp_value.text = "+" + str(round_xp) + " XP"
	
	if is_success:
		title_label.text = "ROUND COMPLETE!"
		next_btn.show()
	else:
		title_label.text = "ROUND FAILED!"
		next_btn.hide()
		
	get_tree().paused = true
	show()
