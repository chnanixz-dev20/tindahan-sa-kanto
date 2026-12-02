extends Node2D

signal patience_ran_out
signal customer_clicked(customer: Node2D)

const SKINS = [
	preload("res://assets/character1.png"),
	preload("res://assets/character2.png"),
	preload("res://assets/character3.png"),
	preload("res://assets/character4.png"),
	preload("res://assets/character5.png"),
]

# Update filenames here if yours use e.g. _lightangry.png
const HAPPY_SKINS = [
	preload("res://assets/character1_happy.png"),
	preload("res://assets/character2_happy.png"),
	preload("res://assets/character3_happy.png"),
	preload("res://assets/character4_happy.png"),
	preload("res://assets/character5_happy.png"),
]

const ANGRY_SKINS = [
	preload("res://assets/character1_angry.png"),
	preload("res://assets/character2_angry.png"),
	preload("res://assets/character3_angry.png"),
	preload("res://assets/character4_angry.png"),
	preload("res://assets/character5_angry.png"),
]

const HEIGHTS = [
	900.0,
	660.0,
	590.0,
	690.0,
	570.0,
]

const GREETINGS = [
	"Pabili po!",
	"Boss, pabili!",
	"Pabili po, gutom na!",
	"Mainit pa ba 'to?", 
	"Isa nga po nito!",
	"Pabili po, suki!",
	"Magkano po ito?",
	"jhonny ibog mayo-",
	"epoy gihigugmas mig",
	"Pa-order po!"
]

@onready var anim = $AnimationPlayer
@onready var timer = $PatienceTimer
@onready var bar = $VBoxContainer/ProgressBar
@onready var greet_label: Label = $VBoxContainer/GreetLabel
@onready var order_ui = $VBoxContainer

var order_items: Array = []
var payment_amount: int = 0
var is_ready_to_order := false
var current_skin_index: int = 0

func _ready():
	order_ui.hide()
	timer.timeout.connect(_on_timeout)
	if has_node("ClickArea"):
		$ClickArea.pressed.connect(_on_clicked)
		
	match GameData.selected_difficulty:
		"easy": timer.wait_time = 20.0
		"medium": timer.wait_time = 15.0
		"hard": timer.wait_time = 10.0

func set_character(index: int):
	current_skin_index = index
	var tex = SKINS[index]
	$Sprite2D.texture = tex
	var s = HEIGHTS[index] / tex.get_height()
	$Sprite2D.scale = Vector2(s, s)
	
	var rendered_height = HEIGHTS[index]
	var rendered_width = tex.get_width() * s
	var head_top_y: float
	var center_x: float
	
	if $Sprite2D.centered:
		head_top_y = $Sprite2D.position.y - (rendered_height * 0.5)
		center_x = $Sprite2D.position.x
	else:
		head_top_y = $Sprite2D.position.y
		center_x = $Sprite2D.position.x + (rendered_width * 0.5)
		
	if has_node("ClickArea"):
		var box_width = 130.0
		var box_height = 130.0
		$ClickArea.size = Vector2(box_width, box_height)
		$ClickArea.position = Vector2(center_x - (box_width * 0.5), head_top_y + 15.0)
		
	if has_node("VBoxContainer"):
		$VBoxContainer.position.y = head_top_y - $VBoxContainer.size.y - 12.0

func set_random_character():
	set_character(randi() % SKINS.size())

func set_mood(mood: String) -> void:
	timer.stop()
	is_ready_to_order = false
	var target_tex: Texture2D = null
	if mood == "happy" and current_skin_index < HAPPY_SKINS.size():
		target_tex = HAPPY_SKINS[current_skin_index]
		if greet_label:
			greet_label.text = "Salamat po!"
	elif mood == "angry" and current_skin_index < ANGRY_SKINS.size():
		target_tex = ANGRY_SKINS[current_skin_index]
		if greet_label:
			greet_label.text = "Mali ang sukli..."
			
	if target_tex:
		$Sprite2D.texture = target_tex
		var s = HEIGHTS[current_skin_index] / target_tex.get_height()
		$Sprite2D.scale = Vector2(s, s)
	order_ui.show()

func setup_order(available_menu: Array) -> void:
	order_items.clear()
	var menu_to_use = available_menu
	if menu_to_use.is_empty():
		return
		
	var max_dishes := 2
	var max_qty := 2
	var bills = [10, 20, 50]
	
	match GameData.selected_difficulty:
		"easy":
			max_dishes = 2
			max_qty = 2
			bills = [10, 20, 50]
		"medium":
			max_dishes = 3
			max_qty = 3
			bills = [20, 50, 100]
		"hard":
			max_dishes = 4
			max_qty = 4
			bills = [50, 100, 200, 500]
			
	var num_dishes = randi_range(1, min(max_dishes, menu_to_use.size()))
	var shuffled = menu_to_use.duplicate()
	shuffled.shuffle()
	
	var total := 0
	for i in num_dishes:
		var dish = shuffled[i]
		var qty = randi_range(1, max_qty)
		order_items.append({
			"name": dish["name"],
			"qty": qty,
			"price": dish["price"]
		})
		total += qty * dish["price"]
		
	payment_amount = total
	for b in bills:
		if b >= total:
			if b == total and randf() < 0.35:
				payment_amount = b
				break
			elif b > total:
				payment_amount = b
				break

func walk_to(target: Vector2):
	anim.play("walk")
	var tween = create_tween()
	tween.tween_property(self, "global_position", target, 2.5)
	tween.finished.connect(_on_arrived)

func _on_arrived():
	anim.play("idle")
	is_ready_to_order = true
	if greet_label:
		greet_label.text = GREETINGS.pick_random()
	order_ui.show()
	bar.max_value = timer.wait_time
	bar.value = timer.wait_time
	timer.start()

func _on_clicked():
	if is_ready_to_order:
		customer_clicked.emit(self)

func _process(_delta):
	if not timer.is_stopped():
		bar.value = timer.time_left
		if greet_label and timer.time_left <= timer.wait_time * 0.3:
			greet_label.text = "Ang tagal naman..."

func _on_timeout():
	is_ready_to_order = false
	set_mood("angry")
	patience_ran_out.emit()
