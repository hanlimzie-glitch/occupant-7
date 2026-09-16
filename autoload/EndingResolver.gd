extends Node
## EndingResolver — decides which ending the run earns, per the logic table in
## docs/12_STORY_CONTENT_PLAN §4. Pure decision logic; the ending scene (N4)
## presents it. Evaluation order matters: THRESHOLD (strictest) → ASHES → SMOKE.

enum Ending { ASHES, SMOKE, THRESHOLD }

## All memory ids that count toward "all found" for the secret ending.
const ALL_MEMORIES: Array[String] = [
	# Act 1
	"photograph", "complaint", "envelope", "keyring", "rent_ledger", "childs_drawing",
	# Act 2
	"tape", "report", "panel", "clipping",
	# Act 3
	"the_door_unit7", "the_choice",
]


func resolve() -> Ending:
	var truth := TruthManager.get_truth()
	var opened := GameState.final_choice == "open"
	var all_found := _all_memories_found()
	var clean := GameState.cheat_count == 0

	if all_found and clean and opened:
		return Ending.THRESHOLD
	elif truth >= TruthManager.ACCEPT_MIN and opened:
		return Ending.ASHES
	return Ending.SMOKE


func ending_id(e: Ending) -> String:
	match e:
		Ending.ASHES: return "ashes"
		Ending.THRESHOLD: return "threshold"
		_: return "smoke"


func _all_memories_found() -> bool:
	for id in ALL_MEMORIES:
		if not TruthManager.is_resolved(id):
			return false
	return true
