class_name FloodEffect
extends EffectHandler
## EffectData.Kind.FLOOD.

func kind() -> EffectData.Kind:
	return EffectData.Kind.FLOOD

func apply(battle: Battle, e: EffectData, source: Unit, _target: Unit, ctx: Battle.PlayContext) -> void:
	if ctx != null:
		battle._movement._flood(source, ctx.hex, e.amount + ctx.area_bonus, e.value + ctx.bells_bonus)
