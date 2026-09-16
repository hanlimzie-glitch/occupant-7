extends Node
## AmbientNarrator — the "voice of the house" (script §7).
##
## Two jobs, both low-frequency and non-intrusive:
##   1. BARKS — occasional exploration lines (Adam's fraying internal monologue).
##      Pulled from a pool that shifts with the Truth band (denial = defensive,
##      acceptance = grief). Never repeats the same line twice in a row.
##   2. LOW-LUCIDITY WHISPERS — when Lucidity is low, false accusatory audio
##      "from the wrong direction". Higher chance the lower the lucidity.
##
## It only speaks through the HUD whisper (diegetic). Paused with the tree. A
## level turns it on via `begin(act)` and off via `stop()` (Level handles this).
## See docs/13_SCRIPT_ACT1.md §7 and docs/09_AUDIO_BIBLE.md.

# Seconds between bark *checks* (a check may or may not fire, see chances).
const CHECK_INTERVAL := 22.0
const BARK_CHANCE := 0.55
# Below this Lucidity, low-lucidity whispers can replace a bark.
const LOW_LUCIDITY := 40.0

# Bark pools by Truth band. Kept short & sparse (silence > exposition).
const BARKS := {
	"denial": [
		"It smells like smoke in here. It always smells like smoke.",
		"The clock says 3:47. Every clock says 3:47.",
		"I did my job. Buildings are old. Things fail.",
		"I keep hearing a child humming. There are no children here.",
	],
	"neutral": [
		"My hands smell like ash. I've washed them. I keep washing them.",
		"I know this hallway. I've walked it a thousand times with a clipboard.",
		"Someone was knocking. Somewhere. A while ago. Wasn't there?",
		"The building feels like it's holding its breath.",
	],
	"acceptance": [
		"Unit seven. Her door was the one I never had to force.",
		"I had the keys. I always had the keys.",
		"She was six. Her name was Mia. I can say it now.",
		"I could have gone back. I keep telling myself I couldn't.",
	],
}

# Low-lucidity false whispers (accusatory, from nowhere).
const LOW_WHISPERS := [
	"You left the door open.",
	"You could have gone back.",
	"It wasn't locked, Adam. It was never locked.",
	"Three forty-seven. You remember where you were.",
	"You heard her. Don't say you didn't hear her.",
]

var _active := false
var _timer := 0.0
var _last_line := ""


func begin() -> void:
	_active = true
	_timer = CHECK_INTERVAL * 0.6   # first line comes a little sooner


func stop() -> void:
	_active = false


func _process(delta: float) -> void:
	if not _active:
		return
	# Don't talk over UI (dialogue/memory/notes pause the tree; _process still
	# runs on ALWAYS nodes, but this autoload is PAUSABLE by default so it stops).
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = CHECK_INTERVAL
	var lucid := LucidityManager.get_value() if LucidityManager else 100.0
	# Low lucidity: chance of a false whisper instead of a bark.
	if lucid < LOW_LUCIDITY and randf() < _low_whisper_chance(lucid):
		_say(_pick(LOW_WHISPERS))
		return
	if randf() < BARK_CHANCE:
		_say(_pick(_bark_pool()))


func _bark_pool() -> Array:
	match TruthManager.get_band():
		TruthManager.Band.DENIAL:
			return BARKS["denial"]
		TruthManager.Band.ACCEPTANCE:
			return BARKS["acceptance"]
		_:
			return BARKS["neutral"]


func _low_whisper_chance(lucid: float) -> float:
	# 0% at LOW_LUCIDITY, rising toward ~80% as it approaches 0.
	var t: float = clampf((LOW_LUCIDITY - lucid) / LOW_LUCIDITY, 0.0, 1.0)
	return 0.8 * t


func _pick(pool: Array) -> String:
	if pool.is_empty():
		return ""
	var line: String = pool[randi() % pool.size()]
	# Avoid immediate repeats.
	var guard := 0
	while line == _last_line and pool.size() > 1 and guard < 6:
		line = pool[randi() % pool.size()]
		guard += 1
	_last_line = line
	return line


func _say(line: String) -> void:
	if line == "":
		return
	var hud := get_tree().get_first_node_in_group("hud_whisper")
	if hud and hud.has_method("show_whisper"):
		hud.show_whisper(line)
