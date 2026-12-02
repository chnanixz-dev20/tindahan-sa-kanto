extends Control

@onready var close_btn: BaseButton = find_child("Close_btn")
@onready var got_it_btn: BaseButton = find_child("GotIt_btn")

func _ready() -> void:
	if close_btn:
		close_btn.pressed.connect(hide)
	if got_it_btn:
		got_it_btn.pressed.connect(hide)
	hide()
