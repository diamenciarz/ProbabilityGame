class_name EarlyBellEffect
extends EffectHandler
## EffectData.Kind.EARLY_BELL.

func kind() -> EffectData.Kind:
	return EffectData.Kind.EARLY_BELL

func apply(battle: Battle, e: EffectData, source: Unit, _target: Unit, _ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	var at: int = battle.tick + roundi(float(e.amount) * float(battle.rules.tick_rate) / 10.0)
	if at < battle.next_bell_tick:
		battle.next_bell_tick = at
		if battle.half_bell_tick > at:
			battle.half_bell_tick = -1
		battle._emit(battle.T.BELL_MOVED, credit, -1, at)
