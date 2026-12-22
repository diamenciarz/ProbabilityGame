class_name LongNightWave
extends RefCounted
## One generated Long Night wave: district, arena, mix and the encounter the
## fight plays. Built by LongNightGenerator; packed for the network.

var wave: int = 1
var watch: int = 1
var bell: bool = false
var elite_wave: bool = false
var district_id: StringName = &""
var district_name: String = ""
var arena_id: StringName = &""
var arena_name: String = ""
var objective: EncounterData.Objective = EncounterData.Objective.CLEAR
var budget: int = 0
var threat: int = 0
var deepening: int = 0
var g: float = 1.0
var guest_id: StringName = &""
var boss_id: StringName = &""
var boss_name: String = ""
var deeper_loop: int = 0
var elite_count: int = 0
var elite_labels: PackedStringArray = PackedStringArray()
var roster_ids: PackedStringArray = PackedStringArray()
var encounter: EncounterData
## Packed mix for clients: [{id, count, elite, affix, promoted}].
var pack: Array[Dictionary] = []


func to_dict() -> Dictionary:
	return {
		"wave": wave,
		"watch": watch,
		"bell": bell,
		"elite_wave": elite_wave,
		"district_id": String(district_id),
		"district_name": district_name,
		"arena_id": String(arena_id),
		"arena_name": arena_name,
		"objective": int(objective),
		"budget": budget,
		"threat": threat,
		"deepening": deepening,
		"g": g,
		"guest_id": String(guest_id),
		"boss_id": String(boss_id),
		"boss_name": boss_name,
		"deeper_loop": deeper_loop,
		"elite_count": elite_count,
		"elite_labels": Array(elite_labels),
		"roster_ids": Array(roster_ids),
		"pack": pack.duplicate(true),
	}


static func from_dict(d: Dictionary) -> LongNightWave:
	var w := LongNightWave.new()
	w.wave = int(d.get("wave", 1))
	w.watch = int(d.get("watch", 1))
	w.bell = bool(d.get("bell", false))
	w.elite_wave = bool(d.get("elite_wave", false))
	w.district_id = StringName(str(d.get("district_id", "")))
	w.district_name = str(d.get("district_name", ""))
	w.arena_id = StringName(str(d.get("arena_id", "")))
	w.arena_name = str(d.get("arena_name", ""))
	w.objective = int(d.get("objective", 0)) as EncounterData.Objective
	w.budget = int(d.get("budget", 0))
	w.threat = int(d.get("threat", 0))
	w.deepening = int(d.get("deepening", 0))
	w.g = float(d.get("g", 1.0))
	w.guest_id = StringName(str(d.get("guest_id", "")))
	w.boss_id = StringName(str(d.get("boss_id", "")))
	w.boss_name = str(d.get("boss_name", ""))
	w.deeper_loop = int(d.get("deeper_loop", 0))
	w.elite_count = int(d.get("elite_count", 0))
	w.elite_labels = PackedStringArray(d.get("elite_labels", []))
	w.roster_ids = PackedStringArray(d.get("roster_ids", []))
	var packed: Variant = d.get("pack", [])
	if packed is Array:
		for row: Variant in packed:
			if row is Dictionary:
				w.pack.append((row as Dictionary).duplicate())
	return w
