extends Node
## Self-test for TruthManager logic: resolve, bands, clamping, no double-resolve.
## Run this scene to print PASS/FAIL. See docs/10_TECH_ARCHITECTURE.md §11.


func _ready() -> void:
	run_tests()


func run_tests() -> void:
	var failures := 0
	failures += _assert(_test_accept_raises_truth(), "ACCEPT raises Truth")
	failures += _assert(_test_deny_lowers_truth(), "DENY lowers Truth")
	failures += _assert(_test_no_double_resolve(), "Cannot resolve same memory twice")
	failures += _assert(_test_bands(), "Bands map correctly")
	failures += _assert(_test_clamp(), "Truth clamps to [-100, 100]")
	if failures == 0:
		print("[TESTS] Truth: ALL PASS")
	else:
		printerr("[TESTS] Truth: %d FAILURE(S)" % failures)


func _test_accept_raises_truth() -> bool:
	GameState.reset()
	var before := TruthManager.get_truth()
	TruthManager.resolve_memory("t_accept", true, 12)
	return TruthManager.get_truth() == before + 12


func _test_deny_lowers_truth() -> bool:
	GameState.reset()
	var before := TruthManager.get_truth()
	TruthManager.resolve_memory("t_deny", false, 12)
	return TruthManager.get_truth() == before - 12


func _test_no_double_resolve() -> bool:
	GameState.reset()
	var first := TruthManager.resolve_memory("t_dupe", true, 10)
	var second := TruthManager.resolve_memory("t_dupe", true, 10)
	return first and not second and TruthManager.get_truth() == 10


func _test_bands() -> bool:
	GameState.reset()
	TruthManager.resolve_memory("t_band_dn", false, 40)  # -40 -> DENIAL
	var denial := TruthManager.get_band() == TruthManager.Band.DENIAL
	GameState.reset()
	TruthManager._ready()  # recompute band from fresh state
	TruthManager.resolve_memory("t_band_ac", true, 40)   # +40 -> ACCEPTANCE
	var accept := TruthManager.get_band() == TruthManager.Band.ACCEPTANCE
	return denial and accept


func _test_clamp() -> bool:
	GameState.reset()
	for i in range(20):
		TruthManager.resolve_memory("t_clamp_%d" % i, true, 50)
	return TruthManager.get_truth() <= TruthManager.MAX_TRUTH


func _assert(passed: bool, label: String) -> int:
	print(("  [PASS] " if passed else "  [FAIL] ") + label)
	return 0 if passed else 1
