class_name PushEffect
extends EffectHandler
## EffectData.Kind.PUSH.

func kind() -> EffectData.Kind:
	return EffectData.Kind.PUSH

func _spec(e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> Vector2i:
	var n: int = e.amount + (ctx.push_bonus if ctx != null else 0) + (ctx.main_bonus(EffectData.Kind.PUSH) if ctx != null else 0)
	var dir: int = ctx.direction if ctx != null and ctx.direction >= 0 else HexCoord.direction_between(source.hex, target.hex)
	return Vector2i(n, dir)


func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	var spec: Vector2i = _spec(e, source, target, ctx)
	var moved: int = battle._push(target, spec.y, spec.x, credit)
	if e.per_hex_damage > 0 and moved > 0 and target.on_board():
		battle._deal_damage(source, target, battle._effects._scaled(ctx, moved * e.per_hex_damage), credit, false, &"effect")
	_knockdown(battle, e, target, moved, credit)


func forecast(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext, shift: PathForecast.Shift = null) -> PathForecast:
	if source == null or target == null or not target.on_board():
		return null
	var n: int = e.amount + (ctx.push_bonus if ctx != null else 0) + (ctx.main_bonus(EffectData.Kind.PUSH) if ctx != null else 0)
	if n <= 0:
		return null
	var from: Vector2i = battle._movement.standing(target, shift)
	var origin: Vector2i = ctx.lunge_to if ctx != null and ctx.lunge else battle._movement.standing(source, shift)
	var dir: int = ctx.direction if ctx != null and ctx.direction >= 0 else HexCoord.direction_between(origin, from)
	var credit: int = source.id if source != null else -1
	return battle._movement.predict_push(target, from, dir, n, shift, PathForecast.Source.CARD, credit)


func _knockdown(battle: Battle, e: EffectData, target: Unit, moved: int, credit: int) -> void:
	if e.knockdown_min_hexes > 0 and moved >= e.knockdown_min_hexes and target.alive and not target.canal_born:
		for it: Intent in battle.live_intents_of(target):
			battle.intents.erase(it)
			battle._emit(battle.T.TELEGRAPH_CANCELLED, credit, target.id, it.uid, &"knocked down")
		battle._intents.runner.break_routine(target, "broken")
