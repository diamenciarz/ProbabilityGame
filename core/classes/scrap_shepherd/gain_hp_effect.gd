class_name GainHpEffect
extends EffectHandler
## EffectData.Kind.GAIN_HP (Bellwether's and Brine Wash's [W]): max HP and HP both rise.

func kind() -> EffectData.Kind:
	return EffectData.Kind.GAIN_HP

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if e.amount <= 0 or not target.on_board():
		return
	target.max_hp += e.amount
	target.hp += e.amount
	battle._emit(battle.T.HEAL, source.id if source != null else -1, target.id, e.amount)
