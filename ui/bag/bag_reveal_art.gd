class_name BagRevealArt
extends RefCounted
## The art and sound of a bag's rarity class (art guide 24.7), reached through
## the art registry accessors `rarity_tag`, `rarity_drawstring`, `rarity_glow`,
## `bag_reveal_vfx` and `bag_reveal_sting` of `AssetLookup`, each taking the
## rarity id. Whenever an accessor is missing or a file is missing, a lookup gives null and the reveal draws plain shapes and stays
## silent. Nothing here depends on the accessors being present.

## The object whose methods are asked. Null means `AssetLookup`. A test points
## it at a stand-in.
static var source: Object = null


static func _src() -> Object:
	if source != null:
		return source
	return load("res://ui/fight/asset_lookup.gd") as GDScript


static func _ask(method: StringName, rarity: StringName) -> Variant:
	var s: Object = _src()
	if s == null or not s.has_method(method):
		return null
	return s.call(method, rarity)


## The tag texture of a class, or null.
static func tag(rarity: StringName) -> Texture2D:
	return _ask(&"rarity_tag", rarity) as Texture2D


## The drawstring texture of a class, or null.
static func drawstring(rarity: StringName) -> Texture2D:
	return _ask(&"rarity_drawstring", rarity) as Texture2D


## The tag's glow layer (Aetherbound and Eldritch only), or null.
static func glow(rarity: StringName) -> Texture2D:
	return _ask(&"rarity_glow", rarity) as Texture2D


## The reveal flash, as a scene, or null.
static func vfx(rarity: StringName) -> PackedScene:
	return _ask(&"bag_reveal_vfx", rarity) as PackedScene


## The reveal sting, or null for silence.
static func sting(rarity: StringName) -> AudioStream:
	return _ask(&"bag_reveal_sting", rarity) as AudioStream
