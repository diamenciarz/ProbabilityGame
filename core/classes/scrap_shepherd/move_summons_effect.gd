class_name MoveSummonsEffect
extends EffectHandler
## EffectData.Kind.MOVE_SUMMONS.

func kind() -> EffectData.Kind:
	return EffectData.Kind.MOVE_SUMMONS

func apply(battle: Battle, e: EffectData, source: Unit, _target: Unit, ctx: Battle.PlayContext) -> void:
	battle._movement._move_summons(source, ctx.direction if ctx != null and ctx.direction >= 0 else 0, e.amount + (ctx.push_bonus if ctx != null else 0), e.value)
