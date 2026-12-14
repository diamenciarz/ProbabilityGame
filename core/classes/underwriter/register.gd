extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(DoubleOrNothingEffect.new())
	EffectRegistry.register(CollectEffect.new())
	EffectRegistry.register(AddForceFaceEffect.new())
	EffectRegistry.register(CollateralEffect.new())
	EffectRegistry.register(WardToCoveredEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(LeapMove.new())
