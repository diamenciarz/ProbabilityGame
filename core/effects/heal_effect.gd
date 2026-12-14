class_name HealEffect
extends EffectHandler
## EffectData.Kind.HEAL.

func kind() -> EffectData.Kind:
	return EffectData.Kind.HEAL

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var amount: int = e.amount
	if e.status != &"" and target.has_status(e.status):
		amount += e.value
	battle._damage._heal(target, amount, source)
