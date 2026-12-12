class_name GaugeSetEffect
extends EffectHandler
## EffectData.Kind.GAUGE_SET.

func kind() -> EffectData.Kind:
	return EffectData.Kind.GAUGE_SET

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero != null and target.hero.class_data.gauge != null:
		target.hero.gauge = e.amount
		battle._emit(battle.T.GAUGE_CHANGED, target.id, -1, e.amount, target.hero.class_data.gauge.id)
