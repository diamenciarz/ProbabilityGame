class_name FlipFaceEffect
extends EffectHandler
## EffectData.Kind.FLIP_FACE (core rules 5.7): turn faces to their opposite.
## The sim takes the faces with the least Force first.

func kind() -> EffectData.Kind:
	return EffectData.Kind.FLIP_FACE

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero == null:
		return
	var pool: Array[Face] = target.hero.tray.duplicate()
	pool.sort_custom(func(a: Face, b: Face) -> bool:
		return a.uid < b.uid if a.force() == b.force() else a.force() < b.force())
	for i: int in mini(maxi(e.amount, 1), pool.size()):
		var f: Face = pool[i]
		FlipFaceEffect.flip(f)
		battle._emit(battle.T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))


## A face with n Force gets (lowest + highest Force on its die − n), at least 1;
## Motion becomes Ward, Ward becomes Spring, Spring becomes Motion; rares stay.
static func flip(f: Face) -> void:
	var out: Dictionary[StringName, int] = {}
	for k: StringName in f.symbols:
		var n: int = f.symbols[k]
		match k:
			Face.FORCE:
				var r: Vector2i = f.die.force_range() if f.die != null else Vector2i.ZERO
				if r.x <= 0:
					r = Vector2i(1, 3)
				out[Face.FORCE] = out.get(Face.FORCE, 0) + maxi(r.x + r.y - n, 1)
			Face.MOTION:
				out[Face.WARD] = out.get(Face.WARD, 0) + n
			Face.WARD:
				out[Face.SPRING] = out.get(Face.SPRING, 0) + n
			Face.SPRING:
				out[Face.MOTION] = out.get(Face.MOTION, 0) + n
			_:
				out[k] = out.get(k, 0) + n
	f.symbols = out
