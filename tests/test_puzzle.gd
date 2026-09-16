extends Node
## Self-test for the clue → CodeLock chain (PZ-01 feeds PZ-04). Pure logic on
## GameState + CodeLock. Run this scene to print PASS/FAIL.
## See docs/06_QUEST_PUZZLE_DESIGN.md and docs/15_ACT1_FULL_BLUEPRINT.md.


func _ready() -> void:
	run_tests()


func run_tests() -> void:
	var failures := 0
	failures += _assert(_test_clue_store(), "Clues store & retrieve")
	failures += _assert(_test_lock_needs_all_clues(), "Clue-lock fails until all fragments found")
	failures += _assert(_test_lock_assembles_code(), "Clue-lock assembles code from fragments")
	failures += _assert(_test_static_code(), "Static code lock still works")
	if failures == 0:
		print("[TESTS] Puzzle: ALL PASS")
	else:
		printerr("[TESTS] Puzzle: %d FAILURE(S)" % failures)


func _make_lock() -> CodeLock:
	var lock := CodeLock.new()
	add_child(lock)
	return lock


func _test_clue_store() -> bool:
	GameState.reset()
	GameState.set_clue("frag_a", "03")
	return GameState.has_clue("frag_a") and GameState.get_clue("frag_a") == "03"


func _test_lock_needs_all_clues() -> bool:
	GameState.reset()
	var lock := _make_lock()
	lock.code_from_clues = ["frag_a", "frag_b"]
	GameState.set_clue("frag_a", "03")  # only one of two
	var blocked := not lock.has_all_clues() and not lock.submit_code("03")
	lock.queue_free()
	return blocked


func _test_lock_assembles_code() -> bool:
	GameState.reset()
	var lock := _make_lock()
	lock.code_from_clues = ["frag_a", "frag_b"]
	GameState.set_clue("frag_a", "03")
	GameState.set_clue("frag_b", "47")
	var ok := lock.get_effective_code() == "0347" and lock.submit_code("0347")
	lock.queue_free()
	return ok


func _test_static_code() -> bool:
	GameState.reset()
	var lock := _make_lock()
	lock.code = "1234"
	var ok := lock.submit_code("1234") and not lock.submit_code("0000")
	lock.queue_free()
	return ok


func _assert(passed: bool, label: String) -> int:
	print(("  [PASS] " if passed else "  [FAIL] ") + label)
	return 0 if passed else 1
