extends Node
## Self-test for EndingResolver logic (the branching table). Run this scene to
## print PASS/FAIL. See docs/12_STORY_CONTENT_PLAN §4.


func _ready() -> void:
	run_tests()


func run_tests() -> void:
	var failures := 0
	failures += _assert(_test_smoke_on_turn_back(), "Turn back -> SMOKE")
	failures += _assert(_test_smoke_on_low_truth(), "Low truth + open -> SMOKE")
	failures += _assert(_test_ashes(), "High truth + open -> ASHES")
	failures += _assert(_test_threshold_needs_clean(), "All+clean+open -> THRESHOLD")
	failures += _assert(_test_threshold_broken_by_cheat(), "Cheat blocks THRESHOLD -> ASHES")
	if failures == 0:
		print("[TESTS] Ending: ALL PASS")
	else:
		printerr("[TESTS] Ending: %d FAILURE(S)" % failures)


func _reset() -> void:
	GameState.reset()
	TruthManager._ready()


func _resolve_all(accept: bool) -> void:
	for id in EndingResolver.ALL_MEMORIES:
		TruthManager.resolve_memory(id, accept, 10)


func _test_smoke_on_turn_back() -> bool:
	_reset()
	_resolve_all(true)
	GameState.final_choice = "turn_back"
	return EndingResolver.resolve() == EndingResolver.Ending.SMOKE


func _test_smoke_on_low_truth() -> bool:
	_reset()
	# Deny a couple core memories -> low truth, then open.
	TruthManager.resolve_memory("the_door_unit7", false, 30)
	TruthManager.resolve_memory("the_choice", false, 25)
	GameState.final_choice = "open"
	return EndingResolver.resolve() == EndingResolver.Ending.SMOKE


func _test_ashes() -> bool:
	_reset()
	# High truth via a few big accepts, open, but NOT all memories (so not threshold).
	TruthManager.resolve_memory("the_door_unit7", true, 30)
	TruthManager.resolve_memory("the_choice", true, 25)
	GameState.final_choice = "open"
	return EndingResolver.resolve() == EndingResolver.Ending.ASHES


func _test_threshold_needs_clean() -> bool:
	_reset()
	_resolve_all(true)          # all memories, all accepted (high truth)
	GameState.cheat_count = 0
	GameState.final_choice = "open"
	return EndingResolver.resolve() == EndingResolver.Ending.THRESHOLD


func _test_threshold_broken_by_cheat() -> bool:
	_reset()
	_resolve_all(true)
	GameState.cheat_count = 1    # cheated once -> no threshold
	GameState.final_choice = "open"
	return EndingResolver.resolve() == EndingResolver.Ending.ASHES


func _assert(passed: bool, label: String) -> int:
	print(("  [PASS] " if passed else "  [FAIL] ") + label)
	return 0 if passed else 1
