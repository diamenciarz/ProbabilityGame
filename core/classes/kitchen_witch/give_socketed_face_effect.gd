class_name GiveSocketedFaceEffect
extends EffectHandler
## EffectData.Kind.GIVE_SOCKETED_FACE (Second Helping): the face in the card's
## first socket goes to the target hero's Tray with one more of its first
## common symbol (`force x1` arrives as `force x2`), fresh, with a full face
## clock. A face with no common symbol arrives as it was.

func kind() -> EffectData.Kind:
	return EffectData.Kind.GIVE_SOCKETED_FACE

func apply(battle: Battle, _e: EffectData, _source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	if target.hero == null or ctx == null or ctx.fills.is_empty() or ctx.fills[0] == null:
		return
	var given: Face = Face.new()
	given.copy_from(ctx.fills[0])
	given.source_group = &""
	given.die = ctx.fills[0].die
	for sym: StringName in Face.COMMONS:
		if given.has(sym):
			given.symbols[sym] = given.count(sym) + 1
			break
	battle._dice._add_face(target, given)
