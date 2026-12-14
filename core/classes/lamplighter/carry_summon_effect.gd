class_name CarrySummonEffect
extends EffectHandler
## EffectData.Kind.CARRY_SUMMON (Carry the Flame): the play's anchor object
## (ctx.anchor_id) is lifted and planted on the target hex (ctx.hex). It keeps
## its HP and Bells. As it lands, each adjacent monster takes `amount` damage
## and is hit with `element`; the object heals the play's summon HP bonus,
## up to `value` HP.

func kind() -> EffectData.Kind:
	return EffectData.Kind.CARRY_SUMMON


func apply(battle: Battle, e: EffectData, source: Unit, _target: Unit, ctx: Battle.PlayContext) -> void:
	if ctx == null or source == null:
		return
	var obj: Unit = battle.unit(ctx.anchor_id)
	if obj == null or not obj.alive or battle.board.unit_at(ctx.hex) != null:
		return
	battle._movement._move(obj, ctx.hex)
	if ctx.summon_hp_bonus > 0:
		var cap: int = maxi(e.value, obj.max_hp)
		var before: int = obj.hp
		obj.hp = mini(obj.hp + ctx.summon_hp_bonus, cap)
		obj.max_hp = maxi(obj.max_hp, obj.hp)
		if obj.hp > before:
			battle._emit(battle.T.HEAL, source.id, obj.id, obj.hp - before)
	for i: int in 6:
		var m: Unit = battle.board.unit_at(obj.hex + HexCoord.DIRECTIONS[i])
		if m == null or m.team == source.team or not m.on_board():
			continue
		if e.amount > 0:
			battle._deal_damage(source, m, e.amount, source.id, true, &"effect")
		if e.element != &"" and m.on_board():
			battle._effects._apply_element(source, m, e.element, 1)
