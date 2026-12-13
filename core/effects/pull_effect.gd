class_name PullEffect
extends EffectHandler
## EffectData.Kind.PULL.

func kind() -> EffectData.Kind:
	return EffectData.Kind.PULL

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	battle._movement._pull(target, source, e.amount)


func forecast(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext, shift: PathForecast.Shift = null) -> PathForecast:
	if source == null or target == null or e.amount <= 0:
		return null
	var use_aim: bool = _ctx != null and _ctx.lunge
	var aim: Vector2i = _ctx.lunge_to if use_aim else Vector2i.ZERO
	var f: PathForecast = battle.predict_pull(target, source, e.amount, shift, PathForecast.Source.CARD, aim, use_aim)
	return null if f.empty() else f
