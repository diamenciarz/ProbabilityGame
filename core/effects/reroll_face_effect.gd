class_name RerollFaceEffect
extends EffectHandler
## EffectData.Kind.REROLL_FACE.

func kind() -> EffectData.Kind:
	return EffectData.Kind.REROLL_FACE

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero == null:
		return
	var pool: Array[Face] = []
	for f: Face in target.hero.tray:
		if f.die != null:
			pool.append(f)
	pool.sort_custom(func(a: Face, b: Face) -> bool:
		return a.uid < b.uid if a.worth() == b.worth() else a.worth() < b.worth())
	for i: int in mini(maxi(e.amount, 1), pool.size()):
		var f: Face = pool[i]
		var nf: Face = Face.from_token(f.die.faces[f.die.roll_index(battle.rng)], f.die_element)
		f.copy_from(nf)
		battle._emit(battle.T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))
