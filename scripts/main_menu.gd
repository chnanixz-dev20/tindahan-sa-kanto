extends Control

@onready var easy_toggle: BaseButton = find_child("EasyToggle")
@onready var medium_toggle: BaseButton = find_child("MediumToggle")
@onready var hard_toggle: BaseButton = find_child("HardToggle")
@onready var round_list: VBoxContainer = find_child("RoundList")

var round_buttons: Array[Button] = []

func _ready() -> void:
	$DailyMission.hide()
	$Settings.hide()
	if has_node("SkinCollection"):
		$SkinCollection.hide()
	if has_node("RankingPopup"):
		$RankingPopup.hide()
	if has_node("HowToPlay"):
		$HowToPlay.hide()
		
	var collection_btn = find_child("CollectionSkins_btn")
	if collection_btn:
		collection_btn.pressed.connect(_on_collection_btn_pressed)
		
	var ranking_btn = find_child("Ranking_btn") if find_child("Ranking_btn") else find_child("RankingBtn")
	if ranking_btn:
		ranking_btn.pressed.connect(_on_ranking_btn_pressed)
		
	var how_to_play_btn = find_child("HowToPlay_btn") if find_child("HowToPlay_btn") else find_child("HowToPlayBtn")
	if how_to_play_btn:
		how_to_play_btn.pressed.connect(_on_how_to_play_btn_pressed)
	
	if easy_toggle:
		easy_toggle.pressed.connect(_on_difficulty_selected.bind("easy", true))
	if medium_toggle:
		medium_toggle.pressed.connect(_on_difficulty_selected.bind("medium", true))
	if hard_toggle:
		hard_toggle.pressed.connect(_on_difficulty_selected.bind("hard", true))
		
	refresh_top_hud()
	refresh_difficulty_ui()
	
	if has_node("LevelUpPopup"):
		if not GameData.pending_unlocks.is_empty():
			var unlocks_to_show = GameData.pending_unlocks.duplicate()
			GameData.pending_unlocks.clear()
			$LevelUpPopup.show_unlocks(GameData.player_level, unlocks_to_show)
		else:
			$LevelUpPopup.hide()

func refresh_top_hud() -> void:
	var money_node = find_child("Money_Amount")
	if money_node and money_node is Label:
		money_node.text = "₱ " + str(GameData.total_coins)
		
	GameData.recalculate_player_level()
	var lvl_label = find_child("LevelLabel")
	if lvl_label and lvl_label is Label:
		lvl_label.text = "LEVEL : " + str(GameData.player_level)
		
	var next_xp: int = GameData.get_xp_for_next_level()
	var exp_bar = find_child("EXP Bar")
	var amount_lbl = find_child("AmountExp")
	
	if exp_bar and exp_bar is Range:
		exp_bar.min_value = 0
		exp_bar.max_value = next_xp
		exp_bar.value = GameData.player_xp
			
	if amount_lbl and amount_lbl is Label:
		amount_lbl.text = "%d / %d" % [GameData.player_xp, next_xp]

func refresh_difficulty_ui() -> void:
	if medium_toggle:
		medium_toggle.disabled = not GameData.medium_unlocked
		$DifficultySelect/DifficultyBoard/ModeList/MediumCard.modulate = Color.WHITE if GameData.medium_unlocked else Color(0.65, 0.65, 0.65)
	if hard_toggle:
		hard_toggle.disabled = not GameData.hard_unlocked
		$DifficultySelect/DifficultyBoard/ModeList/HardCard.modulate = Color.WHITE if GameData.hard_unlocked else Color(0.65, 0.65, 0.65)
		
	var med_lock = find_child("MediumLockLabel")
	if med_lock:
		med_lock.visible = not GameData.medium_unlocked
		
	var hard_lock = find_child("HardLockLabel")
	if hard_lock:
		hard_lock.visible = not GameData.hard_unlocked
		
	if GameData.selected_difficulty == "medium" and not GameData.medium_unlocked:
		GameData.selected_difficulty = "easy"
	elif GameData.selected_difficulty == "hard" and not GameData.hard_unlocked:
		GameData.selected_difficulty = "easy"
		
	_on_difficulty_selected(GameData.selected_difficulty, false)

func _on_difficulty_selected(diff: String, play_sound: bool = true) -> void:
	if play_sound:
		SoundManager.play_sfx("btn")
	GameData.selected_difficulty = diff
	
	if easy_toggle:
		easy_toggle.set_pressed_no_signal(diff == "easy")
	if medium_toggle:
		medium_toggle.set_pressed_no_signal(diff == "medium")
	if hard_toggle:
		hard_toggle.set_pressed_no_signal(diff == "hard")
		
	populate_round_list(diff)

func populate_round_list(diff: String) -> void:
	if not round_list:
		return
		
	for child in round_list.get_children():
		child.queue_free()
	round_buttons.clear()
	
	var max_unlocked: int = GameData.highest_round.get(diff, 1)
	var records: Dictionary = GameData.round_records.get(diff, {})
	
	GameData.selected_round = max_unlocked
	
	for r in range(1, max_unlocked + 1):
		var btn = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 14)
		
		if records.has(r):
			var info = records[r]
			btn.text = "Round %d - %d%% %d★" % [r, info["percent"], info["stars"]]
		else:
			btn.text = "Round %d - PLAY" % r
			
		btn.pressed.connect(_on_round_btn_pressed.bind(r, btn))
		round_list.add_child(btn)
		round_buttons.append(btn)
		
	if not round_buttons.is_empty():
		_highlight_round_button(round_buttons[-1])

func _on_round_btn_pressed(round_num: int, clicked_btn: Button) -> void:
	SoundManager.play_sfx("btn")
	GameData.selected_round = round_num
	_highlight_round_button(clicked_btn)

func _highlight_round_button(active_btn: Button) -> void:
	for b in round_buttons:
		b.modulate = Color(0.5, 1.0, 0.5) if b == active_btn else Color.WHITE

func _on_starta_game_btn_pressed() -> void:
	SoundManager.play_sfx("btn")
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_how_to_play_btn_pressed() -> void:
	SoundManager.play_sfx("btn")
	if has_node("HowToPlay"):
		$HowToPlay.show()

func _on_exit_btn_pressed() -> void:
	SoundManager.play_sfx("btn")
	get_tree().quit()

func _on_daily_mission_btn_pressed() -> void:
	SoundManager.play_sfx("btn")
	$DailyMission.show()

func _on_settings_button_pressed() -> void:
	SoundManager.play_sfx("btn")
	$Settings.show()

func _on_collection_btn_pressed() -> void:
	SoundManager.play_sfx("btn")
	if has_node("SkinCollection"):
		$SkinCollection.show()

func _on_ranking_btn_pressed() -> void:
	SoundManager.play_sfx("btn")
	if has_node("RankingPopup"):
		$RankingPopup.show()
