extends Node
## Self-test for Flashlight battery logic. Run this scene to print PASS/FAIL.
## Instantiates a bare Flashlight (no scene tree lighting needed for logic).
## See docs/10_TECH_ARCHITECTURE.md §11.


func _ready() -> void:
	run_tests()


func run_tests() -> void:
	var failures := 0
	failures += _assert(_test_toggle_drains(), "Toggle on then drain reduces battery")
	failures += _assert(_test_no_on_when_empty(), "Cannot turn on with empty battery")
	failures += _assert(_test_pickup_clamps(), "Pickup adds battery and clamps to max")
	if failures == 0:
		print("[TESTS] Flashlight: ALL PASS")
	else:
		printerr("[TESTS] Flashlight: %d FAILURE(S)" % failures)


func _make() -> Flashlight:
	var fl := Flashlight.new()
	add_child(fl)   # triggers _ready() -> loads config
	return fl


func _test_toggle_drains() -> bool:
	var fl := _make()
	fl.turn_on()
	var before := fl.battery
	fl._drain(1.0)  # simulate 1 second
	var drained := fl.battery < before
	fl.queue_free()
	return fl.is_on and drained


func _test_no_on_when_empty() -> bool:
	var fl := _make()
	fl.battery = 0.0
	fl.turn_on()
	var stayed_off := not fl.is_on
	fl.queue_free()
	return stayed_off


func _test_pickup_clamps() -> bool:
	var fl := _make()
	fl.battery = 10.0
	fl.add_battery(1000.0)  # way over max
	var clamped := is_equal_approx(fl.battery, fl.config.max_battery)
	fl.queue_free()
	return clamped


func _assert(passed: bool, label: String) -> int:
	print(("  [PASS] " if passed else "  [FAIL] ") + label)
	return 0 if passed else 1
