extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(EarlyBellEffect.new())
	EffectRegistry.register(HeroWardAreaEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(BeatMove.new())
