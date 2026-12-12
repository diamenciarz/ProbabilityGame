class_name BurstProvingEffect
extends EffectHandler
## EffectData.Kind.BURST_PROVING.

func kind() -> EffectData.Kind:
	return EffectData.Kind.BURST_PROVING

func apply(battle: Battle, _e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	for inst: StatusInstance in target.statuses.values():
		if inst.data.burst_on_death:
			var st: int = inst.stacks
			var id: StringName = inst.data.id
			battle._effects._remove_status(target, id)
			battle._damage._burst(target, st, credit)
			break
