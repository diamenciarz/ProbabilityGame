class_name HastenEffect
extends EffectHandler
## EffectData.Kind.HASTEN.

func kind() -> EffectData.Kind:
	return EffectData.Kind.HASTEN

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero != null:
		var cut: int = roundi(float(e.amount * battle.rules.tick_rate) / 10.0)
		if e.group == &"hand" or e.group == &"hand_locked":
			for i: int in target.hero.hand.clocks.size():
				if e.group == &"hand_locked" and target.hero.hand.clocks[i].is_ready():
					continue
				if target.hero.hand.clocks[i].cut_ticks(cut, battle.tick):
					battle._emit(battle.T.COOLDOWN_READY, target.id, -1, i, target.hero.hand.clocks[i].id)
					battle._cards._fill_slot(target, i)
		elif target.hero.group(e.group).cut_ticks(cut, battle.tick):
			battle._emit(battle.T.COOLDOWN_READY, target.id, -1, 0, e.group)
