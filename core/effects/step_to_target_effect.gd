class_name StepToTargetEffect
extends EffectHandler
## EffectData.Kind.STEP_TO_TARGET.

func kind() -> EffectData.Kind:
	return EffectData.Kind.STEP_TO_TARGET

func apply(_battle: Battle, _e: EffectData, _source: Unit, _target: Unit, _ctx: Battle.PlayContext) -> void:
	pass
