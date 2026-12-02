extends Node2D

@export var customer_scene: PackedScene
@export var spawn_interval = 3.0

const FOOT_OFFSET = Vector2(757, 490)
const SKIN_COUNT = 5

var spots: Array = []
var taken: Dictionary = {}
var deck: Array = []
var spawn_timer: Timer

func _ready():
	for child in get_children():
		if child is Node2D:
			spots.append(child)

	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.timeout.connect(spawn_customer)
	add_child(spawn_timer)

func start_spawning():
	spawn_customer()
	spawn_timer.start()

func stop_spawning():
	spawn_timer.stop()

func draw_skin() -> int:
	if deck.is_empty():
		for i in SKIN_COUNT:
			deck.append(i)
		deck.shuffle()
	return deck.pop_back()

func spawn_customer():
	var game = get_parent()
	
	if game.customers_arrived >= game.customers_total:
		return

	var free = spots.filter(func(s): return not taken.has(s))
	if free.is_empty():
		return
		
	var spot = free.pick_random()
	taken[spot] = true

	var customer = customer_scene.instantiate()
	add_child(customer)

	game.on_customer_arrived()

	var skin = draw_skin()
	customer.set_character(skin)
	customer.setup_order(game.active_menu)
	customer.set_meta("spot", spot)
	
	customer.customer_clicked.connect(game.select_customer)

	customer.patience_ran_out.connect(func():
		free_customer(customer, false)
	)

	customer.global_position = Vector2(-300, spot.global_position.y) - FOOT_OFFSET
	customer.walk_to(spot.global_position - FOOT_OFFSET)

func free_customer(customer: Node2D, was_served: bool) -> void:
	if not is_instance_valid(customer):
		return
	var game = get_parent()
	if game.active_customer == customer:
		game.clear_active_customer()
	if customer.has_meta("spot"):
		taken.erase(customer.get_meta("spot"))
	customer.queue_free()
	game.on_customer_finished(was_served)
