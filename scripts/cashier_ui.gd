extends Control

signal order_completed(earned_amount: int, is_exact_change: bool)

@onready var order_desc_label: Label = $OrderCard/OrderDescriptionLabel
@onready var screen_label: Label = $CalculatorCard/ScreenLabel
@onready var payment_label: Label = $PaymentCard/PaymentLabel
@onready var sukli_input: LineEdit = $SukliCard/SukliInput
@onready var confirm_btn: BaseButton = $SukliCard/Confirmbtn

var expected_total := 0
var customer_payment := 0
var expected_sukli := 0
var has_active_order := false

var expression_text := ""
var last_result := 0
var just_evaluated := false

func _ready() -> void:
	confirm_btn.pressed.connect(_on_confirm_pressed)
	close_cashier()
	apply_calculator_skin(GameData.equipped_calc_skin)
	
	for btn in $CalculatorCard/Control.get_children():
		if btn is BaseButton:
			match btn.name:
				"btn0", "btn1", "btn2", "btn3", "btn4", "btn5", "btn6", "btn7", "btn8", "btn9":
					var digit = btn.name.replace("btn", "")
					btn.pressed.connect(_on_digit_pressed.bind(digit))
				"addition_btn":
					btn.pressed.connect(_on_operator_pressed.bind("+"))
				"subtraction_btn":
					btn.pressed.connect(_on_operator_pressed.bind("-"))
				"multiplication_btn":
					btn.pressed.connect(_on_operator_pressed.bind("*"))
				"division_btn":
					btn.pressed.connect(_on_operator_pressed.bind("/"))
				"delete_btn":
					btn.pressed.connect(_on_delete_pressed)
				"equal_btn":
					btn.pressed.connect(_on_equals_pressed)

func apply_calculator_skin(skin_prefix: String) -> void:
	var prefix := "default" if skin_prefix == "" else skin_prefix
	if prefix == "friday13":
		prefix = "friday13th"
	
	var board_targets = {
		$OrderCard: ["%s_order_board.png" % prefix, "order_board_%s.png" % prefix],
		$PaymentCard: ["%s_payment_board.png" % prefix, "payment_board_%s.png" % prefix],
		$SukliCard: ["%s_sukli_board.png" % prefix, "sukli_board_%s.png" % prefix],
	}
	for card in board_targets.keys():
		if not card:
			continue
		for fname in board_targets[card]:
			var path: String = "res://assets/" + str(fname)
			if ResourceLoader.exists(path):
				card.texture = load(path)
				break
				
	if $CalculatorCard:
		var dir := DirAccess.open("res://assets")
		if dir:
			dir.list_dir_begin()
			var file_name := dir.get_next()
			while file_name != "":
				if not dir.current_is_dir() and file_name.ends_with(".png") and file_name.begins_with(prefix + "_calc") and file_name.contains("bo"):
					$CalculatorCard.texture = load("res://assets/" + file_name)
					break
				file_name = dir.get_next()
			dir.list_dir_end()
			
	var key_suffixes = {
		"btn0": "key0", "btn1": "key1", "btn2": "key2", "btn3": "key3", "btn4": "key4",
		"btn5": "key5", "btn6": "key6", "btn7": "key7", "btn8": "key8", "btn9": "key9",
		"addition_btn": "addition",
		"subtraction_btn": "subtraction",
		"multiplication_btn": "multiplication",
		"division_btn": "division",
		"delete_btn": "delete",
		"equal_btn": "equal",
	}
	for btn in $CalculatorCard/Control.get_children():
		if btn is TextureButton and key_suffixes.has(btn.name):
			var path := "res://assets/%s_%s.png" % [prefix, key_suffixes[btn.name]]
			if ResourceLoader.exists(path):
				btn.texture_normal = load(path)
				
	_apply_skin_font_colors(prefix)

func _apply_skin_font_colors(prefix: String) -> void:
	match prefix:
		"friday13th":
			if order_desc_label:
				order_desc_label.add_theme_color_override("font_color", Color("#FFF3D6"))
				order_desc_label.add_theme_color_override("font_outline_color", Color("#1A0E1E"))
				order_desc_label.add_theme_constant_override("outline_size", 3)
			if payment_label:
				payment_label.add_theme_color_override("font_color", Color("#FFD54F"))
				payment_label.add_theme_color_override("font_outline_color", Color("#1A0E1E"))
				payment_label.add_theme_constant_override("outline_size", 3)
			if sukli_input:
				sukli_input.add_theme_color_override("font_color", Color("#FFD54F"))
				sukli_input.add_theme_color_override("font_placeholder_color", Color("#D1C4E9"))
				sukli_input.add_theme_color_override("font_outline_color", Color("#1A0E1E"))
				sukli_input.add_theme_constant_override("outline_size", 3)
		"christmas":
			if order_desc_label:
				order_desc_label.add_theme_color_override("font_color", Color("#7A1111"))
				order_desc_label.add_theme_constant_override("outline_size", 0)
			if payment_label:
				payment_label.add_theme_color_override("font_color", Color("#7A1111"))
				payment_label.add_theme_constant_override("outline_size", 0)
			if sukli_input:
				sukli_input.add_theme_color_override("font_color", Color("#FFF8E7"))
				sukli_input.add_theme_color_override("font_placeholder_color", Color("#FFCDD2"))
				sukli_input.add_theme_color_override("font_outline_color", Color("#2B0909"))
				sukli_input.add_theme_constant_override("outline_size", 3)
		_:
			if order_desc_label:
				order_desc_label.add_theme_color_override("font_color", Color("#2B1B12"))
				order_desc_label.add_theme_constant_override("outline_size", 0)
			if payment_label:
				payment_label.add_theme_color_override("font_color", Color("#1B4D20"))
				payment_label.add_theme_constant_override("outline_size", 0)
			if sukli_input:
				sukli_input.add_theme_color_override("font_color", Color("#ffffff"))
				sukli_input.add_theme_color_override("font_placeholder_color", Color("#8D6E63"))
				sukli_input.add_theme_constant_override("outline_size", 0)

func start_order(items: Array, payment_given: int) -> void:
	apply_calculator_skin(GameData.equipped_calc_skin)
	var lines: Array[String] = []
	var calculated_total := 0
	
	for item in items:
		lines.append(str(item["qty"]) + "x " + item["name"])
		calculated_total += item["qty"] * item["price"]
		
	order_desc_label.text = "\n".join(lines)
	
	expected_total = calculated_total
	customer_payment = payment_given
	expected_sukli = payment_given - expected_total
	has_active_order = true
	
	payment_label.text = "₱" + str(customer_payment)
	sukli_input.text = ""
	sukli_input.placeholder_text = "0"
	sukli_input.editable = true
	confirm_btn.disabled = false
	_clear_calculator()
	
	$OrderCard.show()
	show()

func close_cashier() -> void:
	has_active_order = false
	payment_label.text = "₱---"
	sukli_input.text = ""
	sukli_input.placeholder_text = "0"
	sukli_input.editable = false
	confirm_btn.disabled = true
	_clear_calculator()
	hide()

func _on_digit_pressed(digit: String) -> void:
	SoundManager.play_sfx("btn")
	if just_evaluated:
		expression_text = ""
		just_evaluated = false
	expression_text += digit
	screen_label.text = expression_text

func _on_operator_pressed(op: String) -> void:
	SoundManager.play_sfx("btn")
	if just_evaluated:
		expression_text = str(last_result)
		just_evaluated = false
	if expression_text == "":
		if op == "-":
			expression_text = "-"
			screen_label.text = expression_text
		return
	var last_char = expression_text.right(1)
	if last_char in ["+", "-", "*", "/"]:
		expression_text = expression_text.left(-1) + op
	else:
		expression_text += op
	screen_label.text = expression_text

func _on_delete_pressed() -> void:
	SoundManager.play_sfx("btn")
	_clear_calculator()

func _on_equals_pressed() -> void:
	SoundManager.play_sfx("btn")
	if expression_text == "":
		return
	if expression_text.right(1) in ["+", "-", "*", "/"]:
		expression_text = expression_text.left(-1)
	var expr = Expression.new()
	if expr.parse(expression_text) != OK:
		screen_label.text = "ERR"
		expression_text = ""
		return
	var result = expr.execute()
	if expr.has_execute_failed() or result == null:
		screen_label.text = "ERR"
		expression_text = ""
		return
	last_result = int(round(float(result)))
	screen_label.text = str(last_result)
	expression_text = str(last_result)
	just_evaluated = true

func _on_confirm_pressed() -> void:
	if not has_active_order:
		return
		
	var raw_text = sukli_input.text.strip_edges()
	if raw_text == "" or not raw_text.is_valid_int():
		SoundManager.play_sfx("btn")
		sukli_input.text = ""
		sukli_input.placeholder_text = "0"
		return
		
	var entered_sukli = int(raw_text)
	var is_exact: bool = (entered_sukli == expected_sukli)
	if is_exact:
		SoundManager.play_sfx("correct")
	else:
		SoundManager.play_sfx("wrong")
		
	var earned = expected_total
	close_cashier()
	order_completed.emit(earned, is_exact)

func _clear_calculator() -> void:
	expression_text = ""
	last_result = 0
	just_evaluated = false
	screen_label.text = "0"
