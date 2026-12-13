class_name AddWardFaceEffect
extends EffectHandler
## EffectData.Kind.ADD_WARD_FACE. Salt Pouch applies this on an Answer.

func kind() -> EffectData.Kind:
	return EffectData.Kind.ADD_WARD_FACE


func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero == null or e.amount <= 0:
		return
	var left: int = e.amount
	while left > 0:
		left -= 1
		var f := Face.new()
		f.kind = Face.Kind.WARD
		battle._dice._add_face(target, f)
