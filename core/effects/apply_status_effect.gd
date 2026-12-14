class_name ApplyStatusEffect
extends EffectHandler
## EffectData.Kind.APPLY_STATUS.

func kind() -> EffectData.Kind:
	return EffectData.Kind.APPLY_STATUS

## `value` above 0 sets the status's Bells; a socket's bonus_bells adds to them (Rennet's [S]).
func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var bells: int = -1
	if e.value > 0:
		bells = e.value + (ctx.bells_bonus if ctx != null else 0)
	battle._apply_status(target, battle.rules.status(e.status), e.stacks_for(source), source, bells)
