class_name EarlyBellEffect
extends EffectHandler
## EffectData.Kind.EARLY_BELL: the next Bell rings `amount` tenths of a
## second sooner (never sooner than `value` tenths from now, or 0.5 s when
## `value` is 0), and it is a Loud Bell (core rules 2.2, rules Loud Bell).

func kind() -> EffectData.Kind:
	return EffectData.Kind.EARLY_BELL

func apply(battle: Battle, e: EffectData, source: Unit, _target: Unit, _ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	var floor_tenths: int = e.value if e.value > 0 else 5
	var soonest: int = battle.tick + roundi(float(floor_tenths) * float(battle.rules.tick_rate) / 10.0)
	var at: int = maxi(battle.next_bell_tick - roundi(float(e.amount) * float(battle.rules.tick_rate) / 10.0), soonest)
	battle._intents.loud_bell = true
	if at < battle.next_bell_tick:
		battle.next_bell_tick = at
		if battle.half_bell_tick > at:
			battle.half_bell_tick = -1
		battle._emit(battle.T.BELL_MOVED, credit, -1, at)
