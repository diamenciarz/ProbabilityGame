class_name DamagePerStackEffect
extends EffectHandler
## EffectData.Kind.DAMAGE_PER_STACK: the stacks of `status` (at least
## `amount`) as damage. The status is removed before the hit lands, so a
## unit the hit kills does not also burst those stacks on death.

func kind() -> EffectData.Kind:
	return EffectData.Kind.DAMAGE_PER_STACK

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	var dmg: int = maxi(target.stacks(e.status), e.amount)
	if e.status == &"":
		for id: StringName in target.statuses.keys():
			battle._effects._remove_status(target, id)
	else:
		battle._effects._remove_status(target, e.status)
	battle._deal_damage(source, target, dmg, credit, false, &"effect")
