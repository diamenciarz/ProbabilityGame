class_name CancelNextIntentEffect
extends EffectHandler
## EffectData.Kind.CANCEL_NEXT_INTENT.

func kind() -> EffectData.Kind:
	return EffectData.Kind.CANCEL_NEXT_INTENT

func apply(battle: Battle, _e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	var its: Array[Intent] = battle.live_intents_of(target)
	if not its.is_empty():
		its.sort_custom(func(a: Intent, b: Intent) -> bool: return a.due_bell < b.due_bell)
		battle.intents.erase(its[0])
		battle._emit(battle.T.TELEGRAPH_CANCELLED, credit, target.id, its[0].uid, &"cancelled")
		target.enrage = 0
		battle._intents.runner.break_routine(target, "broken")
