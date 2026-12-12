class_name HealEffect
extends EffectHandler
## EffectData.Kind.HEAL.

func kind() -> EffectData.Kind:
	return EffectData.Kind.HEAL

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	battle._damage._heal(target, battle._effects._scaled(ctx, e.amount), source)
