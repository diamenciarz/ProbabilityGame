class_name WardEffect
extends EffectHandler
## EffectData.Kind.WARD.

func kind() -> EffectData.Kind:
	return EffectData.Kind.WARD

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var n: int = e.amount + (ctx.main_bonus(EffectData.Kind.WARD) if ctx != null else 0)
	battle._damage._gain_ward(target, n)
