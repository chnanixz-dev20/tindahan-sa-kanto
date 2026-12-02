extends Control

const SETTINGS_PATH = "user://settings.cfg"

@onready var music_slider: HSlider = $RowsContainer/MusicBar/MusicSlider
@onready var sfx_slider: HSlider = $RowsContainer/SFXBar/SFXSlider
@onready var fullscreen_toggle: BaseButton = $RowsContainer/FullscreenBar/FullscreenToggle

func _ready() -> void:
	if has_node("Back_btn"):
		$Back_btn.pressed.connect(_on_close_pressed)
	if has_node("HeaderBoard/ExitSettings_btn"):
		$HeaderBoard/ExitSettings_btn.pressed.connect(_on_close_pressed)
	
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	
	load_settings()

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
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	save_settings()

func _on_close_pressed() -> void:
	get_tree().paused = false
	hide()

func save_settings() -> void:
	var config = ConfigFile.new()
	config.set_value("audio", "music", music_slider.value)
	config.set_value("audio", "sfx", sfx_slider.value)
	config.set_value("display", "fullscreen", fullscreen_toggle.button_pressed)
	config.save(SETTINGS_PATH)

func load_settings() -> void:
	var config = ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		music_slider.value = config.get_value("audio", "music", 1.0)
		sfx_slider.value = config.get_value("audio", "sfx", 1.0)
		fullscreen_toggle.button_pressed = config.get_value("display", "fullscreen", false)
