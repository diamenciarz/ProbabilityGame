class_name RindEffect
extends EffectHandler
## EffectData.Kind.RIND.

func kind() -> EffectData.Kind:
	return EffectData.Kind.RIND

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	battle._damage._gain_rind(target, e.amount)
