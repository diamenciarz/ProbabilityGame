class_name WardEffect
extends EffectHandler
## EffectData.Kind.WARD.

func kind() -> EffectData.Kind:
	return EffectData.Kind.WARD

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var n: int = e.amount + (ctx.main_bonus(EffectData.Kind.WARD) if ctx != null else 0)
	if e.to_covered_heroes:
		# Every hero the target's live intents cover (Bedtime Milk's [W]).
		var seen: Dictionary[int, bool] = {}
		for it: Intent in battle.live_intents_of(target):
			for h: Vector2i in battle.intent_hexes(it):
				var v: Unit = battle.board.unit_at(h)
				if v != null and v.is_hero() and v.active() and not seen.has(v.id):
					seen[v.id] = true
					battle._damage._gain_ward(v, n)
		return
	if e.near_summon != &"" and _source != null and _beside_own(battle, _source, target, e.near_summon):
		n += e.near_bonus
	if e.to_source_if_foe and _source != null and target.team != _source.team:
		target = _source
	battle._damage._gain_ward(target, n)


## True when `target` stands beside one of `owner`'s `summon_id` objects.
static func _beside_own(battle: Battle, owner: Unit, target: Unit, summon_id: StringName) -> bool:
	for v: Unit in CardAnchors.own(battle, owner, summon_id):
		if HexCoord.distance_v(v.hex, target.hex) == 1:
			return true
	return false
