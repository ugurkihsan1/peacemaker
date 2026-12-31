extends Node
## Shared simulation state. Views read values and call the public methods below.
signal resources_changed
signal clock_changed
signal speed_changed

const DAY_LENGTH_SECONDS: float = 120.0
const RESOURCE_KEYS: Array[String] = ["food", "water", "materials"]

var day: int = 1
var elapsed_seconds: float = 0.0
var speed: float = 1.0
var _resources: Dictionary = {"food": 12, "water": 8, "materials": 10}

func _process(delta: float) -> void:
	if speed == 0.0:
		return
	elapsed_seconds += delta * speed
	while elapsed_seconds >= DAY_LENGTH_SECONDS:
		elapsed_seconds -= DAY_LENGTH_SECONDS
		day += 1
	clock_changed.emit()

func get_resource(key: String) -> int:
	return int(_resources.get(key, 0))

func can_afford(cost: Dictionary) -> bool:
	for key in cost:
		if not RESOURCE_KEYS.has(key) or int(cost[key]) < 0:
			return false
		if get_resource(key) < int(cost[key]):
			return false
	return true

func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for key in cost:
		_resources[key] = get_resource(key) - int(cost[key])
	resources_changed.emit()
	return true

func add_resource(key: String, amount: int) -> bool:
	if not RESOURCE_KEYS.has(key) or get_resource(key) + amount < 0:
		return false
	_resources[key] = get_resource(key) + amount
	resources_changed.emit()
	return true

func set_speed(new_speed: float) -> void:
	if new_speed not in [0.0, 1.0, 2.0]:
		return
	speed = new_speed
	speed_changed.emit()

func clock_minutes() -> int:
	return int(elapsed_seconds / DAY_LENGTH_SECONDS * 1440.0)

func is_night() -> bool:
	var hour: int = clock_minutes() / 60
	return hour < 6 or hour >= 20
