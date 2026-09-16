extends Node
## Lightweight self-test for GameState serialization (round-trip).
##
## Not tied to a test framework yet. Run this scene directly, or call run_tests()
## from a test runner. GUT integration comes with the M-series testing pass
## (docs/10_TECH_ARCHITECTURE.md §11). Prints PASS/FAIL to the output console.

func _ready() -> void:
	run_tests()


func run_tests() -> void:
	var failures := 0
	failures += _assert(_test_round_trip(), "GameState round-trip preserves data")
	failures += _assert(_test_defaults_on_partial(), "GameState tolerates partial dict")
	failures += _assert(_test_memory_choices(), "memory_choices survive round-trip")
	failures += _assert(_test_slot_io(), "save/peek/delete slot works")
	if failures == 0:
		print("[TESTS] GameState: ALL PASS")
	else:
		printerr("[TESTS] GameState: %d FAILURE(S)" % failures)


func _test_round_trip() -> bool:
	GameState.reset()
	GameState.truth_level = 42
	GameState.current_act = 2
	GameState.set_flag("met_the_tenant")
	GameState.collected_memories = ["photo_nunez", "cassette_devon"]

	var dict := GameState.to_dict()
	GameState.reset()
	GameState.from_dict(dict)

	return (
		GameState.truth_level == 42
		and GameState.current_act == 2
		and GameState.has_flag("met_the_tenant")
		and GameState.collected_memories.size() == 2
	)


func _test_defaults_on_partial() -> bool:
	GameState.reset()
	GameState.from_dict({"truth_level": 5})  # missing everything else
	return GameState.truth_level == 5 and GameState.current_act == 1


func _test_memory_choices() -> bool:
	GameState.reset()
	GameState.collected_memories = ["a", "b"]
	GameState.memory_choices = {"a": true, "b": false}
	var dict := GameState.to_dict()
	GameState.reset()
	GameState.from_dict(dict)
	return GameState.memory_choices.get("a", null) == true \
		and GameState.memory_choices.get("b", null) == false


func _test_slot_io() -> bool:
	GameState.reset()
	GameState.truth_level = 33
	var saved := GameState.save_to_slot(99) == OK
	var exists := GameState.slot_exists(99)
	var peeked := GameState.peek_slot(99)
	var ok := saved and exists and int(peeked.get("truth_level", 0)) == 33
	GameState.delete_slot(99)
	var gone := not GameState.slot_exists(99)
	return ok and gone


func _assert(passed: bool, label: String) -> int:
	print(("  [PASS] " if passed else "  [FAIL] ") + label)
	return 0 if passed else 1
