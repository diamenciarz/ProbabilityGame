class_name ApplyElementEffect
extends EffectHandler
## EffectData.Kind.APPLY_ELEMENT.

func kind() -> EffectData.Kind:
	return EffectData.Kind.APPLY_ELEMENT

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	battle._effects._apply_element(source, target, e.element, maxi(e.amount, 1))
