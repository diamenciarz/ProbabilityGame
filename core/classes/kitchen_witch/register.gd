extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(ButterEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(GlideMove.new())
