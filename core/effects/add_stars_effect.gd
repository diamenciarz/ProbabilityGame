class_name AddStarsEffect
extends EffectHandler
## EffectData.Kind.ADD_STARS.

func kind() -> EffectData.Kind:
	return EffectData.Kind.ADD_STARS

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	battle._dice._add_stars(target, e.amount)
