class_name PullEffect
extends EffectHandler
## EffectData.Kind.PULL.

func kind() -> EffectData.Kind:
	return EffectData.Kind.PULL

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	battle._movement._pull(target, source, e.amount)
