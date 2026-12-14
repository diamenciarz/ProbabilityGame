class_name BleedGaugeEffect
extends EffectHandler
## EffectData.Kind.BLEED_GAUGE (Bleed the Line): the caster loses up to
## `amount` gauge and the target hero gains `value` Ward per point lost.

func kind() -> EffectData.Kind:
	return EffectData.Kind.BLEED_GAUGE

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if source == null or source.hero == null or source.hero.class_data.gauge == null:
		return
	var lost: int = mini(source.hero.gauge, maxi(e.amount, 0))
	if lost <= 0:
		return
	source.hero.gauge -= lost
	battle._emit(battle.T.GAUGE_CHANGED, source.id, -1, source.hero.gauge, source.hero.class_data.gauge.id)
	if target.on_board():
		battle._damage._gain_ward(target, lost * e.value)
