class_name AdjacentMonstersStatusEffect
extends EffectHandler
## EffectData.Kind.ADJACENT_MONSTERS_STATUS.

func kind() -> EffectData.Kind:
	return EffectData.Kind.ADJACENT_MONSTERS_STATUS

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	for i: int in 6:
		var v: Unit = battle.board.unit_at(target.hex + HexCoord.DIRECTIONS[i])
		if v != null and v.team == Unit.Team.MONSTERS:
			battle._apply_status(v, battle.rules.status(e.status), 1, source)
