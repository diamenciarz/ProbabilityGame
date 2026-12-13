class_name GiftFaceEffect
extends EffectHandler
## EffectData.Kind.GIFT_FACE.

func kind() -> EffectData.Kind:
	return EffectData.Kind.GIFT_FACE

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if source == null or source.hero == null or target.hero == null or source == target:
		return
	var pool: Array[Face] = source.hero.tray.duplicate()
	pool.sort_custom(func(a: Face, b: Face) -> bool:
		return a.uid < b.uid if a.worth() == b.worth() else a.worth() > b.worth())
	for i: int in mini(maxi(e.amount, 1), pool.size()):
		var f: Face = pool[i]
		source.hero.tray.erase(f)
		battle._dice._note_face_left(source, f)
		f.source_group = &""
		var expires: int = f.expires_tick
		battle._dice._add_face(target, f)
		f.expires_tick = expires
