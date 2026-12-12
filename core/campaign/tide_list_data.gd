class_name TideListData
extends Resource
## Every tide of a night, plus fallback enemy ids for ones not in the catalogue yet.

@export var id: StringName = &""
@export var tides: Array[TideData] = []
## Parallel arrays: an enemy id that may be missing, and the id to use instead.
@export var fallback_from: PackedStringArray = PackedStringArray()
@export var fallback_to: PackedStringArray = PackedStringArray()


func tide(tide_id: StringName) -> TideData:
	for t: TideData in tides:
		if t.id == tide_id:
			return t
	return null


func fallback(enemy_id: StringName) -> StringName:
	for i: int in fallback_from.size():
		if StringName(fallback_from[i]) == enemy_id and i < fallback_to.size():
			return StringName(fallback_to[i])
	return &""
