extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(FloodEffect.new())
	EffectRegistry.register(TowEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(SwimMove.new())
