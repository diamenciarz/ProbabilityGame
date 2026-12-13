class_name NightList
extends RefCounted
## The campaign's Nights in order, read from `data/campaign/nights.json`
## (docs/campaign/nights-2-5.md, section 1). Night N unlocks when Night N-1 is
## cleared; Night 1 is always open. A Night with an empty `resource` has no
## `NightData` yet and opens a short story intro and the lobby.

const DEFAULT_PATH: String = "res://data/campaign/nights.json"


class Entry extends RefCounted:
	var number: int = 0
	var display_name: String = ""
	var boss: String = ""
	## Path of the Night's NightData, or "" when it has none yet.
	var resource_path: String = ""
	## Rarity id -> weight for the bags a clear awards.
	var award_weights: Dictionary[StringName, int] = {}

	func has_content() -> bool:
		return resource_path != "" and ResourceLoader.exists(resource_path)


var nights: Array[Entry] = []


static func load_default() -> NightList:
	return load_from(DEFAULT_PATH)


static func load_from(path: String) -> NightList:
	var list: NightList = NightList.new()
	var json: JSON = JSON.new()
	var parsed: Variant = null
	if json.parse(FileAccess.get_file_as_string(path)) == OK:
		parsed = json.data
	if not (parsed is Dictionary):
		return list
	var rows: Variant = (parsed as Dictionary).get("nights", [])
	if not (rows is Array):
		return list
	for row: Variant in rows as Array:
		if not (row is Dictionary):
			continue
		var d: Dictionary = row
		var e: Entry = Entry.new()
		e.number = int(d.get("number", 0))
		e.display_name = str(d.get("name", ""))
		e.boss = str(d.get("boss", ""))
		e.resource_path = str(d.get("resource", ""))
		var weights: Variant = d.get("award_weights", {})
		if weights is Dictionary:
			for k: Variant in (weights as Dictionary):
				e.award_weights[StringName(str(k))] = int((weights as Dictionary)[k])
		if e.number > 0:
			list.nights.append(e)
	list.nights.sort_custom(func(a: Entry, b: Entry) -> bool: return a.number < b.number)
	return list


func count() -> int:
	return nights.size()


func entry(number: int) -> Entry:
	for e: Entry in nights:
		if e.number == number:
			return e
	return null
