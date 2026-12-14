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
	battle._damage._gain_ward(target, n)
