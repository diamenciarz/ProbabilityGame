class_name ExtendStatusEffect
extends EffectHandler
## EffectData.Kind.EXTEND_STATUS.

func kind() -> EffectData.Kind:
	return EffectData.Kind.EXTEND_STATUS

func apply(_battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.statuses.has(e.status):
		target.statuses[e.status].bells_left += e.amount
