class_name UnlockState
extends Resource
## The local player's unlocks (codex.md, Unlocks): what campaign progress has unlocked,
## what has been seen in play and which Codex entries were opened. Each
## player has their own; the host's never applies to clients. Saved to
## user://unlocks.tres.
##
## Keys are Codex keys, "<kind>/<id>" (for example "card/jab", "enemy/lamprey").

enum State { LOCKED, SEEN, KNOWN }

const DEFAULT_PATH: String = "user://unlocks.tres"
## Bump when the saved layout changes; older saves are converted on load.
const FORMAT_VERSION: int = 1

## Times an enemy or telegraph must be met before it is Known.
const KNOWN_AFTER_SIGHTINGS: int = 3

@export var format_version: int = FORMAT_VERSION
## Keys unlocked by campaign progress (classes, cards, Satchel dice, lore).
@export var campaign_unlocks: Array[String] = []
## Key -> times seen in play (enemies, intents).
@export var sightings: Dictionary = {}
## Keys whose Codex entry has been opened (clears the New badge).
@export var opened: Array[String] = []
## Key -> order it became Known or Seen, for "newest unlock" sorting.
@export var unlock_order: Dictionary = {}
## Best wave reached in the Long Night (endless).
@export var best_wave: int = 0
## Ideas this profile has shown it knows (onboarding.md, first-night.md 2):
## written by the Road at Dusk and by retired edge hints, read by HintDirector.
@export var lessons_done: Array[String] = []
## Edge hints retired for good, times each hint was shown, and each hint's
## retire progress (first-night.md 2.3).
@export var hints_retired: Array[String] = []
@export var hint_shows: Dictionary = {}
@export var hint_progress: Dictionary = {}
## Campaign Nights this profile has won, in any campaign on any machine. Night 1
## here is what offers Skip lessons in the lobby (menus.md).
@export var nights_cleared: Array[int] = []
## The Road at Dusk (onboarding.md 2): Out the Door walked (and with which
## hero), the heroes whose road is walked, every beat done ("<road id>/<beat
## index>"), every beat's Gold lamp, the Codex notes the roads have written,
## and the heroes whose road the class select has already offered once.
@export var out_the_door_done: bool = false
@export var out_the_door_class: String = ""
@export var roads_done: Array[String] = []
@export var road_beats_done: Array[String] = []
@export var road_gold: Array[String] = []
@export var road_notes: Array[String] = []
@export var road_offered: Array[String] = []


static func load_or_new(path: String = DEFAULT_PATH) -> UnlockState:
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if res is UnlockState:
			return res as UnlockState
	return UnlockState.new()


func save_to(path: String = DEFAULT_PATH) -> Error:
	return ResourceSaver.save(self, path)


func unlock(key: String) -> void:
	if not campaign_unlocks.has(key):
		campaign_unlocks.append(key)
		_stamp(key)


func record_sighting(key: String) -> void:
	sightings[key] = int(sightings.get(key, 0)) + 1
	_stamp(key)


func mark_opened(key: String) -> void:
	if not opened.has(key):
		opened.append(key)


func is_new(key: String) -> bool:
	return unlock_order.has(key) and not opened.has(key)


func sightings_of(key: String) -> int:
	return int(sightings.get(key, 0))


func lesson_done(lesson: String) -> bool:
	return lessons_done.has(lesson)


func mark_lesson(lesson: String) -> void:
	if not lesson.is_empty() and not lessons_done.has(lesson):
		lessons_done.append(lesson)


func has_cleared(night: int) -> bool:
	return nights_cleared.has(night)


func mark_cleared(night: int) -> void:
	if night > 0 and not nights_cleared.has(night):
		nights_cleared.append(night)


static func beat_key(road_id: StringName, index: int) -> String:
	return "%s/%d" % [road_id, index]


func road_walked(class_id: StringName) -> bool:
	return roads_done.has(String(class_id))


func beat_done(road_id: StringName, index: int) -> bool:
	return road_beats_done.has(beat_key(road_id, index))


## A beat succeeded on the walk (not a replay): it is done for good.
func mark_beat(road_id: StringName, index: int) -> void:
	var k: String = beat_key(road_id, index)
	if not road_beats_done.has(k):
		road_beats_done.append(k)


func has_gold(road_id: StringName, index: int) -> bool:
	return road_gold.has(beat_key(road_id, index))


## Lights a beat's Gold lamp (walks and replays both light it).
func mark_gold(road_id: StringName, index: int) -> void:
	var k: String = beat_key(road_id, index)
	if not road_gold.has(k):
		road_gold.append(k)


func note_seen(road_id: StringName, index: int) -> bool:
	return road_notes.has(beat_key(road_id, index))


func mark_note(road_id: StringName, index: int) -> void:
	var k: String = beat_key(road_id, index)
	if not road_notes.has(k):
		road_notes.append(k)


func mark_road_walked(class_id: StringName) -> void:
	if not roads_done.has(String(class_id)):
		roads_done.append(String(class_id))


func mark_out_the_door(class_id: StringName) -> void:
	out_the_door_done = true
	if out_the_door_class.is_empty():
		out_the_door_class = String(class_id)


func hint_retired(id: String) -> bool:
	return hints_retired.has(id)


## Retires a hint for good and marks its lesson done.
func retire_hint(id: String, lesson: String = "") -> void:
	if not hints_retired.has(id):
		hints_retired.append(id)
	mark_lesson(lesson)


func hint_shows_of(id: String) -> int:
	return int(hint_shows.get(id, 0))


func count_hint_show(id: String) -> void:
	hint_shows[id] = hint_shows_of(id) + 1


## Adds `n` to a hint's retire progress and returns the new total.
func add_hint_progress(id: String, n: int = 1) -> int:
	var v: int = int(hint_progress.get(id, 0)) + n
	hint_progress[id] = v
	return v


func _stamp(key: String) -> void:
	if not unlock_order.has(key):
		unlock_order[key] = unlock_order.size() + 1
