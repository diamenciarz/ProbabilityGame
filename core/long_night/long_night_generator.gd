class_name LongNightGenerator
extends RefCounted
## Builds one Long Night wave from the host's seed (docs/campaign/long-night.md
## section 2). Same seed, party, Fathom and unlocked nights give the same wave.

const ROLES: Array[String] = ["fodder", "line", "mover", "artillery", "heavy", "support", "raider"]
const HOME: Dictionary = {
	1: ["spawnling", "brinebloat", "drowned_citizen", "toll_taker", "lamprey", "choir_singer"],
	2: ["spawnling", "brinebloat", "drayman", "hop_bine", "head_of_froth", "dredger"],
	3: ["spawnling", "drowned_citizen", "witness", "repossessor", "galley_press", "lamprey", "dredger"],
	4: ["spawnling", "toll_taker", "slag_hauler", "riveter", "kiln_toad", "lamprey", "dredger"],
	5: ["spawnling", "drowned_citizen", "hush_acolyte", "leviathan_tendril", "choir_singer", "lamprey"],
}
const ROLE_OF: Dictionary = {
	"spawnling": "fodder",
	"brinebloat": "fodder",
	"head_of_froth": "fodder",
	"head_of_froth_split": "fodder",
	"drowned_citizen": "line",
	"toll_taker": "line",
	"lamprey": "line",
	"witness": "line",
	"slag_hauler": "mover",
	"kiln_toad": "mover",
	"leviathan_tendril": "mover",
	"hop_bine": "mover",
	"choir_singer": "artillery",
	"galley_press": "artillery",
	"drayman": "artillery",
	"dredger": "heavy",
	"bell_jar_abbess": "heavy",
	"riveter": "support",
	"hush_acolyte": "support",
	"repossessor": "raider",
}
const PARTY_ELITES: Array[int] = [0, 0, 1, 1, 2, 2]

var cfg: LongNightData
var catalog: CampaignCatalog
var nights: NightList


func _init(p_cfg: LongNightData = null, p_catalog: CampaignCatalog = null, p_nights: NightList = null) -> void:
	cfg = p_cfg if p_cfg != null else LongNightData.load_default()
	catalog = p_catalog if p_catalog != null else CampaignCatalog.scan()
	nights = p_nights if p_nights != null else NightList.load_default()


static func budget_for(wave: int, party: int, fathom: int, rules: RulesData = null, data: LongNightData = null) -> int:
	var r: RulesData = rules if rules != null else load("res://data/rules/core_rules.tres") as RulesData
	var d: LongNightData = data if data != null else LongNightData.load_default()
	var n: int = clampi(party, 1, 6)
	var f: int = clampi(fathom, 0, 8)
	var g: float = d.g(wave)
	if d.is_bell_wave(wave):
		g = d.curve_hold
	# Spec: 23 × (1.5N − 0.5) × (1 + 0.1F) × g(w). The campaign curve is N, not this.
	var raw: float = float(r.base_threat) * (1.5 * float(n) - 0.5) * (1.0 + 0.1 * float(f)) * g
	return maxi(1, _round_half_even(raw))


## The budget table rounds 80.5 to 80 (half to even).
static func _round_half_even(x: float) -> int:
	var base: float = floorf(x)
	var frac: float = x - base
	if frac > 0.5:
		return int(base) + 1
	if frac < 0.5:
		return int(base)
	var n: int = int(base)
	return n if n % 2 == 0 else n + 1


static func role_of(enemy: EnemyData) -> String:
	if enemy == null:
		return ""
	for role: String in ROLES:
		if enemy.keywords.has(role):
			return role
	return str(ROLE_OF.get(String(enemy.id), ""))


static func unlocked_nights(save: CampaignSave) -> PackedInt32Array:
	var out := PackedInt32Array()
	if save == null:
		out.append(1)
		return out
	for n: int in range(1, 6):
		if save.is_cleared(n):
			out.append(n)
	if out.is_empty():
		out.append(1)
	return out


func district_for(watch: int, unlocked: PackedInt32Array) -> DistrictData:
	var nights_open: PackedInt32Array = unlocked if not unlocked.is_empty() else PackedInt32Array([1])
	var night: int = nights_open[(maxi(watch, 1) - 1) % nights_open.size()]
	return _district(night)


func generate(wave: int, party: int, fathom: int, unlocked: PackedInt32Array, sightings: Dictionary, rng: SimRng, used_arenas: PackedStringArray = PackedStringArray()) -> LongNightWave:
	var n: int = clampi(party, 1, 6)
	var w: LongNightWave = LongNightWave.new()
	w.wave = maxi(wave, 1)
	w.watch = cfg.watch_of(w.wave)
	w.bell = cfg.is_bell_wave(w.wave)
	w.elite_wave = cfg.is_elite_wave(w.wave)
	w.g = cfg.g(w.wave)
	w.deepening = cfg.deepening_at(w.wave)
	w.budget = budget_for(w.wave, n, fathom, null, cfg)
	var district: DistrictData = district_for(w.watch, unlocked)
	w.district_id = district.id
	w.district_name = district.display_name
	if w.bell:
		_build_bell(w, district, n, fathom, unlocked, rng)
	else:
		_build_standard(w, district, n, fathom, unlocked, sightings, rng, used_arenas)
	if w.encounter != null:
		w.pack = _pack_rows(w.encounter)
		w.threat = _mix_threat(w.encounter)
	return w


func _build_bell(w: LongNightWave, district: DistrictData, _party: int, _fathom: int, unlocked: PackedInt32Array, rng: SimRng) -> void:
	var bosses: PackedStringArray = _unlocked_bosses(unlocked)
	var idx: int = (w.watch - 1) % maxi(bosses.size(), 1)
	var loop: int = (w.watch - 1) / maxi(bosses.size(), 1)
	w.deeper_loop = loop
	w.boss_id = StringName(bosses[idx] if not bosses.is_empty() else "old_gloam")
	var boss: EnemyData = catalog.enemy(w.boss_id)
	w.boss_name = boss.display_name if boss != null else String(w.boss_id)
	var night: int = _night_of_boss(w.boss_id)
	var boss_district: DistrictData = _district(night)
	var node: MapNodeData = boss_district.boss_node
	var enc := EncounterData.new()
	enc.id = StringName("long_night_%d" % w.wave)
	enc.display_name = "Wave %d: %s" % [w.wave, w.boss_name]
	enc.boss = boss
	enc.add_threat_percent = _boss_add_percent(boss)
	enc.add_threat_percent = roundi(float(enc.add_threat_percent) * (1.0 + float(cfg.deeper_add_threat_percent * loop) / 100.0))
	enc.boss_hp_percent = 100 + cfg.deeper_boss_hp_percent * loop
	enc.deepening = w.deepening
	enc.skip_party_scale = true
	enc.threat_budget_override = w.budget
	enc.surfacing_bells_override = cfg.surfacing_bells_late
	if node != null:
		enc.objective = node.objective
		if node.arena != null:
			var arenas: Array[ArenaData] = []
			arenas.append(node.arena)
			enc.arenas = arenas
			w.arena_id = node.arena.id
			w.arena_name = node.display_name
		enc.citizen_count = node.citizen_count
		enc.destroy_hp = node.destroy_hp
		enc.destroy_bells = node.destroy_bells
		enc.destroy_elite = node.destroy_elite
	_copy_night5(enc, boss_district, w.boss_id == &"precentor", rng)
	w.objective = enc.objective
	w.encounter = enc
	w.district_id = boss_district.id
	w.district_name = boss_district.display_name


func _build_standard(w: LongNightWave, district: DistrictData, party: int, _fathom: int, unlocked: PackedInt32Array, sightings: Dictionary, rng: SimRng, used_arenas: PackedStringArray) -> void:
	var node: MapNodeData = _pick_arena(district, used_arenas, rng)
	var arena: ArenaData = node.arena if node != null else catalog.fallback_arena()
	if node != null:
		w.arena_id = node.id
		w.arena_name = node.display_name
		w.objective = node.objective
		if node.building == "" and w.objective == EncounterData.Objective.DEFEND:
			w.objective = EncounterData.Objective.CLEAR
	var home: Array[EnemyData] = _roster(district.home_roster)
	var guest: EnemyData = _pick_guest(district, unlocked, rng)
	if guest != null:
		w.guest_id = guest.id
	var pool: Array[EnemyData] = home.duplicate()
	if guest != null:
		pool.append(guest)
	pool = _filter_pool(pool, arena, w.objective, party)
	var mix: Dictionary = {}
	var elites: Array[EnemyData] = []
	var attempt: int = 0
	var accepted: bool = false
	while attempt < cfg.mix_rerolls:
		attempt += 1
		var built: Dictionary = _mix(w, pool, guest, party, sightings, rng)
		mix = built.get("counts", {})
		elites = built.get("elites", [])
		if _mix_ok(mix, elites, w.budget, party, w.objective, arena, sightings):
			accepted = true
			break
	if not accepted:
		var fallback: Dictionary = _fallback_mix(w, pool, party, sightings, rng)
		mix = fallback.get("counts", {})
		elites = fallback.get("elites", [])
	var enc := EncounterData.new()
	enc.id = StringName("long_night_%d" % w.wave)
	enc.display_name = "Wave %d: %s" % [w.wave, w.arena_name]
	enc.objective = w.objective
	enc.exact_mix = true
	enc.skip_party_scale = true
	enc.threat_budget_override = w.budget
	enc.surfacing_bells_override = cfg.surfacing_bells_for(w.wave)
	enc.deepening = w.deepening
	enc.elites_by_players = PackedInt32Array([0, 0, 0, 0, 0, 0])
	if arena != null:
		var arenas: Array[ArenaData] = []
		arenas.append(arena)
		enc.arenas = arenas
	if node != null:
		enc.citizen_count = node.citizen_count
		enc.destroy_hp = node.destroy_hp
		enc.destroy_bells = node.destroy_bells
		enc.destroy_elite = node.destroy_elite
	_copy_night5(enc, district, false, rng)
	var roster: Array[EnemyData] = []
	var counts := PackedInt32Array()
	for e: EnemyData in elites:
		roster.append(e)
		counts.append(1)
		w.elite_count += 1
		var label: String = e.display_name
		if e.elite_affix != &"":
			label += " (%s)" % String(e.elite_affix).capitalize()
		w.elite_labels.append(label)
	var ids: Array = mix.keys()
	ids.sort()
	for id: Variant in ids:
		var row: Dictionary = mix[id] as Dictionary
		var e2: EnemyData = row.get("enemy") as EnemyData
		var c: int = int(row.get("count", 0))
		if e2 == null or c <= 0:
			continue
		roster.append(e2)
		counts.append(c)
		w.roster_ids.append(str(id))
	enc.enemies = roster
	enc.counts = counts
	w.encounter = enc


func _mix(w: LongNightWave, pool: Array[EnemyData], guest: EnemyData, party: int, sightings: Dictionary, rng: SimRng) -> Dictionary:
	var counts: Dictionary = {}
	var spent: int = 0
	var elites: Array[EnemyData] = []
	var elite_n: int = _elite_count(w.wave, party)
	var promote_pool: Array[EnemyData] = []
	for e: EnemyData in pool:
		var role: String = role_of(e)
		if role == "line" or role == "mover" or role == "artillery":
			promote_pool.append(e)
	for i: int in elite_n:
		var elite: EnemyData = _make_elite(promote_pool, rng)
		if elite == null:
			break
		if spent + elite.threat > w.budget:
			break
		elites.append(elite)
		spent += elite.threat
	var fodder_share: int = rng.range_int(cfg.fodder_floor_min_percent, cfg.fodder_floor_max_percent)
	var fodder_budget: int = (w.budget * fodder_share) / 100
	spent += _spend_role(counts, elites, pool, "fodder", fodder_budget, w.budget, spent, party, w.objective, rng, guest, w.budget, sightings)
	if not _has_role(counts, elites, "line"):
		spent += _add_one_role(counts, pool, "line", w.budget, spent, rng)
	var guard: int = 0
	while spent < w.budget and guard < 80:
		guard += 1
		var pick: EnemyData = _pick_fill(counts, elites, pool, w.budget, spent, party, w.objective, sightings, rng, guest, w.budget)
		if pick == null:
			break
		spent += _add(counts, pick, 1 if not pick.pairs else 2)
	spent = _round_fodder(counts, pool, w.budget, spent, rng)
	return {"counts": counts, "elites": elites, "spent": spent}


func _elite_count(wave: int, party: int) -> int:
	var n: int = PARTY_ELITES[clampi(party, 1, 6) - 1]
	if cfg.is_elite_wave(wave):
		n += 2 if wave >= 14 else 1
	elif wave >= 21:
		n += 1
	return n


func _make_elite(promote_pool: Array[EnemyData], rng: SimRng) -> EnemyData:
	var affixes: Array[EliteAffixData] = EliteAffixData.load_all()
	var use_abbess: bool = rng.range_int(0, 1) == 0 or promote_pool.is_empty()
	if use_abbess:
		var abbess: EnemyData = catalog.enemy(&"bell_jar_abbess")
		if abbess != null:
			if not affixes.is_empty():
				return affixes[rng.pick_index(affixes.size())].apply(abbess)
			return abbess
	if promote_pool.is_empty():
		return null
	var base: EnemyData = promote_pool[rng.pick_index(promote_pool.size())]
	var promoted: EnemyData = base.duplicate(true) as EnemyData
	promoted.elite = true
	promoted.max_hp = base.max_hp * 2
	promoted.threat = base.threat * 2
	if not affixes.is_empty():
		promoted = affixes[rng.pick_index(affixes.size())].apply(promoted)
		promoted.elite = true
		promoted.max_hp = base.max_hp * 2
		promoted.threat = base.threat * 2
	return promoted


func _spend_role(counts: Dictionary, elites: Array[EnemyData], pool: Array[EnemyData], role: String, want: int, budget: int, spent: int, party: int, objective: EncounterData.Objective, rng: SimRng, guest: EnemyData, total_budget: int, sightings: Dictionary) -> int:
	var added: int = 0
	var options: Array[EnemyData] = _of_role(pool, role)
	if options.is_empty() or want <= 0:
		return 0
	var guard: int = 0
	while added < want and spent + added < budget and guard < 40:
		guard += 1
		var e: EnemyData = options[rng.pick_index(options.size())]
		var cost: int = e.threat * (2 if e.pairs else 1)
		if spent + added + cost > budget:
			break
		if not _can_add(counts, e, cost, budget, spent + added, party, objective, guest, total_budget, elites, sightings):
			break
		added += _add(counts, e, 2 if e.pairs else 1)
	return added


func _add_one_role(counts: Dictionary, pool: Array[EnemyData], role: String, budget: int, spent: int, rng: SimRng) -> int:
	var options: Array[EnemyData] = _of_role(pool, role)
	if options.is_empty():
		return 0
	var e: EnemyData = options[rng.pick_index(options.size())]
	var n: int = 2 if e.pairs else 1
	var cost: int = e.threat * n
	if spent + cost > budget + e.threat:
		return 0
	return _add(counts, e, n)


func _pick_fill(counts: Dictionary, elites: Array[EnemyData], pool: Array[EnemyData], budget: int, spent: int, party: int, objective: EncounterData.Objective, sightings: Dictionary, rng: SimRng, guest: EnemyData, total_budget: int) -> EnemyData:
	var options: Array[EnemyData] = []
	for e: EnemyData in pool:
		var n: int = 2 if e.pairs else 1
		var cost: int = e.threat * n
		if spent + cost > budget:
			continue
		if _can_add(counts, e, cost, budget, spent, party, objective, guest, total_budget, elites, sightings):
			options.append(e)
	if options.is_empty():
		return null
	return options[rng.pick_index(options.size())]


func _can_add(counts: Dictionary, e: EnemyData, cost: int, budget: int, spent: int, party: int, objective: EncounterData.Objective, guest: EnemyData, total_budget: int, elites: Array[EnemyData] = [], sightings: Dictionary = {}) -> bool:
	if e == null or spent + cost > budget:
		return false
	var role: String = role_of(e)
	if role == "mover" and _role_threat(counts, elites, "mover") + cost > (total_budget * cfg.mover_max_percent) / 100:
		return false
	if role == "artillery" and _role_threat(counts, elites, "artillery") + cost > (total_budget * cfg.artillery_max_percent) / 100:
		return false
	if role == "support" and _role_count(counts, "support") + 1 > maxi(1, party / 2):
		return false
	if role == "raider":
		if objective != EncounterData.Objective.DEFEND and objective != EncounterData.Objective.HOLD:
			return false
		if _role_count(counts, "raider") + 1 > party:
			return false
	if guest != null and e.id == guest.id:
		var guest_spent: int = _id_threat(counts, e.id) + cost
		if guest_spent > (total_budget * cfg.guest_max_percent) / 100:
			return false
	var types: PackedStringArray = _types(counts, elites)
	if not types.has(String(e.id)) and types.size() >= cfg.distinct_types_max:
		return false
	if not types.has(String(e.id)) and _unfamiliar(e.id, sightings) and _unfamiliar_count(types, sightings) >= cfg.unfamiliar_types_max:
		return false
	if role == "line" or role == "artillery" or role == "heavy":
		var attention: int = _role_threat(counts, elites, "line") + _role_threat(counts, elites, "artillery") + _role_threat(counts, elites, "heavy")
		if attention + cost > (total_budget * cfg.attention_reroll_percent) / 100:
			return false
	return true


func _round_fodder(counts: Dictionary, pool: Array[EnemyData], budget: int, spent: int, rng: SimRng) -> int:
	var fodder: Array[EnemyData] = _of_role(pool, "fodder")
	var spawn: EnemyData = catalog.enemy(&"spawnling")
	if fodder.is_empty() and spawn != null:
		fodder.append(spawn)
	var guard: int = 0
	while spent < budget and not fodder.is_empty() and guard < 40:
		guard += 1
		var e: EnemyData = fodder[rng.pick_index(fodder.size())]
		if spent + e.threat > budget:
			if spawn != null and spent < budget:
				spent += _add(counts, spawn, 1)
			break
		spent += _add(counts, e, 1)
	if spent < budget and spawn != null:
		spent += _add(counts, spawn, 1)
	return spent


func _fallback_mix(w: LongNightWave, pool: Array[EnemyData], party: int, sightings: Dictionary, rng: SimRng) -> Dictionary:
	var counts: Dictionary = {}
	var elites: Array[EnemyData] = []
	var spent: int = 0
	var lines: Array[EnemyData] = _of_role(pool, "line")
	if not lines.is_empty():
		var line: EnemyData = lines[rng.pick_index(lines.size())]
		spent += _add(counts, line, 2 if line.pairs else 1)
	var fodder_budget: int = (w.budget * cfg.fodder_floor_min_percent) / 100
	spent += _spend_role(counts, elites, pool, "fodder", fodder_budget, w.budget, spent, party, w.objective, rng, null, w.budget, sightings)
	spent = _round_fodder(counts, pool, w.budget, spent, rng)
	return {"counts": counts, "elites": elites, "spent": spent}


func _mix_ok(counts: Dictionary, elites: Array[EnemyData], budget: int, party: int, objective: EncounterData.Objective, arena: ArenaData, sightings: Dictionary) -> bool:
	if not _has_role(counts, elites, "line"):
		return false
	if _role_threat(counts, elites, "mover") > (budget * cfg.mover_max_percent) / 100:
		return false
	if _role_threat(counts, elites, "artillery") > (budget * cfg.artillery_max_percent) / 100:
		return false
	if _role_count(counts, "support") > maxi(1, party / 2):
		return false
	if _role_count(counts, "raider") > 0 and objective != EncounterData.Objective.DEFEND and objective != EncounterData.Objective.HOLD:
		return false
	if _role_count(counts, "raider") > party:
		return false
	var types: PackedStringArray = _types(counts, elites)
	if types.size() > cfg.distinct_types_max:
		return false
	if _unfamiliar_count(types, sightings) > cfg.unfamiliar_types_max:
		return false
	if counts.has("witness") and int((counts["witness"] as Dictionary).get("count", 0)) % 2 != 0:
		return false
	if counts.has("leviathan_tendril") and not _canal_ok(arena):
		return false
	var attention: int = _role_threat(counts, elites, "line") + _role_threat(counts, elites, "artillery") + _role_threat(counts, elites, "heavy")
	if attention > (budget * cfg.attention_reroll_percent) / 100:
		return false
	return true


func _add(counts: Dictionary, e: EnemyData, n: int) -> int:
	var id: String = String(e.id)
	var row: Dictionary = counts.get(id, {"enemy": e, "count": 0})
	row["enemy"] = e
	row["count"] = int(row.get("count", 0)) + n
	counts[id] = row
	return e.threat * n


func _of_role(pool: Array[EnemyData], role: String) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for e: EnemyData in pool:
		if role_of(e) == role:
			out.append(e)
	return out


func _has_role(counts: Dictionary, elites: Array[EnemyData], role: String) -> bool:
	for e: EnemyData in elites:
		if role_of(e) == role:
			return true
	for id: Variant in counts:
		var row: Dictionary = counts[id]
		if role_of(row.get("enemy") as EnemyData) == role:
			return true
	return false


func _role_threat(counts: Dictionary, elites: Array[EnemyData], role: String) -> int:
	var n: int = 0
	for e: EnemyData in elites:
		if role_of(e) == role:
			n += e.threat
	for id: Variant in counts:
		var row: Dictionary = counts[id]
		var e: EnemyData = row.get("enemy") as EnemyData
		if role_of(e) == role:
			n += e.threat * int(row.get("count", 0))
	return n


func _role_count(counts: Dictionary, role: String) -> int:
	var n: int = 0
	for id: Variant in counts:
		var row: Dictionary = counts[id]
		if role_of(row.get("enemy") as EnemyData) == role:
			n += int(row.get("count", 0))
	return n


func _id_threat(counts: Dictionary, id: StringName) -> int:
	if not counts.has(String(id)):
		return 0
	var row: Dictionary = counts[String(id)]
	var e: EnemyData = row.get("enemy") as EnemyData
	return (e.threat if e != null else 0) * int(row.get("count", 0))


func _types(counts: Dictionary, elites: Array[EnemyData]) -> PackedStringArray:
	var out := PackedStringArray()
	for e: EnemyData in elites:
		if e != null and not out.has(String(e.id)):
			out.append(String(e.id))
	for id: Variant in counts:
		if not out.has(str(id)):
			out.append(str(id))
	return out


func _unfamiliar(id: StringName, sightings: Dictionary) -> bool:
	return int(sightings.get(String(id), sightings.get(id, 0))) < cfg.unfamiliar_sightings


func _unfamiliar_count(types: PackedStringArray, sightings: Dictionary) -> int:
	var n: int = 0
	for id: String in types:
		if _unfamiliar(StringName(id), sightings):
			n += 1
	return n


func _filter_pool(pool: Array[EnemyData], arena: ArenaData, objective: EncounterData.Objective, _party: int) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for e: EnemyData in pool:
		if e == null:
			continue
		if e.canal_bound and not _canal_ok(arena):
			continue
		if role_of(e) == "raider" and objective != EncounterData.Objective.DEFEND and objective != EncounterData.Objective.HOLD:
			continue
		out.append(e)
	return out


func _canal_ok(arena: ArenaData) -> bool:
	if arena == null or arena.canal.is_empty():
		return false
	var streets: Dictionary = {}
	for h: Vector2i in arena.streets:
		streets[h] = true
	if streets.is_empty():
		return true
	for c: Vector2i in arena.canal:
		var hex := HexCoord.new(c.x, c.y)
		for nb: HexCoord in hex.neighbors():
			if streets.has(nb.to_vector()):
				return true
	return false


func _pick_arena(district: DistrictData, used: PackedStringArray, rng: SimRng) -> MapNodeData:
	var nodes: Array[MapNodeData] = district.fight_nodes
	if nodes.is_empty():
		return null
	var fresh: Array[MapNodeData] = []
	for node: MapNodeData in nodes:
		if not used.has(String(node.id)):
			fresh.append(node)
	var pool: Array[MapNodeData] = fresh if not fresh.is_empty() else nodes
	return pool[rng.pick_index(pool.size())]


func _pick_guest(district: DistrictData, unlocked: PackedInt32Array, rng: SimRng) -> EnemyData:
	var others: Array[EnemyData] = []
	for night: int in unlocked:
		if night == district.night:
			continue
		for id: String in HOME.get(night, []):
			if district.home_roster.has(id):
				continue
			var e: EnemyData = catalog.enemy(StringName(id))
			if e != null:
				others.append(e)
	if others.is_empty():
		return null
	if rng.range_int(0, 1) == 0:
		return null
	return others[rng.pick_index(others.size())]


func _roster(ids: PackedStringArray) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for id: String in ids:
		var e: EnemyData = catalog.enemy(StringName(id))
		if e != null:
			out.append(e)
	return out


func _district(night: int) -> DistrictData:
	var entry: NightList.Entry = nights.entry(night)
	var content: NightContent = NightContent.load_night(entry.resource_path) if entry != null and entry.has_content() else NightContent.load_night()
	var roster := PackedStringArray()
	for id: String in HOME.get(night, HOME[1]):
		roster.append(id)
	var boss: StringName = StringName(cfg.boss_ids[clampi(night - 1, 0, cfg.boss_ids.size() - 1)])
	return DistrictData.from_night(content.night, night, roster, boss)


func _unlocked_bosses(unlocked: PackedInt32Array) -> PackedStringArray:
	var out := PackedStringArray()
	for night: int in unlocked:
		var i: int = night - 1
		if i >= 0 and i < cfg.boss_ids.size():
			out.append(cfg.boss_ids[i])
	if out.is_empty():
		out.append("old_gloam")
	return out


func _night_of_boss(boss_id: StringName) -> int:
	for i: int in cfg.boss_ids.size():
		if StringName(cfg.boss_ids[i]) == boss_id:
			return i + 1
	return 1


func _boss_add_percent(boss: EnemyData) -> int:
	if boss == null:
		return 50
	var path := "res://data/encounters/%s.tres" % String(boss.id)
	if ResourceLoader.exists(path):
		var authored := load(path) as EncounterData
		if authored != null and authored.add_threat_percent > 0:
			return authored.add_threat_percent
	return 50


func _copy_night5(enc: EncounterData, district: DistrictData, finale: bool, rng: SimRng) -> void:
	if district == null or not district.rhythm:
		return
	enc.rhythm = true
	enc.leviathan_surge = district.leviathan_surge and not finale
	enc.brass_early = rng.range_int(0, 1) == 0
	enc.weight_signs_set = true
	if finale:
		enc.rhythm_goal = load("res://data/campaign/night5_rhythm.tres") as RhythmGoalData
		enc.off_board = load("res://data/enemies/leviathan.tres") as EnemyData
		enc.leviathan_surge = false
	elif district.leviathan_surge:
		enc.off_board = load("res://data/enemies/leviathan.tres") as EnemyData


func _pack_rows(enc: EncounterData) -> Array[Dictionary]:
	var packed: Dictionary = LongNightEncounter.pack(enc)
	var out: Array[Dictionary] = []
	var rows: Variant = packed.get("rows", [])
	if rows is Array:
		for row: Variant in rows:
			if row is Dictionary:
				out.append(row as Dictionary)
	return out


func _mix_threat(enc: EncounterData) -> int:
	if enc.boss != null:
		return cfg.boss_score_threat
	var n: int = 0
	for i: int in enc.enemies.size():
		n += enc.enemies[i].threat * (enc.counts[i] if i < enc.counts.size() else 0)
	return n
