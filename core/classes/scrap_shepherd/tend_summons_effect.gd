class_name TendSummonsEffect
extends EffectHandler
## EffectData.Kind.TEND_SUMMONS (Spare Parts): the actor's summons nearby
## heal and gain Bells.

func kind() -> EffectData.Kind:
	return EffectData.Kind.TEND_SUMMONS

func apply(battle: Battle, e: EffectData, source: Unit, _target: Unit, _ctx: Battle.PlayContext) -> void:
	for v: Unit in battle._movement._own_summons(source, e.summon_id, e.radius):
		if e.amount > 0:
			battle._damage._heal(v, e.amount, source)
		if e.value > 0 and v.bells_left > 0:
			v.bells_left += e.value
