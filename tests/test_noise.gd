extends Node
## Self-test for NoiseEmitter logic (pure, no scene tree needed).
## Run this scene to print PASS/FAIL. See docs/10_TECH_ARCHITECTURE.md §11.


func _ready() -> void:
	run_tests()


func run_tests() -> void:
	var failures := 0
	failures += _assert(_test_walk_louder_than_sneak(), "Walk is louder than Sneak")
	failures += _assert(_test_hidden_is_silent(), "Hide/HoldBreath is silent")
	failures += _assert(_test_light_signature(), "Flashlight sets light signature")
	failures += _assert(_test_detectability_weights(), "Detectability weights sound+light")
	if failures == 0:
		print("[TESTS] Noise: ALL PASS")
	else:
		printerr("[TESTS] Noise: %d FAILURE(S)" % failures)


func _test_walk_louder_than_sneak() -> bool:
	var n := NoiseEmitter.new()
	n.set_from_state("Walk", false)
	var walk := n.noise
	n.set_from_state("Sneak", false)
	return walk > n.noise


func _test_hidden_is_silent() -> bool:
	var n := NoiseEmitter.new()
	n.set_from_state("Hide", false)
	return is_equal_approx(n.noise, 0.0)


func _test_light_signature() -> bool:
	var n := NoiseEmitter.new()
	n.set_from_state("Idle", true)
	var lit := n.light_signature
	n.set_from_state("Idle", false)
	return lit > 0.5 and is_equal_approx(n.light_signature, 0.0)


func _test_detectability_weights() -> bool:
	var n := NoiseEmitter.new()
	n.set_from_state("Walk", true)  # noise 0.45, light 1.0
	var d := n.detectability(1.0, 1.2)  # 0.45*1 + 1.0*1.2 = 1.65
	return d > 1.6 and d < 1.7


func _assert(passed: bool, label: String) -> int:
	print(("  [PASS] " if passed else "  [FAIL] ") + label)
	return 0 if passed else 1
