extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(DoubleOrNothingEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(LeapMove.new())
