class_name RemoveStatusEffect
extends EffectHandler
## EffectData.Kind.REMOVE_STATUS.

func kind() -> EffectData.Kind:
	return EffectData.Kind.REMOVE_STATUS

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if e.status == &"":
		for id: StringName in target.statuses.keys():
			battle._effects._remove_status(target, id)
	else:
		battle._effects._remove_status(target, e.status)
