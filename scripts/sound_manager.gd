extends Node

const SOUNDS = {
	"btn":      preload("res://audio/btn_press.mp3"),
	"correct":  preload("res://audio/correct.mp3"),
	"wrong":    preload("res://audio/wrong.mp3"),
	"levelup":  preload("res://audio/level_up.mp3"),
}

func play_sfx(sound_key: String) -> void:
	if not SOUNDS.has(sound_key):
		return
	var player := AudioStreamPlayer.new()
	player.stream = SOUNDS[sound_key]
	player.bus = "SFX"
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
