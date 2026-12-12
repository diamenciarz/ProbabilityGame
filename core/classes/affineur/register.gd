extends RefCounted

static func register_effects() -> void:
	pass

static func register_moves() -> void:
	MoveRegistry.register(RideMove.new())
