class_name LongNightRun
extends RefCounted
## The host's Long Night. Pure state: wave number, Watch, HP, bags, score
## and seed. Screens call these methods and render the phase.

enum Phase { INTRO, PREVIEW, FIGHT, REST, ENDED }

var cfg: LongNightData
var generator: LongNightGenerator
var rng: SimRng
var phase: Phase = Phase.INTRO
var wave: int = 1
var watch: int = 1
var party_size: int = 1
var fathom: int = 0
var seed: int = 1
var score: int = 0
var waves_cleared: int = 0
var ended_district: String = ""
var current: LongNightWave
var used_arenas: PackedStringArray = PackedStringArray()
var sightings: Dictionary = {}
var unlocked: PackedInt32Array = PackedInt32Array([1])
var bags_awarded: Array[StringName] = []
## Every Bell-wave bag of this run, kept for the end screen after a Rest.
var bags_won: Array[StringName] = []
## Last wave's score breakdown, for the preview and the end screen.
var last_wave_score: int = 0
var last_feats: Dictionary = {}


static func start(p_party: int, p_fathom: int, p_seed: int, p_unlocked: PackedInt32Array, p_sightings: Dictionary = {}) -> LongNightRun:
	var run := LongNightRun.new()
	run.cfg = LongNightData.load_default()
	run.generator = LongNightGenerator.new(run.cfg)
	run.party_size = clampi(p_party, 1, 6)
	run.fathom = clampi(p_fathom, 0, 8)
	run.seed = p_seed if p_seed != 0 else 1
	run.rng = SimRng.new(run.seed)
	run.unlocked = p_unlocked if not p_unlocked.is_empty() else PackedInt32Array([1])
	run.sightings = p_sightings.duplicate()
	run.phase = Phase.INTRO
	run.wave = 1
	run.watch = 1
	run._prepare_wave()
	return run


static func from_dict(d: Dictionary) -> LongNightRun:
	var run := LongNightRun.new()
	run.cfg = LongNightData.load_default()
	run.generator = LongNightGenerator.new(run.cfg)
	run.phase = int(d.get("phase", 0)) as Phase
	run.wave = int(d.get("wave", 1))
	run.watch = int(d.get("watch", 1))
	run.party_size = int(d.get("party_size", 1))
	run.fathom = int(d.get("fathom", 0))
	run.seed = int(d.get("seed", 1))
	run.rng = SimRng.new(run.seed)
	run.score = int(d.get("score", 0))
	run.waves_cleared = int(d.get("waves_cleared", 0))
	run.ended_district = str(d.get("ended_district", ""))
	run.used_arenas = PackedStringArray(d.get("used_arenas", []))
	run.unlocked = PackedInt32Array(d.get("unlocked", [1]))
	var sights: Variant = d.get("sightings", {})
	if sights is Dictionary:
		run.sightings = (sights as Dictionary).duplicate()
	var wave_d: Variant = d.get("current", {})
	if wave_d is Dictionary and not (wave_d as Dictionary).is_empty():
		run.current = LongNightWave.from_dict(wave_d)
		var pack: Variant = d.get("encounter", {})
		if pack is Dictionary:
			run.current.encounter = LongNightEncounter.unpack(pack)
	run.last_wave_score = int(d.get("last_wave_score", 0))
	var won_bags: Variant = d.get("bags_won", [])
	if won_bags is Array:
		for id: Variant in won_bags:
			run.bags_won.append(StringName(str(id)))
	return run


func to_dict() -> Dictionary:
	return {
		"phase": int(phase),
		"wave": wave,
		"watch": watch,
		"party_size": party_size,
		"fathom": fathom,
		"seed": seed,
		"score": score,
		"waves_cleared": waves_cleared,
		"ended_district": ended_district,
		"used_arenas": Array(used_arenas),
		"unlocked": Array(unlocked),
		"sightings": sightings.duplicate(),
		"current": current.to_dict() if current != null else {},
		"encounter": LongNightEncounter.pack(current.encounter) if current != null else {},
		"last_wave_score": last_wave_score,
		"bags_won": _bag_ids(bags_won),
	}


func _bag_ids(ids: Array[StringName]) -> Array:
	var out: Array = []
	for id: StringName in ids:
		out.append(String(id))
	return out


func finish_intro() -> Phase:
	if phase != Phase.INTRO:
		return phase
	phase = Phase.PREVIEW
	return phase


func begin_fight() -> Phase:
	if phase != Phase.PREVIEW and phase != Phase.REST:
		return phase
	phase = Phase.FIGHT
	return phase


func current_encounter() -> EncounterData:
	if current == null:
		return null
	return current.encounter


func fight_seed() -> int:
	return ("%d/wave/%d" % [seed, wave]).hash() & 0x7fffffff


## The wave was won. Banks the score, awards Bell-wave bags when `save` is
## given, and opens the next preview or the Rest.
func on_wave_won(result: Dictionary, events: Array, stats: Dictionary, save: CampaignSave = null) -> Phase:
	if phase != Phase.FIGHT:
		return phase
	var threat: int = LongNightScore.threat_cleared(current, result, cfg)
	var feats: Dictionary = LongNightScore.feats_from(result, events, stats, cfg)
	last_feats = feats
	last_wave_score = LongNightScore.wave_score(threat, feats, cfg)
	score += last_wave_score
	waves_cleared = wave
	if current != null:
		ended_district = current.district_name
		_note_sightings(current)
	if current != null and current.bell and save != null:
		var won_bags: Array[StringName] = LongNightBags.award_bell_wave(BagGenData.load_default(), save, wave, party_size, fathom, rng)
		bags_awarded.append_array(won_bags)
		bags_won.append_array(won_bags)
	if current != null and current.bell:
		phase = Phase.REST
		return phase
	wave += 1
	watch = cfg.watch_of(wave)
	_prepare_wave()
	phase = Phase.PREVIEW
	return phase


func on_wave_lost() -> Phase:
	if phase != Phase.FIGHT:
		return phase
	if current != null:
		ended_district = current.district_name
	phase = Phase.ENDED
	return phase


func finish_rest() -> Phase:
	if phase != Phase.REST:
		return phase
	wave += 1
	watch = cfg.watch_of(wave)
	used_arenas = PackedStringArray()
	_prepare_wave()
	phase = Phase.PREVIEW
	return phase


func abandon() -> Phase:
	phase = Phase.ENDED
	return phase


func set_party_size(n: int) -> void:
	party_size = clampi(n, 1, 6)
	if phase == Phase.PREVIEW or phase == Phase.REST:
		_prepare_wave()


func _prepare_wave() -> void:
	if wave == 1 or (wave - 1) % cfg.watch_length == 0:
		used_arenas = PackedStringArray()
	var wave_rng := SimRng.new(("%d/gen/%d/%d" % [seed, wave, party_size]).hash() & 0x7fffffff)
	current = generator.generate(wave, party_size, fathom, unlocked, sightings, wave_rng, used_arenas)
	if current != null and current.arena_id != &"" and not current.bell:
		used_arenas.append(String(current.arena_id))
	watch = current.watch if current != null else cfg.watch_of(wave)


func _note_sightings(w: LongNightWave) -> void:
	if w == null:
		return
	for id: String in w.roster_ids:
		sightings[id] = int(sightings.get(id, 0)) + 1
	if w.boss_id != &"":
		sightings[String(w.boss_id)] = int(sightings.get(String(w.boss_id), 0)) + 1
