class_name FlipFaceEffect
extends EffectHandler
## EffectData.Kind.FLIP_FACE.

func kind() -> EffectData.Kind:
	return EffectData.Kind.FLIP_FACE

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero == null:
		return
	var pool: Array[Face] = []
	for f: Face in target.hero.tray:
		if f.kind != Face.Kind.ESSENCE and f.kind != Face.Kind.STAR:
			pool.append(f)
	pool.sort_custom(func(a: Face, b: Face) -> bool:
		var ra: int = FlipFaceEffect.rank(a)
		var rb: int = FlipFaceEffect.rank(b)
		return a.uid < b.uid if ra == rb else ra < rb)
	for i: int in mini(maxi(e.amount, 1), pool.size()):
		var f: Face = pool[i]
		var was_crack: bool = f.kind == Face.Kind.CRACK
		battle._effects._flip(f)
		if was_crack and e.backlash > 0 and source != null and source.hero != null:
			battle._dice.apply_capped_backlash(source, e.backlash, e.backlash_cap_per_bell)
		if was_crack and e.value > 0 and source != null:
			battle._effects._collect_debt(source, e.value, e.radius)
		battle._emit(battle.T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))

static func rank(f: Face) -> int:
	match f.kind:
		Face.Kind.CRACK:
			return 0
		Face.Kind.PIPS:
			return f.pips
	return 100
