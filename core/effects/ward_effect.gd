class_name WardEffect
extends EffectHandler
## EffectData.Kind.WARD.

func kind() -> EffectData.Kind:
	return EffectData.Kind.WARD

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	battle._damage._gain_ward(target, e.amount)
