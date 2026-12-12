class_name DamageFromGaugeEffect
extends EffectHandler
## EffectData.Kind.DAMAGE_FROM_GAUGE.

func kind() -> EffectData.Kind:
	return EffectData.Kind.DAMAGE_FROM_GAUGE

func apply(battle: Battle, _e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	if source != null and source.hero != null:
		battle._deal_damage(source, target, battle._effects._scaled(ctx, source.hero.gauge), credit, false, &"effect")
