class_name FightPalette
extends RefCounted
## Colours the fight view draws with when it has no art (art-audio-guide.md,
## palette and signal colours). Telegraph colours follow the player's
## accessibility settings when set.

const INK: Color = Color("#0E1420")
const SLATE: Color = Color("#2A3140")
const CANAL: Color = Color("#12343B")
const BRASS: Color = Color("#B08D46")
const LAMP: Color = Color("#D9B98A")
const BONE: Color = Color("#E6E0D2")
const DIM: Color = Color("#8F897C")
const PLUM: Color = Color("#4A3A6B")
const BILE: Color = Color("#4F8A3A")
const HOSTILE: Color = Color("#E5484D")
const AIMED: Color = Color("#FC6E0A")
const MARKED: Color = Color("#A861F2")
const SIGNAL: Color = Color("#42B6CB")
const HEAL: Color = Color("#5BE99B")
const WARD: Color = Color("#A4E0F5")
const PLAYER_RINGS: Array[Color] = [Color("#FBFFCE"), Color("#BAE810"), Color("#A4E0F5"), Color("#3E8AA8"), Color("#CFA780"), Color("#A4596F")]
const ELEMENTS: Dictionary[StringName, Color] = {
	&"brine": Color("#5BE99B"), &"cheese": Color("#F6E329"), &"milk": Color("#FAF6E9"),
	&"steam": Color("#BEC6CB"), &"ink": Color("#28309A"), &"rust": Color("#7E3315"),
	&"gaslight": Color("#F8AF3E"), &"ferment": Color("#677327"),
}

static var aimed: Color = AIMED
static var marked: Color = MARKED


static func apply_settings(settings: GameSettings) -> void:
	if settings == null:
		return
	aimed = Color.html(settings.get_string("accessibility", "aimed_colour"))
	marked = Color.html(settings.get_string("accessibility", "marked_colour"))


static func element(id: StringName) -> Color:
	return ELEMENTS.get(id, BONE)


## Corners of a pointy-top hex of `size` (centre to corner) around `c`.
static func hex_points(c: Vector2, size: float = HexCoord.HEX_SIZE) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in 6:
		var a: float = deg_to_rad(60.0 * float(i) - 30.0)
		pts.append(c + Vector2(cos(a), sin(a)) * size)
	return pts


static func hex_center(h: Vector2i) -> Vector2:
	return HexCoord.from_vector(h).to_pixel()
