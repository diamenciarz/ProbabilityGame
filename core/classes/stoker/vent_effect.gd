class_name VentEffect
extends EffectHandler
## EffectData.Kind.VENT.

func kind() -> EffectData.Kind:
	return EffectData.Kind.VENT

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	battle._vent(target, e.amount, e.status, credit)
