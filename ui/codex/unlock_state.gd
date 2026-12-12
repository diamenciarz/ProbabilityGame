class_name UnlockState
extends Resource
## The local player's unlocks (codex.md, Unlocks): what Renown has unlocked,
## what has been seen in play and which Codex entries were opened. Each
## player has their own; the host's never applies to clients. Saved to
## user://unlocks.tres.
##
## Keys are Codex keys, "<kind>/<id>" (for example "card/jab", "enemy/lamprey").

enum State { LOCKED, SEEN, KNOWN }

const DEFAULT_PATH: String = "user://unlocks.tres"
## Bump when the saved layout changes; older saves are converted on load.
const FORMAT_VERSION: int = 1

## Times an enemy, telegraph or combo must be met before it is Known.
const KNOWN_AFTER_SIGHTINGS: int = 3

@export var format_version: int = FORMAT_VERSION
## Classes every player starts with. Their decks, keepsakes and dice groups
## are Known too.
@export var starter_classes: Array[StringName] = [&"stoker"]
## The six base dice, always Known.
@export var base_dice: Array[StringName] = [&"bent_coin_d2", &"cog_d4", &"brass_d6", &"copper_d8", &"witchbone_d10", &"moon_d12"]
## Keys unlocked by Renown (classes, cards, Satchel dice, lore).
@export var renown_unlocks: Array[String] = []
## Key -> times seen in play (enemies, intents, combos).
@export var sightings: Dictionary = {}
## Keys whose Codex entry has been opened (clears the New badge).
@export var opened: Array[String] = []
## Key -> order it became Known or Seen, for "newest unlock" sorting.
@export var unlock_order: Dictionary = {}
## Renown per class id.
@export var renown: Dictionary = {}
## Best wave reached in the Long Night (endless).
@export var best_wave: int = 0


static func load_or_new(path: String = DEFAULT_PATH) -> UnlockState:
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if res is UnlockState:
			return res as UnlockState
	return UnlockState.new()


func save_to(path: String = DEFAULT_PATH) -> Error:
	return ResourceSaver.save(self, path)


func unlock(key: String) -> void:
	if not renown_unlocks.has(key):
		renown_unlocks.append(key)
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


func average_renown() -> float:
	if renown.is_empty():
		return 0.0
	var total: float = 0.0
	for k: Variant in renown:
		total += float(renown[k])
	return total / renown.size()


func _stamp(key: String) -> void:
	if not unlock_order.has(key):
		unlock_order[key] = unlock_order.size() + 1
