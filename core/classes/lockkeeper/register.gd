extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(FloodEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(SwimMove.new())
