class_name LongNightEncounter
extends RefCounted
## Packs a Long Night EncounterData for the wire and rebuilds it on a client.
## Promoted elites are copies, so the pack carries id, count, elite, affix
## and whether the copy was promoted.

const ENEMY_DIR: String = "res://data/enemies"
const ARENA_DIR: String = "res://data/arenas"


static func pack(enc: EncounterData) -> Dictionary:
	if enc == null:
		return {}
	var rows: Array = []
	for i: int in enc.enemies.size():
		var e: EnemyData = enc.enemies[i]
		if e == null:
			continue
		rows.append({
			"id": String(e.id),
			"count": enc.counts[i] if i < enc.counts.size() else 1,
			"elite": e.elite,
			"affix": String(e.elite_affix),
			"promoted": e.elite and e.elite_affix != &"" and e.id != &"bell_jar_abbess",
			"hp": e.max_hp,
			"threat": e.threat,
		})
	var arena_id: String = ""
	if not enc.arenas.is_empty() and enc.arenas[0] != null:
		arena_id = String(enc.arenas[0].id)
	return {
		"id": String(enc.id),
		"display_name": enc.display_name,
		"objective": int(enc.objective),
		"rows": rows,
		"arena": arena_id,
		"boss": String(enc.boss.id) if enc.boss != null else "",
		"add_threat_percent": enc.add_threat_percent,
		"skip_party_scale": enc.skip_party_scale,
		"threat_budget_override": enc.threat_budget_override,
		"surfacing_bells_override": enc.surfacing_bells_override,
		"deepening": enc.deepening,
		"boss_hp_percent": enc.boss_hp_percent,
		"rhythm": enc.rhythm,
		"leviathan_surge": enc.leviathan_surge,
		"brass_early": enc.brass_early,
		"weight_signs_set": enc.weight_signs_set,
		"citizen_count": enc.citizen_count,
		"destroy_hp": enc.destroy_hp,
		"destroy_bells": enc.destroy_bells,
		"destroy_elite": enc.destroy_elite,
		"finale": enc.rhythm_goal != null,
	}


static func unpack(d: Dictionary) -> EncounterData:
	var enc := EncounterData.new()
	if d.is_empty():
		return enc
	enc.id = StringName(str(d.get("id", "long_night")))
	enc.display_name = str(d.get("display_name", ""))
	enc.objective = int(d.get("objective", 0)) as EncounterData.Objective
	enc.exact_mix = true
	enc.skip_party_scale = bool(d.get("skip_party_scale", true))
	enc.threat_budget_override = int(d.get("threat_budget_override", 0))
	enc.surfacing_bells_override = int(d.get("surfacing_bells_override", 0))
	enc.deepening = int(d.get("deepening", 0))
	enc.boss_hp_percent = int(d.get("boss_hp_percent", 100))
	enc.add_threat_percent = int(d.get("add_threat_percent", 0))
	enc.rhythm = bool(d.get("rhythm", false))
	enc.leviathan_surge = bool(d.get("leviathan_surge", false))
	enc.brass_early = bool(d.get("brass_early", true))
	enc.weight_signs_set = bool(d.get("weight_signs_set", false))
	enc.citizen_count = int(d.get("citizen_count", 0))
	enc.destroy_hp = int(d.get("destroy_hp", 0))
	enc.destroy_bells = int(d.get("destroy_bells", 0))
	enc.destroy_elite = bool(d.get("destroy_elite", false))
	enc.elites_by_players = PackedInt32Array([0, 0, 0, 0, 0, 0])
	var arena: ArenaData = _arena(StringName(str(d.get("arena", ""))))
	if arena != null:
		var arenas: Array[ArenaData] = []
		arenas.append(arena)
		enc.arenas = arenas
	var roster: Array[EnemyData] = []
	var counts := PackedInt32Array()
	var rows: Variant = d.get("rows", [])
	if rows is Array:
		for item: Variant in rows:
			if not (item is Dictionary):
				continue
			var row: Dictionary = item
			var e: EnemyData = monster(StringName(str(row.get("id", ""))), str(row.get("affix", "")), bool(row.get("promoted", false)), int(row.get("hp", 0)), int(row.get("threat", 0)))
			if e == null:
				continue
			roster.append(e)
			counts.append(int(row.get("count", 1)))
	enc.enemies = roster
	enc.counts = counts
	var boss_id: StringName = StringName(str(d.get("boss", "")))
	if boss_id != &"":
		enc.boss = _enemy(boss_id)
		enc.exact_mix = false
	if bool(d.get("finale", false)):
		enc.rhythm_goal = load("res://data/campaign/night5_rhythm.tres") as RhythmGoalData
		enc.off_board = load("res://data/enemies/leviathan.tres") as EnemyData
		enc.leviathan_surge = false
	elif enc.leviathan_surge:
		enc.off_board = load("res://data/enemies/leviathan.tres") as EnemyData
	return enc


static func monster(id: StringName, affix_id: String, promoted: bool, hp: int = 0, threat: int = 0) -> EnemyData:
	var base: EnemyData = _enemy(id)
	if base == null:
		return null
	var e: EnemyData = base
	if affix_id != "":
		var affix: EliteAffixData = _affix(StringName(affix_id))
		if affix != null:
			e = affix.apply(base)
	if promoted:
		e = e.duplicate(true) as EnemyData
		e.elite = true
		e.max_hp = hp if hp > 0 else base.max_hp * 2
		e.threat = threat if threat > 0 else base.threat * 2
	elif e != base:
		e = e.duplicate(true) as EnemyData
	return e


static func _enemy(id: StringName) -> EnemyData:
	var path: String = ENEMY_DIR.path_join("%s.tres" % String(id))
	if ResourceLoader.exists(path):
		return load(path) as EnemyData
	return null


static func _arena(id: StringName) -> ArenaData:
	if id == &"":
		return null
	var catalog: CampaignCatalog = CampaignCatalog.scan()
	return catalog.arena(id)


static func _affix(id: StringName) -> EliteAffixData:
	for a: EliteAffixData in EliteAffixData.load_all():
		if a.id == id:
			return a
	return null
