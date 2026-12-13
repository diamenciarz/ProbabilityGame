class_name DoubleOrNothingEffect
extends EffectHandler
## EffectData.Kind.DOUBLE_OR_NOTHING.

func kind() -> EffectData.Kind:
	return EffectData.Kind.DOUBLE_OR_NOTHING

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	if target.hero == null:
		return
	var heads: bool = false
	for k: int in 1 + (ctx.tosses if ctx != null else 0):
		if battle.rng.range_int(0, 1) == 1:
			heads = true
	battle._emit(battle.T.COIN_TOSSED, battle.credit_of(source), target.id, 1 if heads else 0)
	var gained: int = 0
	for f: Face in target.hero.tray.duplicate():
		if f.kind != Face.Kind.PIPS:
			continue
		if heads:
			var np: int = mini(f.pips * 2, 6)
			gained += np - f.pips
			f.pips = np
			battle._emit(battle.T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))
		else:
			f.pips = f.pips / 2
			if f.pips <= 0:
				target.hero.tray.erase(f)
				battle._dice._note_face_left(target, f)
				battle._emit(battle.T.FACE_DISCARDED, target.id, -1, f.uid, &"halved")
			else:
				battle._emit(battle.T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))
	if heads and gained > 0 and source != null:
		battle._effects._collect_debt(source, gained, e.radius)
	elif not heads and e.value > 0 and source != null:
		battle._deal_damage(null, source, e.value, -1, false, &"recoil")
