extends Node
## Self-test for ShiftManager: deterministic state selection per Truth band.
## Run this scene to print PASS/FAIL. See docs/10_TECH_ARCHITECTURE.md §11.


func _ready() -> void:
	run_tests()


func run_tests() -> void:
	var failures := 0
	failures += _assert(_test_neutral_default(), "Neutral truth -> neutral state")
	failures += _assert(_test_denial(), "Low truth -> denial state")
	failures += _assert(_test_acceptance(), "High truth -> acceptance state")
	failures += _assert(_test_deterministic(), "Selection is deterministic")
	if failures == 0:
		print("[TESTS] Shift: ALL PASS")
	else:
		printerr("[TESTS] Shift: %d FAILURE(S)" % failures)


func _test_neutral_default() -> bool:
	GameState.reset()
	TruthManager._ready()
	var s := ShiftManager.select_state_for_current()
	return s != null and s.id == "neutral"


func _test_denial() -> bool:
	GameState.reset()
	TruthManager._ready()
	TruthManager.resolve_memory("s_dn", false, 40)  # -40 -> DENIAL
	var s := ShiftManager.select_state_for_current()
	return s != null and s.id == "denial"


func _test_acceptance() -> bool:
	GameState.reset()
	TruthManager._ready()
	TruthManager.resolve_memory("s_ac", true, 40)   # +40 -> ACCEPTANCE
	var s := ShiftManager.select_state_for_current()
	return s != null and s.id == "acceptance"


func _test_deterministic() -> bool:
	GameState.reset()
	TruthManager._ready()
	var a := ShiftManager.select_state_for_current()
	var b := ShiftManager.select_state_for_current()
	return a == b


func _assert(passed: bool, label: String) -> int:
	print(("  [PASS] " if passed else "  [FAIL] ") + label)
	return 0 if passed else 1
