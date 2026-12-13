class_name FuseTelegraph
extends RefCounted
## What the board draws for one live Fuse. Built fresh each query, so the
## countdown and the area match the board at that tick.
##
## `player_slot` is 1 to 6. `colour` is that slot's tint from the Fuse
## telegraph theme (the same colours `AssetLookup.fuse_colour` returns).

const THEME_PATH: String = "res://assets/ui/theme/fuse_telegraph_theme.tres"
const THEME_TYPE: StringName = &"FuseTelegraph"

var fuse_id: int = 0
var caster_id: int = -1
var card_id: StringName = &""
## 1 to 6, from the caster's player id (HeroSetup ids start at 0).
var player_slot: int = 1
var colour: Color = Color.WHITE
## Ticks until the next thing this Fuse still has to do.
var countdown_ticks: int = 0
## Ticks from the lighting to that moment.
var duration_ticks: int = 1
var hexes: Array[Vector2i] = []
var anchor: CardData.FuseAnchor = CardData.FuseAnchor.SET
## True in the final `fuse_socket_close_seconds`.
var pulsing: bool = false
var sealed: bool = false


static func colour_for_slot(slot: int) -> Color:
	var theme: Theme = load(THEME_PATH) as Theme
	var key := StringName("player_%d" % clampi(slot, 1, 6))
	if theme == null or not theme.has_color(key, THEME_TYPE):
		return Color.WHITE
	return theme.get_color(key, THEME_TYPE)
