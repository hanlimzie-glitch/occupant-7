extends Node
## Self-test for LucidityManager logic: state bands, clamping, source rates.
## Run this scene directly to print PASS/FAIL. See docs/10_TECH_ARCHITECTURE.md §11.


func _ready() -> void:
	run_tests()


func run_tests() -> void:
	var failures := 0
	failures += _assert(_test_starts_clear(), "Starts at CLEAR with start_value")
	failures += _assert(_test_trauma_lowers(), "Trauma lowers value & clamps >= 0")
	failures += _assert(_test_accept_raises(), "Accept raises value & clamps <= max")
	failures += _assert(_test_state_bands(), "State bands map correctly")
	failures += _assert(_test_distortion(), "Distortion is inverse-normalized")
	if failures == 0:
		print("[TESTS] Lucidity: ALL PASS")
	else:
		printerr("[TESTS] Lucidity: %d FAILURE(S)" % failures)


func _test_starts_clear() -> bool:
	LucidityManager.reset()
	return (
		is_equal_approx(LucidityManager.get_value(), LucidityManager.config.start_value)
		and LucidityManager.current_state == LucidityManager.LucidityState.CLEAR
	)


func _test_trauma_lowers() -> bool:
	LucidityManager.reset()
	var before := LucidityManager.get_value()
	LucidityManager.apply_trauma()
	var lowered := LucidityManager.get_value() < before
	# Hammer it below zero; must clamp.
	for i in range(20):
		LucidityManager.apply_trauma()
	return lowered and LucidityManager.get_value() >= 0.0


func _test_accept_raises() -> bool:
	LucidityManager.reset()
	LucidityManager.apply_trauma()
	var before := LucidityManager.get_value()
	LucidityManager.apply_accept_memory()
	var raised := LucidityManager.get_value() > before
	# Hammer above max; must clamp.
	for i in range(20):
		LucidityManager.apply_accept_memory()
	return raised and LucidityManager.get_value() <= LucidityManager.config.max_value


func _test_state_bands() -> bool:
	var cfg := LucidityManager.config
	return (
		LucidityManager._compute_state(cfg.max_value) == LucidityManager.LucidityState.CLEAR
		and LucidityManager._compute_state(cfg.threshold_unease) == LucidityManager.LucidityState.UNEASE
		and LucidityManager._compute_state(cfg.threshold_distorted) == LucidityManager.LucidityState.DISTORTED
		and LucidityManager._compute_state(0.0) == LucidityManager.LucidityState.FALSE_REALITY
	)


func _test_distortion() -> bool:
	LucidityManager.reset()
	# At max lucidity distortion ~0; at 0 lucidity distortion ~1.
	var d_full := LucidityManager.get_distortion()
	for i in range(20):
		LucidityManager.apply_trauma()
	var d_empty := LucidityManager.get_distortion()
	return d_full < 0.5 and d_empty > 0.9


func _assert(passed: bool, label: String) -> int:
	print(("  [PASS] " if passed else "  [FAIL] ") + label)
	return 0 if passed else 1
