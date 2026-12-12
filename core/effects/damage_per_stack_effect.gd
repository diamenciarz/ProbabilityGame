class_name DamagePerStackEffect
extends EffectHandler
## EffectData.Kind.DAMAGE_PER_STACK.

func kind() -> EffectData.Kind:
	return EffectData.Kind.DAMAGE_PER_STACK

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	battle._deal_damage(source, target, battle._effects._scaled(ctx, maxi(target.stacks(e.status), e.amount)), credit, false, &"effect")
