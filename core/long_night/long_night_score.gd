class_name LongNightScore
extends RefCounted
## Wave and run score (docs/campaign/long-night.md section 8).

static func threat_cleared(wave: LongNightWave, result: Dictionary, cfg: LongNightData = null) -> int:
	var data: LongNightData = cfg if cfg != null else LongNightData.load_default()
	if wave != null and wave.bell:
		var adds: int = 0
		var monsters: Variant = result.get("monsters", {})
		if monsters is Dictionary:
			adds = int((monsters as Dictionary).get("killed", 0))
			# The boss itself counts as 30; adds are the rest of the kills.
			adds = maxi(adds - 1, 0)
		return data.boss_score_threat + adds
	if wave != null and wave.threat > 0:
		return wave.threat
	var monsters2: Variant = result.get("monsters", {})
	if monsters2 is Dictionary:
		return int((monsters2 as Dictionary).get("killed", 0))
	return 0


static func feats_from(result: Dictionary, events: Array, stats: Dictionary, cfg: LongNightData = null) -> Dictionary:
	var data: LongNightData = cfg if cfg != null else LongNightData.load_default()
	var turnabouts: int = 0
	var detunes: int = 0
	for item: Variant in events:
		var e: BattleEvent = item as BattleEvent
		if e == null:
			continue
		if e.type == BattleEvent.Type.TURNABOUT:
			turnabouts += 1
		var key: String = String(e.key)
		if key.contains("detune") and (e.type == BattleEvent.Type.TELEGRAPH_CANCELLED or String(e.detail).contains("interrupt")):
			detunes += 1
	var answers: int = 0
	var downs: int = 0
	var heroes: Variant = result.get("heroes", [])
	if heroes is Array:
		for row: Variant in heroes:
			if not (row is Dictionary):
				continue
			var h: Dictionary = row
			answers += int(h.get("answers", 0))
			if int(h.get("times_downed", 0)) > 0 or int(h.get("end_hp", 1)) <= 0:
				downs += 1
	var buildings: int = 0
	var bld: Variant = result.get("buildings", {})
	if bld is Dictionary:
		buildings = int((bld as Dictionary).get("saved", 0))
	var citizens: int = int(stats.get("citizens", 0))
	return {
		"turnabouts": turnabouts,
		"detunes": detunes,
		"answers": answers,
		"buildings": buildings,
		"citizens": citizens,
		"nobody_down": downs == 0,
		"points": turnabouts * data.feat_turnabout + detunes * data.feat_detune + answers * data.feat_answer + buildings * data.feat_building + citizens * data.feat_citizen,
	}


static func wave_score(threat: int, feats: Dictionary, cfg: LongNightData = null) -> int:
	var data: LongNightData = cfg if cfg != null else LongNightData.load_default()
	var base: int = data.score_per_threat * threat + int(feats.get("points", 0))
	if bool(feats.get("nobody_down", false)):
		base += (base * data.nobody_down_percent) / 100
	return base
