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
	# Heads: every Force face gains 1 Force (max 3), paid out as 2 damage per
	# Force gained. Tails: every face with 2 or more Force loses 1.
	var gained: int = 0
	for f: Face in target.hero.tray:
		var n: int = f.force()
		if n <= 0:
			continue
		if heads and n < 3:
			f.symbols[Face.FORCE] = n + 1
			gained += 1
		elif not heads and n >= 2:
			f.symbols[Face.FORCE] = n - 1
		else:
			continue
		battle._emit(battle.T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))
	if heads and gained > 0 and source != null:
		battle._effects._collect_debt(source, gained * 2, e.radius)
	elif not heads and e.value > 0 and source != null:
		battle._deal_damage(null, source, e.value, -1, false, &"recoil")
