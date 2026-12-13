class_name RindEffect
extends EffectHandler
## EffectData.Kind.RIND.

func kind() -> EffectData.Kind:
	return EffectData.Kind.RIND

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var n: int = e.amount + (ctx.main_bonus(EffectData.Kind.RIND) if ctx != null else 0)
	battle._damage._gain_rind(target, n)
