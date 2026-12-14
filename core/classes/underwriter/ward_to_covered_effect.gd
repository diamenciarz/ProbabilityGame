class_name WardToCoveredEffect
extends EffectHandler
## EffectData.Kind.WARD_TO_COVERED (Claim Denied's [W]): every hero the
## target monster's live aimed intents cover gains `amount` Ward. Applied
## before the card turns the intent.

func kind() -> EffectData.Kind:
	return EffectData.Kind.WARD_TO_COVERED


func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	for h: Unit in heroes_under_aim(battle, target):
		battle._damage._gain_ward(h, e.amount)


## Active heroes standing in a live aimed intent of `m`, each once.
static func heroes_under_aim(battle: Battle, m: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	if m == null:
		return out
	for it: Intent in battle.live_intents_of(m):
		if it.data.anchor != IntentData.Anchor.AIMED:
			continue
		for hx: Vector2i in battle.intent_hexes(it):
			var v: Unit = battle.board.unit_at(hx)
			if v != null and v.is_hero() and v.active() and not out.has(v):
				out.append(v)
	return out
