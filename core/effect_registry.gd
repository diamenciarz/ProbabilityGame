class_name EffectRegistry
extends RefCounted
## Kind -> handler. A new shared effect is a file in core/effects/ plus one
## line in _shared. A class effect is a file in core/classes/<class>/ plus one
## line in that class's register.gd. Battle is not edited.

static var _by_kind: Dictionary[int, EffectHandler] = {}
static var _loaded: bool = false


static func register(handler: EffectHandler) -> void:
	_by_kind[int(handler.kind())] = handler


static func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	_ensure()
	var key: int = int(e.kind)
	if _by_kind.has(key):
		_by_kind[key].apply(battle, e, source, target, ctx)


## The move `apply` would make, or null. Same handler as apply.
static func forecast(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext, shift: PathForecast.Shift = null) -> PathForecast:
	_ensure()
	var key: int = int(e.kind)
	if _by_kind.has(key):
		return _by_kind[key].forecast(battle, e, source, target, ctx, shift)
	return null


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	for handler: EffectHandler in _shared():
		register(handler)
	ClassHandlers.register_effects()


static func _shared() -> Array[EffectHandler]:
	var out: Array[EffectHandler] = []
	out.append(DamageEffect.new())
	out.append(HealEffect.new())
	out.append(WardEffect.new())
	out.append(RindEffect.new())
	out.append(PushEffect.new())
	out.append(PullEffect.new())
	out.append(ApplyElementEffect.new())
	out.append(ApplyStatusEffect.new())
	out.append(ExtendStatusEffect.new())
	out.append(RemoveStatusEffect.new())
	out.append(CancelNextIntentEffect.new())
	out.append(DamagePerStackEffect.new())
	out.append(RotateIntentsEffect.new())
	out.append(AdjacentMonstersStatusEffect.new())
	out.append(TerrainEffect.new())
	out.append(AddStarsEffect.new())
	out.append(AddWardFaceEffect.new())
	out.append(HastenEffect.new())
	out.append(RerollFaceEffect.new())
	out.append(FlipFaceEffect.new())
	out.append(SetFaceEffect.new())
	out.append(AttuneFaceEffect.new())
	out.append(GiftFaceEffect.new())
	out.append(AddDieEffect.new())
	out.append(LoadDieEffect.new())
	out.append(StepToTargetEffect.new())
	out.append(SwapWithPlayerEffect.new())
	return out
