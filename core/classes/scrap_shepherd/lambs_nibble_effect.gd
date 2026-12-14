class_name LambsNibbleEffect
extends EffectHandler
## EffectData.Kind.LAMBS_NIBBLE (Shear): every lamb of the actor beside the
## target nibbles it now, with the same numbers as its nibble at a Bell.

func kind() -> EffectData.Kind:
	return EffectData.Kind.LAMBS_NIBBLE

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	for i: int in 6:
		if not target.on_board():
			return
		var v: Unit = battle.board.unit_at(target.hex + HexCoord.DIRECTIONS[i])
		if v == null or not v.alive or v.kind != Unit.Kind.SUMMON or v.owner_id != source.id or v.summon == null or v.summon.id != e.summon_id or v.summon.intent == null:
			continue
		var data: IntentData = v.summon.intent
		var flock: StatusData = battle._movement._flock(v)
		var dmg: int = flock.flock_damage if flock != null and flock.flock_damage > 0 else data.damage
		var st: int = flock.flock_status_stacks if flock != null and flock.flock_status_stacks > 0 else data.status_stacks
		st = maxi(st, v.nibble_stacks)
		battle._deal_damage(v, target, dmg, source.id, false, data.id)
		if data.status != &"" and target.on_board():
			battle._apply_status(target, battle.rules.status(data.status), st, source)
