extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(BurstProvingEffect.new())
	EffectRegistry.register(GaugeAddEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(SinkMove.new())
