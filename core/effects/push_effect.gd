class_name PushEffect
extends EffectHandler
## EffectData.Kind.PUSH.

func kind() -> EffectData.Kind:
	return EffectData.Kind.PUSH

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	var n: int = e.amount + (ctx.push_bonus if ctx != null else 0)
	var dir: int = ctx.direction if ctx != null and ctx.direction >= 0 else HexCoord.direction_between(source.hex, target.hex)
	var moved: int = battle._push(target, dir, n, credit)
	if e.per_hex_damage > 0 and moved > 0 and target.on_board():
		battle._deal_damage(source, target, battle._effects._scaled(ctx, moved * e.per_hex_damage), credit, false, &"effect")
	if e.knockdown_min_hexes > 0 and moved >= e.knockdown_min_hexes and target.alive and not target.canal_born:
		for it: Intent in battle.live_intents_of(target):
			battle.intents.erase(it)
			battle._emit(battle.T.TELEGRAPH_CANCELLED, credit, target.id, it.uid, &"knocked down")
