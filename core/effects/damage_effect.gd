class_name DamageEffect
extends EffectHandler
## EffectData.Kind.DAMAGE.

func kind() -> EffectData.Kind:
	return EffectData.Kind.DAMAGE

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	var amount: int = e.amount + battle._effects._star_bonus(source, e)
	battle._deal_damage(source, target, battle._effects._scaled(ctx, amount), credit, false, &"effect")
