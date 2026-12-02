extends Control

const BADGE_GREY = preload("res://assets/claim_focus_btn.png")
const BADGE_GOLD = preload("res://assets/off_equip.png")

@onready var close_btn: BaseButton = find_child("Close_btn")
@onready var current_medal: TextureRect = find_child("CurrentMedal")
@onready var current_title: Label = find_child("CurrentRankTitle")
@onready var total_earned_label: Label = find_child("TotalEarnedLabel")
@onready var progress_bar: Range = find_child("RankProgressBar")
@onready var next_rank_label: Label = find_child("NextRankLabel")

@onready var tiers = [
	find_child("Tier1"),
	find_child("Tier2"),
	find_child("Tier3"),
	find_child("Tier4"),
	find_child("Tier5")
]

func _ready() -> void:
	if close_btn:
		close_btn.pressed.connect(hide)
	visibility_changed.connect(func():
		if visible:
			refresh_ui()
	)
	hide()

func refresh_ui() -> void:
	var info: Dictionary = GameData.get_current_rank()
	var current_idx: int = info["index"]
	
	# Update top CurrentRankCard
	current_title.text = info["title"].to_upper()
	total_earned_label.text = "Total Earned: ₱" + str(GameData.total_coins)
	
	if info["is_max"]:
		progress_bar.min_value = 0
		progress_bar.max_value = 100
		progress_bar.value = 100
		next_rank_label.text = "MAX RANK REACHED!"
	else:
		progress_bar.min_value = info["min_coins"]
		progress_bar.max_value = info["next_coins"]
		progress_bar.value = GameData.total_coins
		next_rank_label.text = "₱%d / ₱%d to %s" % [GameData.total_coins, info["next_coins"], info["next_title"]]
		
	# Sync top showcase medal with the active tier's medal texture
	if current_idx < tiers.size() and tiers[current_idx]:
		var active_medal = tiers[current_idx].find_child("MedalIcon")
		if active_medal and active_medal is TextureRect:
			current_medal.texture = active_medal.texture
			
	# Update all 5 tier rows
	for i in tiers.size():
		var row = tiers[i]
		if not row:
			continue
			
		var req_label: Label = row.find_child("ReqLabel")
		var badge: TextureRect = row.find_child("StatusIcon")
		var status_label: Label = row.find_child("StatusLabel")
		
		if req_label:
			req_label.text = "₱" + str(GameData.RANKS[i]["min_coins"])
			
		if i < current_idx:
			# Completed tier
			row.modulate = Color.WHITE
			if badge:
				badge.show()
				badge.texture = BADGE_GREY
			if status_label:
				status_label.text = "DONE"
		elif i == current_idx:
			# Active current tier
			row.modulate = Color.WHITE
			if badge:
				badge.show()
				badge.texture = BADGE_GOLD
			if status_label:
				status_label.text = "CURRENT"
		else:
			# Locked future tier
			row.modulate = Color(0.7, 0.7, 0.7, 1.0)
			if badge:
				badge.show()
				badge.texture = BADGE_GREY
			if status_label:
				status_label.text = "LOCKED"
