extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(RollWheelsEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(RideMove.new())
