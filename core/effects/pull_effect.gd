class_name PullEffect
extends EffectHandler
## EffectData.Kind.PULL.

func kind() -> EffectData.Kind:
	return EffectData.Kind.PULL

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var n: int = e.amount + (ctx.main_bonus(EffectData.Kind.PULL) if ctx != null else 0)
	battle._movement._pull(target, source, n)


func forecast(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext, shift: PathForecast.Shift = null) -> PathForecast:
	var n: int = e.amount + (_ctx.main_bonus(EffectData.Kind.PULL) if _ctx != null else 0)
	if source == null or target == null or n <= 0:
		return null
	var use_aim: bool = _ctx != null and _ctx.lunge
	var aim: Vector2i = _ctx.lunge_to if use_aim else Vector2i.ZERO
	var f: PathForecast = battle.predict_pull(target, source, n, shift, PathForecast.Source.CARD, aim, use_aim)
	return null if f.empty() else f
