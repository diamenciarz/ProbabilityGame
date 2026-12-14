class_name ApplyStatusEffect
extends EffectHandler
## EffectData.Kind.APPLY_STATUS.

func kind() -> EffectData.Kind:
	return EffectData.Kind.APPLY_STATUS

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	battle._apply_status(target, battle.rules.status(e.status), e.stacks_for(source), source, e.value if e.value > 0 else -1)
