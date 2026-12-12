class_name GaugeAddEffect
extends EffectHandler
## EffectData.Kind.GAUGE_ADD.

func kind() -> EffectData.Kind:
	return EffectData.Kind.GAUGE_ADD

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	battle._gain_gauge(target, e.amount)
