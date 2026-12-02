extends Control

const BOX_EMPTY = preload("res://assets/empty_checkbox.png")
const BOX_CHECKED = preload("res://assets/checkbox_checked.png")

@onready var reset_label: Label = $TimeBoard/TimeLabel

@onready var rows = [
	$MissionBoardContainer/boardset1,
	$MissionBoardContainer/boardset2,
	$MissionBoardContainer/boardset3
]

var next_reset_unix: int = 0

func _ready() -> void:
	$exitMission_btn.pressed.connect(_on_exit_pressed)
	for i in rows.size():
		rows[i].get_node("Claim_btn").pressed.connect(_on_claim_pressed.bind(i))
	
	visibility_changed.connect(func():
		if visible:
			check_daily_reset()
			refresh_ui()
			update_timer_display()
	)
	check_daily_reset()
	refresh_ui()
	update_timer_display()

func _process(_delta: float) -> void:
	if visible:
		check_daily_reset()
		update_timer_display()

func get_next_midnight_unix() -> int:
	var now_unix = int(Time.get_unix_time_from_system())
	var dt = Time.get_datetime_dict_from_system()
	var seconds_since_midnight = (dt["hour"] * 3600) + (dt["minute"] * 60) + dt["second"]
	var seconds_left_today = 86400 - seconds_since_midnight
	return now_unix + seconds_left_today

func check_daily_reset() -> void:
	var now_unix = int(Time.get_unix_time_from_system())
	if next_reset_unix == 0 or now_unix >= next_reset_unix:
		next_reset_unix = get_next_midnight_unix()
	GameData.check_daily_reset()

func update_timer_display() -> void:
	var now_unix = int(Time.get_unix_time_from_system())
	var remaining = max(0, next_reset_unix - now_unix)
	
	var hours = remaining / 3600
	var minutes = (remaining % 3600) / 60
	var seconds = remaining % 60
	
	reset_label.text = "RESETS IN %02d:%02d:%02d" % [hours, minutes, seconds]

func refresh_ui() -> void:
	for i in min(rows.size(), GameData.daily_missions.size()):
		var row = rows[i]
		var data = GameData.daily_missions[i]
		var prog: int = data["progress"]
		var target: int = data["target"]
		var claimed: bool = data["claimed"]
		var completed = prog >= target
		
		row.get_node("TaskLabel").text = data["title"]
		row.get_node("ProgressBar").max_value = target
		row.get_node("ProgressBar").value = min(prog, target)
		row.get_node("ProgressLabel").text = str(min(prog, target)) + "/" + str(target)
		row.get_node("ExpIcon2").text = "+" + str(data["reward"]) + " ₱"
		
		row.get_node("CheckBoxIcon").texture = BOX_CHECKED if claimed else BOX_EMPTY
		row.get_node("Claim_btn").disabled = not (completed and not claimed)

func _on_claim_pressed(index: int) -> void:
	var reward = GameData.claim_mission_reward(index)
	if reward > 0:
		refresh_ui()
		var menu = get_tree().current_scene
		if menu and menu.has_method("refresh_top_hud"):
			menu.refresh_top_hud()
		# If the claimed reward leveled the player up, trigger LevelUpPopup!
		if menu and menu.has_node("LevelUpPopup") and not GameData.pending_unlocks.is_empty():
			var unlocks_to_show = GameData.pending_unlocks.duplicate()
			GameData.pending_unlocks.clear()
			hide()
			menu.get_node("LevelUpPopup").show_unlocks(GameData.player_level, unlocks_to_show)

func _on_exit_pressed() -> void:
	get_tree().paused = false
	hide()
