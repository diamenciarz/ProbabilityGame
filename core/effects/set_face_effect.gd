class_name SetFaceEffect
extends EffectHandler
## EffectData.Kind.SET_FACE (core rules 5.7): turn a face into any face of the
## die it came from, except a Blank. The sim turns the least worth faces into
## their die's best face.

func kind() -> EffectData.Kind:
	return EffectData.Kind.SET_FACE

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
		var best: Face = SetFaceEffect.best_face(f.die)
		if best == null or best.worth() <= f.worth():
			continue
		f.copy_from(best)
		battle._emit(battle.T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))


## The die's face with the highest symbol price; never a Blank. Null if all are Blank.
static func best_face(die: DiceData) -> Face:
	var best: Face = null
	for i: int in die.faces.size():
		var f: Face = die.make_face(i)
		if f.is_blank():
			continue
		if best == null or f.worth() > best.worth():
			best = f
	return best
