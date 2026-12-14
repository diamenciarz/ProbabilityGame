class_name TurnToMeEffect
extends EffectHandler
## EffectData.Kind.TURN_INTENTS_TO_SOURCE (Shift Whistle): each live aimed
## intent of the target that does not cover the caster turns, 60 degrees at
## a time about its monster, the shortest way that makes it cover the
## caster (clockwise first on a tie). An intent no turn brings onto the
## caster does not move. Marked intents never move.

func kind() -> EffectData.Kind:
	return EffectData.Kind.TURN_INTENTS_TO_SOURCE

func apply(battle: Battle, _e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if source == null or not source.on_board() or target == source:
		return
	for it: Intent in battle.live_intents_of(target):
		if it.data.anchor != IntentData.Anchor.AIMED or it.canal:
			continue
		var f: int = turn_for(battle, it, source)
		if f < 0 or f == it.facing:
			continue
		it.facing = f
		it.strike_facings.clear()
		var ev: BattleEvent = battle._emit(battle.T.TELEGRAPH_ROTATED, source.id, target.id, it.uid)
		ev.hexes = battle.intent_hexes(it)


## The facing that makes `it` cover `who` in the fewest 60 degree steps,
## `it.facing` if it already does, or -1 if no facing does. Pure.
static func turn_for(battle: Battle, it: Intent, who: Unit) -> int:
	var keep: int = it.facing
	var keep_strikes: Array[int] = it.strike_facings.duplicate()
	var best: int = -1
	if battle.intent_hexes(it).has(who.hex):
		return keep
	it.strike_facings.clear()
	for k: int in [1, -1, 2, -2, 3]:
		it.facing = posmod(keep + k, 6)
		if battle.intent_hexes(it).has(who.hex):
			best = it.facing
			break
	it.facing = keep
	it.strike_facings = keep_strikes
	return best
