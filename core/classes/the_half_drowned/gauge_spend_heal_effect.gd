class_name GaugeSpendHealEffect
extends EffectHandler
## EffectData.Kind.GAUGE_SPEND_HEAL (Cough Up Brine): the target loses up to
## `amount` gauge and heals `value` per point lost.

func kind() -> EffectData.Kind:
	return EffectData.Kind.GAUGE_SPEND_HEAL


func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero == null or target.hero.class_data.gauge == null:
		return
	var h: HeroState = target.hero
	var spent: int = mini(maxi(e.amount, 0), h.gauge)
	if spent <= 0:
		return
	h.gauge -= spent
	battle._emit(battle.T.GAUGE_CHANGED, target.id, -1, h.gauge, h.class_data.gauge.id)
	battle._damage._heal(target, spent * e.value, source)
