class_name PathStyle
extends RefCounted
## Colours and textures for the push and skid overlay. Colours come from
## path_overlay_theme.tres (type PathOverlay). Textures load from that theme
## or, if it has no icon, from assets/ui/telegraphs/paths/. A missing file
## draws as a shape in the same colour.

const THEME_PATH: String = "res://assets/ui/theme/path_overlay_theme.tres"
## Set false to draw the procedural shapes (tests, and a build without the art).
static var art_enabled: bool = true

static var _theme: Theme


static func theme() -> Theme:
	if _theme == null and ResourceLoader.exists(THEME_PATH):
		_theme = load(THEME_PATH) as Theme
	return _theme


## "enemy", "player" or "ally_hit".
static func variant(f: PathForecast) -> String:
	if f.harms_hero:
		return "ally_hit"
	if f.source == PathForecast.Source.CARD:
		return "player"
	return "enemy"


static func color_of(f: PathForecast) -> Color:
	return color(StringName(variant(f)))


static func color(key: StringName) -> Color:
	var t: Theme = theme()
	if t != null and t.has_color(key, &"PathOverlay"):
		return t.get_color(key, &"PathOverlay")
	match key:
		&"player":
			return FightPalette.SIGNAL
		&"ally_hit":
			return FightPalette.HOSTILE
		&"enemy":
			return FightPalette.AIMED
		&"outline":
			return FightPalette.INK
		&"splash_water":
			return FightPalette.CANAL
		&"splash_ring":
			return FightPalette.BONE
	return FightPalette.BONE


## Theme icon `theme_name` (step_enemy, arrow_player, …), else the SVG at
## assets/ui/telegraphs/paths/<file_name>.svg. Null when neither exists.
static func icon(theme_name: StringName, file_name: String) -> Texture2D:
	if not art_enabled:
		return null
	var t: Theme = theme()
	if t != null and t.has_icon(theme_name, &"PathOverlay"):
		var tex: Texture2D = t.get_icon(theme_name, &"PathOverlay")
		if tex != null and tex.get_width() > 0:
			return tex
	return AssetLookup.telegraph("paths/" + file_name)
