extends Control

const SETTINGS_PATH = "user://settings.cfg"

@onready var music_slider: HSlider = find_child("MusicSlider")
@onready var sfx_slider: HSlider = find_child("SFXSlider")
@onready var fullscreen_toggle: BaseButton = find_child("FullscreenToggle")

func _ready() -> void:
	var exit_btn = find_child("ExitPause_btn")
	if exit_btn:
		exit_btn.pressed.connect(_on_continue_pressed)
		
	$Continue_btn.pressed.connect(_on_continue_pressed)
	$ButtomButtons/Replay_btn.pressed.connect(_on_replay_pressed)
	$ButtomButtons/MainMenu_btn.pressed.connect(_on_main_menu_pressed)
	$ButtomButtons/Exit_btn.pressed.connect(_on_exit_pressed)
	
	if music_slider:
		music_slider.value_changed.connect(_on_music_changed)
	if sfx_slider:
		sfx_slider.value_changed.connect(_on_sfx_changed)
	if fullscreen_toggle:
		fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	else:
		print("WARNING: FullscreenToggle node not found in game_settings.tscn!")
	
	load_settings()

func _on_continue_pressed() -> void:
	if not get_parent().get_node("FoodSelection").visible:
		get_tree().paused = false
	hide()

func _on_replay_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_exit_pressed() -> void:
	get_tree().quit()

func _on_music_changed(value: float) -> void:
	var bus = AudioServer.get_bus_index("Music")
	if bus == -1:
		bus = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(value))
	AudioServer.set_bus_mute(bus, value <= 0.01)
	save_settings()

func _on_sfx_changed(value: float) -> void:
	var bus = AudioServer.get_bus_index("SFX")
	if bus != -1:
		AudioServer.set_bus_volume_db(bus, linear_to_db(value))
		AudioServer.set_bus_mute(bus, value <= 0.01)
	save_settings()

func _on_fullscreen_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	save_settings()

func save_settings() -> void:
	var config = ConfigFile.new()
	if music_slider:
		config.set_value("audio", "music", music_slider.value)
	if sfx_slider:
		config.set_value("audio", "sfx", sfx_slider.value)
	if fullscreen_toggle:
		config.set_value("display", "fullscreen", fullscreen_toggle.button_pressed)
	config.save(SETTINGS_PATH)

func load_settings() -> void:
	var config = ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		if music_slider:
			music_slider.value = config.get_value("audio", "music", 1.0)
		if sfx_slider:
			sfx_slider.value = config.get_value("audio", "sfx", 1.0)
		if fullscreen_toggle:
			var is_fs = config.get_value("display", "fullscreen", false)
			fullscreen_toggle.set_pressed_no_signal(is_fs)
			# Also sync toggle with the actual current window state
			var currently_fs = DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED
			fullscreen_toggle.set_pressed_no_signal(currently_fs)
