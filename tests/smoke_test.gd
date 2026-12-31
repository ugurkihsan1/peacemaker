extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var state = load("res://scripts/core/game_state.gd").new()
	var passed: bool = true
	passed = passed and state.get_resource("materials") == 10
	passed = passed and state.spend({"materials": 3})
	passed = passed and state.get_resource("materials") == 7
	passed = passed and not state.spend({"food": 2, "materials": 99})
	passed = passed and state.get_resource("food") == 12
	passed = passed and not state.add_resource("water", -100)
	passed = passed and state.add_resource("water", 2)
	passed = passed and state.get_resource("water") == 10
	state.set_speed(0.0)
	state._process(1.0)
	passed = passed and state.elapsed_seconds == 0.0
	state.set_speed(2.0)
	state._process(60.0)
	passed = passed and state.day == 2
	passed = passed and state.elapsed_seconds == 0.0
	state.free()
	if passed:
		print("PASS: resources, atomic spend, pause, speed and day rollover")
	else:
		push_error("GameState smoke test failed")
	quit(0 if passed else 1)
