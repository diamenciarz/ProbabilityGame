class_name DamageEffect
extends EffectHandler
## EffectData.Kind.DAMAGE.

func kind() -> EffectData.Kind:
	return EffectData.Kind.DAMAGE

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	var base: int = ctx.sink_pay if ctx != null and ctx.sink_pay >= 0 else e.amount
	var amount: int = base + battle._effects._bright_bonus(source, e)
	battle._deal_damage(source, target, battle._effects._scaled(ctx, amount), credit, false, &"effect")
