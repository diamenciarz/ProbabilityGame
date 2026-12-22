class_name AssetLookup
extends RefCounted
## The one place the fight looks up art and sound, by path
## (docs/art/asset-manifest.md). A missing file gives null, and the caller
## draws a shape or stays silent instead. Results are cached per path.

const HERO_FRAMES: String = "res://assets/sprites/heroes/%s/%s_frames.tres"
const ENEMY_FRAMES: String = "res://assets/sprites/enemies/%s/%s_frames.tres"
const TELEGRAPHS: String = "res://assets/ui/telegraphs/%s.svg"
const TILES: String = "res://assets/tiles/%s.svg"
const HUD: String = "res://assets/ui/hud/%s.svg"
const ICONS: String = "res://assets/ui/icons/%s.svg"
const VFX: String = "res://assets/vfx/%s.tscn"
const VFX_LABELS: String = "res://assets/vfx/%s.tres"
const SFX: String = "res://assets/sfx/%s.wav"
const STORY_PANEL: String = "res://assets/story/%s/panel_%02d.png"
## A story painting by name under assets/story (night1/intro_choir).
const STORY_ART: String = "res://assets/story/%s.png"
const CLASS_POSE: String = "res://assets/sprites/classes/%s/pose.png"
const GLOAM_CLAPPER: String = "res://assets/sprites/enemies/old_gloam/clapper.png"
const GLOAM_CLAPPER_STRIKE: String = "res://assets/sfx/bosses/old_gloam_clapper_strike.wav"
const GLOAM_CLAPPER_ICON: String = "res://assets/ui/hud/gloam_clapper_icon.svg"
const GLOAM_CLAPPER_ICON_CLAPPER: String = "res://assets/ui/hud/gloam_clapper_icon_clapper.svg"
## Hero Fuse telegraph (core rules 5.9): a Theme of type FuseTelegraph with a
## tint colour per player slot (player_1 to player_6) and every Fuse texture.
const FUSE_THEME: String = "res://assets/ui/theme/fuse_telegraph_theme.tres"
const FUSE_THEME_TYPE: StringName = &"FuseTelegraph"
## Flat table under the hand and the dice trays.
const TABLE_SURFACE: String = "res://assets/ui/hud/table_surface.svg"
## One face per die category (d2, d4, d6, d8, d10, d12) and face token.
const DICE_FACE: String = "res://assets/ui/hud/dice/%s/%s.svg"

## Story sequence id -> [art folder under assets/story, number of its first
## panel]. Panel i of a sequence (from 0) is panel_<first + i>.png.
const STORY_SEQUENCES: Dictionary[StringName, Array] = {
	&"night1_intro": ["night1", 1],
	&"night1_approach": ["night1", 6],
	&"night1_outro": ["night1", 7],
}
## Class poses are 512 x 592 with the feet here (the sprite anchor, doubled).
const POSE_FEET: Vector2 = Vector2(256, 464)
## Where panel night1/panel_05 (the bridge) stands the party: feet points in
## 1920 x 1080 panel pixels, and the scale for a pose there.
const BRIDGE_SLOTS: Array[Vector2] = [Vector2(660, 812), Vector2(880, 800), Vector2(1100, 800), Vector2(1320, 812)]
const BRIDGE_POSE_SCALE: float = 0.62
const BRIDGE_PANEL: String = "night1/panel_05"

## Sprites are drawn at half size with the feet on the hex centre.
const SPRITE_SCALE: Vector2 = Vector2(0.5, 0.5)
const SPRITE_OFFSET: Vector2 = Vector2(0, -84)
## Hex SVGs are authored at 2x.
const HEX_ART_SCALE: float = 0.5

static var _cache: Dictionary[String, Resource] = {}
static var _missing: Dictionary[String, bool] = {}
## Set to false to force every lookup to miss (tests of the shape fallback).
static var enabled: bool = true


## The Resource at `path`, or null when there is no such file.
static func find(path: String) -> Resource:
	if not enabled or _missing.has(path):
		return null
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		_missing[path] = true
		return null
	var res: Resource = load(path)
	if res == null:
		_missing[path] = true
		return null
	_cache[path] = res
	return res


static func hero_frames(class_id: StringName) -> SpriteFrames:
	return find(HERO_FRAMES % [class_id, class_id]) as SpriteFrames


static func enemy_frames(enemy_id: StringName) -> SpriteFrames:
	# The Unrung's sprites live in unrung/, not the_unrung/.
	var sprite_id: StringName = night3_sprite_id(enemy_id)
	if sprite_id == &"the_unrung":
		sprite_id = &"unrung"
	return find(ENEMY_FRAMES % [sprite_id, sprite_id]) as SpriteFrames


static func telegraph(file: String) -> Texture2D:
	return find(TELEGRAPHS % file) as Texture2D


static func tile(file: String) -> Texture2D:
	return find(TILES % file) as Texture2D


## A district's own tiles (ArenaData.district) by shared tile name: the
## Brewery Wharves use the Night 2 tiles (night2_tile), the Chancery Cut
## the Night 3 tiles (night3_tile), and the Foundry Locks the Night 4 tiles
## (night4_tile). Falls back to the shared tile.
const DISTRICT_TILES: Dictionary[StringName, Dictionary] = {
	&"brewery_wharves": {"tile_floor_cobble": &"wharf_planks", "tile_water_canal": &"wort_canal", "tile_wall": &"barrel_wall"},
	&"chancery_cut": {"tile_floor_cobble": &"exchange_floor", "tile_water_canal": &"chancery_canal", "tile_wall": &"ledger_wall"},
	&"foundry_locks": {"tile_floor_cobble": &"foundry_floor", "tile_water_canal": &"steaming_canal", "tile_wall": &"foundry_wall"},
	&"the_constant": {"tile_floor_cobble": &"tower_stone", "tile_water_canal": &"moat_canal", "tile_wall": &"bell_pillar"},
}


static func district_tile(district: StringName, file: String) -> Texture2D:
	var names: Dictionary = DISTRICT_TILES.get(district, {})
	if names.has(file):
		var own: Texture2D = null
		if district == &"brewery_wharves":
			own = night2_tile(names[file])
		elif district == &"chancery_cut":
			own = night3_tile(names[file])
		elif district == &"foundry_locks":
			own = night4_tile(names[file])
		elif district == &"the_constant":
			own = night5_tile(names[file])
		if own != null:
			return own
	return tile(file)


## The 1920 x 1080 backdrop behind a district's arenas (1x), or null.
static func district_backdrop(district: StringName) -> Texture2D:
	if district == &"brewery_wharves":
		return night2_backdrop()
	if district == &"chancery_cut":
		return night3_backdrop()
	if district == &"foundry_locks":
		return night4_backdrop()
	if district == &"the_constant":
		return night5_backdrop()
	return null


static func hud(file: String) -> Texture2D:
	return find(HUD % file) as Texture2D


static func icon(file: String) -> Texture2D:
	return find(ICONS % file) as Texture2D


# ---- Class card frames and card art (art guide section 23).

const CARD_FRAME: String = "res://assets/ui/hud/cards/frame_%s.svg"
const CARD_ART: String = "res://assets/ui/hud/cards/art/%s.png"
## Class frames are 300 x 420 (2x of the 150 x 210 card); card art is
## 512 x 360 (2x of the art window).
const CARD_FRAME_SIZE: Vector2 = Vector2(300, 420)
## Slots in class-frame pixels; scale them with the frame. The art window is a
## hole through the frame: draw the card art under it. Frames hold no text.
const CARD_SLOTS: Dictionary[StringName, Rect2] = {
	&"cost": Rect2(10, 10, 52, 52),
	&"name": Rect2(66, 16, 168, 40),
	&"cooldown": Rect2(238, 10, 52, 52),
	&"art": Rect2(22, 66, 256, 180),
	&"category": Rect2(62, 256, 216, 22),
	&"text": Rect2(26, 284, 248, 120),
}
## Category frames used when a class has no frame of its own (CardData.Group order).
const CARD_CATEGORY_FRAMES: Array[String] = ["card_frame_arts", "card_frame_rites", "card_frame_calls"]


## A class's card frame, or null (then use card_category_frame).
static func card_frame(class_id: StringName) -> Texture2D:
	return find(CARD_FRAME % class_id) as Texture2D


## The placeholder frame for a card category (0 Arts, 1 Rites, 2 Calls), or null.
static func card_category_frame(group: int) -> Texture2D:
	if group < 0 or group >= CARD_CATEGORY_FRAMES.size():
		return null
	return hud(CARD_CATEGORY_FRAMES[group])


## A card's painted illustration for the art window, or null (the window
## stays dark).
static func card_art(card_id: StringName) -> Texture2D:
	return find(CARD_ART % card_id) as Texture2D


# ---- Card play effects and key caps (art guide, "Deck card art, play effects
# and key caps"). Each is null when missing; the caller skips the effect or
# writes the key name as a Label.

## One-shot CPUParticles2D scene for a card's play, at the hero's hex; free it
## after 1 s.
const CARD_PLAY_VFX: String = "res://assets/vfx/cards/%s.tscn"
## A card's play sound, at most 0.6 s.
const CARD_PLAY_SFX: String = "res://assets/sfx/cards/%s.wav"
## Key cap icons, 72 px tall at 2x (draw at 0.5).
const KEY_CAP: String = "res://assets/ui/hud/keys/%s.svg"
## Other spellings of a key name -> its file name.
const KEY_CAP_ALIASES: Dictionary[String, String] = {
	" ": "space", "escape": "esc", "return": "enter", "kp_enter": "enter",
	"arrow_up": "up", "arrow_down": "down", "arrow_left": "left", "arrow_right": "right",
	"uparrow": "up", "downarrow": "down", "leftarrow": "left", "rightarrow": "right",
}


## The play effect scene for a card, or null.
static func card_play_vfx(card_id: StringName) -> PackedScene:
	return find(CARD_PLAY_VFX % card_id) as PackedScene


## The play sound for a card, or null (stay silent, or play sfx/card_play).
static func card_play_sound(card_id: StringName) -> AudioStream:
	return find(CARD_PLAY_SFX % card_id) as AudioStream


## The file name for a key: "Space", "Q", "1", "Esc", "Up" or an alias.
static func key_cap_name(key: String) -> String:
	var k: String = key if key == " " else key.strip_edges().to_lower().replace(" ", "_")
	return KEY_CAP_ALIASES.get(k, k)


## The key cap icon for a key (as key_cap_name takes it), or null when there
## is no file for it.
static func key_cap(key: String) -> Texture2D:
	var name: String = key_cap_name(key)
	if name.is_empty():
		return null
	return find(KEY_CAP % name) as Texture2D


# ---- Card sockets (art guide, "Card sockets"). Each is null when missing; the
# caller draws plain circles, skips the effect or stays silent.

## Socket art, 112 x 112 at 2x (draw at SOCKET_ART_SCALE): type then state.
const SOCKET: String = "res://assets/ui/hud/sockets/%s_%s.svg"
const SOCKET_RAIL: String = "res://assets/ui/hud/sockets/rail.svg"
const SOCKET_NEEDS_BADGE: String = "res://assets/ui/hud/sockets/needs.svg"
const SOCKET_FILL_VFX: String = "res://assets/vfx/sockets/socket_fill.tscn"
const SOCKET_FILL_SFX: String = "res://assets/sfx/sockets/socket_fill.wav"
const SOCKET_REJECT_SFX: String = "res://assets/sfx/sockets/socket_reject.wav"
const SOCKET_ART_SCALE: float = 0.5
## Socket types (core rules 5.5) and states, as the file names spell them.
const SOCKET_TYPES: Array[String] = ["force", "motion", "ward", "spring", "any", "rare"]
const SOCKET_STATES: Array[String] = ["empty", "valid", "invalid", "filled"]
## Where the face icon (80 x 80 at 2x) sits on a filled socket, in socket pixels.
const SOCKET_FACE_RECT: Rect2 = Rect2(16, 16, 80, 80)
## The rail is a 1x 9-slice: stretch the middle, keep these margins left and right.
const SOCKET_RAIL_MARGIN: int = 28
## Other spellings of a socket type -> its file name. "pips" and "star" are the
## SocketData.Kind names (lower case) the engine still uses; any rare symbol
## names the rare slot.
const SOCKET_TYPE_ALIASES: Dictionary[String, String] = {
	"f": "force", "pips": "force", "m": "motion", "w": "ward", "s": "spring",
	"rare_slot": "rare", "star": "rare", "hook": "rare", "fork": "rare", "poppet": "rare", "key": "rare",
}
## Other spellings of a socket state -> its file name.
const SOCKET_STATE_ALIASES: Dictionary[String, String] = {
	"hover": "valid", "lit": "valid", "target": "valid", "reject": "invalid", "full": "filled",
}


## The file name part for a socket type ("F", "[M]", "Any", "pips", "rare
## slot"), or "" when there is none.
static func socket_type_name(type: String) -> String:
	var t: String = type.strip_edges().to_lower().trim_prefix("[").trim_suffix("]").replace(" ", "_")
	t = SOCKET_TYPE_ALIASES.get(t, t)
	return t if SOCKET_TYPES.has(t) else ""


## The file name part for a socket state, or "" when there is none.
static func socket_state_name(state: String) -> String:
	var s: String = state.strip_edges().to_lower()
	s = SOCKET_STATE_ALIASES.get(s, s)
	return s if SOCKET_STATES.has(s) else ""


## A socket's art for a type and a state (empty, valid, invalid, filled), or
## null for an unknown type or state or a missing file.
static func socket(type: String, state: String) -> Texture2D:
	var t: String = socket_type_name(type)
	var s: String = socket_state_name(state)
	if t.is_empty() or s.is_empty():
		return null
	return find(SOCKET % [t, s]) as Texture2D


## The bar the selected card's sockets sit on, or null.
static func socket_rail() -> Texture2D:
	return find(SOCKET_RAIL) as Texture2D


## The badge on a socket the card needs, or null.
static func socket_needs_badge() -> Texture2D:
	return find(SOCKET_NEEDS_BADGE) as Texture2D


## One-shot effect at a socket's centre when a face goes in (about 0.4 s), or null.
static func socket_fill_vfx() -> PackedScene:
	return find(SOCKET_FILL_VFX) as PackedScene


## The click when a face goes into a socket, or null.
static func socket_fill_sfx() -> AudioStream:
	return find(SOCKET_FILL_SFX) as AudioStream


## The knock when a face fits nothing, or the card has no free socket, or null.
static func socket_reject_sfx() -> AudioStream:
	return find(SOCKET_REJECT_SFX) as AudioStream


static func vfx(file: String) -> PackedScene:
	return find(VFX % file) as PackedScene


static func label_settings(file: String) -> LabelSettings:
	return find(VFX_LABELS % file) as LabelSettings


static func sfx(file: String) -> AudioStream:
	return find(SFX % file) as AudioStream


# ---- Answer feedback (art guide, "Answer feedback"): the brass +1 pop, the
# hand-card edge glow and the chime. Each is null when missing; the caller
# draws a Label, a brass outline or stays silent.

## 320 x 224 at 2x, centred on the hit hex, drawn at 0.5.
const ANSWER_PLUS_ONE: String = "res://assets/vfx/feel/answer_plus_one.png"
## 300 x 400 at 2x, a hollow brass frame stretched over a hand card.
const ANSWER_GLOW: String = "res://assets/ui/hud/answer_glow_edge.png"
## Sound file name as sfx() takes it.
const ANSWER_CHIME: String = "feel/answer_chime"


static func answer_plus_one() -> Texture2D:
	return find(ANSWER_PLUS_ONE) as Texture2D


static func answer_glow() -> Texture2D:
	return find(ANSWER_GLOW) as Texture2D


# ---- Tabletop HUD extras (art guide section 21). The table surface and the
# landed faces are found by table_surface() and dice_face(); these add the
# dice trays, tumble frames, face icons and per-material dice sounds.

const DICE_TRAY: String = "res://assets/ui/hud/dice_tray_%s.svg"
const DICE_TRAY_FALLBACK: String = "res://assets/ui/hud/dice_tray.svg"
const DIE_LANDED: String = "res://assets/ui/hud/dice/%s/landed.png"
const DIE_TUMBLE: String = "res://assets/ui/hud/dice/%s/tumble_%d.png"
const DIE_FRAMES: String = "res://assets/ui/hud/dice/%s/frames.tres"
const FACE_ICON: String = "res://assets/ui/hud/dice/faces/%s.svg"
const DICE_SOUND: String = "res://assets/sfx/dice/%s_%s_%d.wav"
## Landed faces, tumble frames and face icons are 2x art: draw at this scale
## (tumble frames and landed bodies are 160 x 160, centre on the die).
const DIE_ART_SCALE: float = 0.5
const DIE_TUMBLE_FRAMES: int = 4
## The tumble frames are 4 at 8 fps: 0.5 s, then the landed face.
const DIE_TUMBLE_SECONDS: float = 0.5
## Variants per material and sound kind (&"tumble" or &"land").
const DICE_SOUND_VARIANTS: int = 3
## Die category (face count) -> material (art guide section 9).
const DICE_MATERIAL: Dictionary[String, StringName] = {
	"d2": &"coin",
	"d4": &"iron",
	"d6": &"brass",
	"d8": &"copper",
	"d10": &"bone",
	"d12": &"moonstone",
}
## Generic sound per kind, for a die without a material or a missing variant.
const DICE_SOUND_FALLBACK: Dictionary[StringName, String] = {&"tumble": "dice_tumble", &"land": "dice_land"}


## A dice group's tray on the table (240 x 240 at 1x, the group's sigil on
## its tag), or the plain tray, or null.
static func dice_tray(group_id: StringName) -> Texture2D:
	var own: Texture2D = find(DICE_TRAY % group_id) as Texture2D
	return own if own != null else find(DICE_TRAY_FALLBACK) as Texture2D


## Painted tumble frame `index` (0 to DIE_TUMBLE_FRAMES - 1) of a category, or null.
static func die_tumble(category: String, index: int) -> Texture2D:
	return find(DIE_TUMBLE % [category, index]) as Texture2D


## The painted landed body with an empty face window, or null.
static func die_body(category: String) -> Texture2D:
	return find(DIE_LANDED % category) as Texture2D


## SpriteFrames: "tumble" (4 frames, 8 fps, once) and "landed", or null.
static func die_frames(category: String) -> SpriteFrames:
	return find(DIE_FRAMES % category) as SpriteFrames


## Art file name for a sim face label that keeps the element: "essence:steam"
## gives "essence_steam", a bare "essence" or "x" gives "essence".
static func face_art_name(token: String) -> String:
	if token.begins_with("essence:"):
		var el: String = token.trim_prefix("essence:")
		return "essence_" + el if el != "" else "essence"
	if token.to_lower() == "x":
		return "essence"
	return token


## A face on its own (80 x 80 at 2x) for the Tray or on die_body(): the
## element's Essence icon, else the plain Essence, else null.
static func face_icon(token: String) -> Texture2D:
	var art: String = face_art_name(token)
	var tex: Texture2D = find(FACE_ICON % art) as Texture2D
	if tex == null and art.begins_with("essence_"):
		tex = find(FACE_ICON % "essence") as Texture2D
	return tex


# Symbol dice faces (art guide, "Symbol faces"; tools/art/gen_symbol_faces.py):
# one d6 face file per face, composed from one glyph per symbol.
## Symbols in the order a face file names them: commons, then rares.
const SYMBOL_ORDER: Array[String] = ["force", "motion", "ward", "spring", "hook", "fork", "poppet", "key"]


## The d6 face file name for a symbol face `{symbol id: count}`: symbols in
## SYMBOL_ORDER, each as `<id>_<count>`, joined by `+` (`force_1+hook_1`). An
## empty face or a Blank is `blank`.
static func symbol_face_file(face: Dictionary) -> String:
	if face.is_empty() or DiceData.is_blank_face(face):
		return "blank"
	var keys: Array = face.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return SYMBOL_ORDER.find(str(a)) < SYMBOL_ORDER.find(str(b)))
	var parts: PackedStringArray = PackedStringArray()
	for k: Variant in keys:
		parts.append("%s_%d" % [str(k), int(face[k])])
	return "+".join(parts)


## The landed d6 picture of a symbol face (160 x 160, like dice_face), or null
## when its file is missing.
static func symbol_face(face: Dictionary) -> Texture2D:
	return find(DICE_FACE % ["d6", symbol_face_file(face)]) as Texture2D


## A tumble or landing sound for a die category: variant 1 to
## DICE_SOUND_VARIANTS of its material (pick one at random per die), else the
## generic dice_tumble or dice_land, else null.
static func dice_sound(category: String, kind: StringName, variant: int) -> AudioStream:
	var material: StringName = DICE_MATERIAL.get(category, &"")
	var own: AudioStream = null
	if material != &"":
		own = find(DICE_SOUND % [material, kind, clampi(variant, 1, DICE_SOUND_VARIANTS)]) as AudioStream
	if own != null:
		return own
	return sfx(DICE_SOUND_FALLBACK.get(kind, "dice_land"))


## The painted panel for picture `index` (from 0) of story sequence
## `sequence_id`, or null (the screen then shows the picture's description).
## `art` (a panel's StoryPanelData.art) names the painting directly.
static func story_panel(sequence_id: StringName, index: int, art: String = "") -> Texture2D:
	var path: String = story_panel_path(sequence_id, index, art)
	return find(path) as Texture2D if path != "" else null


## The res:// path that panel would have, or "" for a sequence with no art.
static func story_panel_path(sequence_id: StringName, index: int, art: String = "") -> String:
	if art != "":
		return STORY_ART % art
	if not STORY_SEQUENCES.has(sequence_id):
		return ""
	var entry: Array = STORY_SEQUENCES[sequence_id]
	return STORY_PANEL % [str(entry[0]), int(entry[1]) + index]


## A class's showcase pose (feet at POSE_FEET), or null.
static func class_pose(class_id: StringName) -> Texture2D:
	return find(CLASS_POSE % class_id) as Texture2D


static func gloam_clapper() -> Texture2D:
	return find(GLOAM_CLAPPER) as Texture2D


static func gloam_clapper_strike() -> AudioStream:
	return find(GLOAM_CLAPPER_STRIKE) as AudioStream


static func gloam_clapper_icon() -> Texture2D:
	return find(GLOAM_CLAPPER_ICON) as Texture2D


static func gloam_clapper_icon_clapper() -> Texture2D:
	return find(GLOAM_CLAPPER_ICON_CLAPPER) as Texture2D


## The Fuse telegraph theme, or null.
static func fuse_theme() -> Theme:
	return find(FUSE_THEME) as Theme


## A Fuse texture by its theme name (hex_outline, hex_fill, ring_under,
## ring_fill, spark, badge, socket_empty, socket_filled, gutter_spark, cord,
## carried_ring, mark_<slot>), or null (draw the plain hex outline instead).
static func fuse_icon(name: StringName) -> Texture2D:
	var theme: Theme = fuse_theme()
	if theme == null or not theme.has_icon(name, FUSE_THEME_TYPE):
		return null
	return theme.get_icon(name, FUSE_THEME_TYPE)


## The tint for a caster's Fuse: their player slot colour (1 to 6). White if
## the theme is missing, so the untinted art still shows.
static func fuse_colour(player_slot: int) -> Color:
	var theme: Theme = fuse_theme()
	var key := StringName("player_%d" % player_slot)
	if theme == null or not theme.has_color(key, FUSE_THEME_TYPE):
		return Color.WHITE
	return theme.get_color(key, FUSE_THEME_TYPE)


## The tabletop under the hand and dice trays, or null (a plank is drawn).
static func table_surface() -> Texture2D:
	return find(TABLE_SURFACE) as Texture2D


## Die category from how many faces the die has. The six shipped types are
## d2, d4, d6, d8, d10 and d12. Anything else is drawn as a d6.
static func dice_category(die: DiceData) -> String:
	var n: int = die.face_count() if die != null else 6
	match n:
		2:
			return "d2"
		4:
			return "d4"
		6:
			return "d6"
		8:
			return "d8"
		10:
			return "d10"
		12:
			return "d12"
		_:
			return "d6"


## File name for a sim face label inside a dice-category folder.
static func dice_face_file(token: String) -> String:
	if token.begins_with("essence:") or token.to_lower() == "x":
		return "essence"
	return token


## Face art for `category` (`d6`, …) and a sim label, or null.
static func dice_face(category: String, token: String) -> Texture2D:
	if category.is_empty() or token.is_empty():
		return null
	return find(DICE_FACE % [category, dice_face_file(token)]) as Texture2D


# ---- Lobby look (art guide, "Lobby"): player slot plaques, class portraits,
# ready lamps, the host mark, the background and panels, and the Ready and
# Start sounds. Every texture is 2x PNG; draw it at 0.5. Each is null when
# missing, and the caller draws a plain rectangle, the class name or stays
# silent.

const LOBBY_DIR: String = "res://assets/ui/lobby/"
## Player slots 1 to 6 have a plaque each; 0 (or any other number) is the empty slot.
const LOBBY_SLOT_FRAME: String = "res://assets/ui/lobby/slot_frame_%d.png"
const LOBBY_SLOT_EMPTY: String = "res://assets/ui/lobby/slot_frame_empty.png"
## Slot plaques are 2000 x 208 at 2x (1000 x 104 on screen at 0.5).
const LOBBY_SLOT_SIZE: Vector2 = Vector2(2000, 208)
## Where things go on a slot plaque, in 2x plaque pixels: the portrait (a hole
## in the plaque: draw the portrait under it), the name plate, the ready lamp
## and the host mark (top right corner, host only).
const LOBBY_SLOT_RECTS: Dictionary[StringName, Rect2] = {
	&"portrait": Rect2(64, 24, 160, 160),
	&"name": Rect2(248, 36, 1428, 136),
	&"lamp": Rect2(1712, 16, 128, 176),
	&"host": Rect2(1876, 18, 96, 72),
}
const LOBBY_PORTRAIT: String = "res://assets/ui/lobby/portrait_%s.png"
const LOBBY_PORTRAIT_RANDOM: String = "res://assets/ui/lobby/portrait_random.png"
## Portraits are 256 x 256 at 2x, a brass-ringed disc.
const LOBBY_PORTRAIT_SIZE: Vector2 = Vector2(256, 256)
const LOBBY_READY_LAMP: String = "res://assets/ui/lobby/ready_lamp_%s.png"
const LOBBY_HOST_MARK: String = "res://assets/ui/lobby/host_mark.png"
const LOBBY_BACKGROUND: String = "res://assets/ui/lobby/lobby_background.png"
## Nine-patch panel: keep 64 px (2x) margins on every side.
const LOBBY_PANEL: String = "res://assets/ui/lobby/lobby_panel.png"
const LOBBY_PANEL_MARGIN: int = 64
## Sound file names as sfx() takes them.
const LOBBY_READY: String = "lobby/lobby_ready"
const LOBBY_START: String = "lobby/lobby_start"
const LOBBY_CLASSES: Array[StringName] = [
	&"affineur", &"bellringer", &"kitchen_witch", &"lamplighter", &"lockkeeper", &"notary_of_the_deep",
	&"scrap_shepherd", &"stoker", &"the_half_drowned", &"underwriter",
]


## The slot plaque for player slot 1 to 6 (with that player's colour band and
## shape mark), or the empty "waiting for player" plaque for 0 or any slot
## outside 1 to 6. Null when missing: draw a brass or iron rectangle.
static func lobby_slot_frame(player_slot: int) -> Texture2D:
	if player_slot < 1 or player_slot > 6:
		return find(LOBBY_SLOT_EMPTY) as Texture2D
	return find(LOBBY_SLOT_FRAME % player_slot) as Texture2D


## The square portrait for a class, or the "random / not picked" portrait for
## &"" or a class with no portrait. Null when missing: show the class name.
static func class_portrait(class_id: StringName) -> Texture2D:
	if class_id != &"":
		var tex: Texture2D = find(LOBBY_PORTRAIT % class_id) as Texture2D
		if tex != null:
			return tex
	return find(LOBBY_PORTRAIT_RANDOM) as Texture2D


## The brass hand lamp, lit when the player is ready. Null when missing.
static func ready_lamp(ready: bool) -> Texture2D:
	return find(LOBBY_READY_LAMP % ("lit" if ready else "unlit")) as Texture2D


## The host's brass crown with a keyhole, or null.
static func host_mark() -> Texture2D:
	return find(LOBBY_HOST_MARK) as Texture2D


## The night canal city behind the lobby, 1920 x 1080, or null (use the plain menu background).
static func lobby_background() -> Texture2D:
	return find(LOBBY_BACKGROUND) as Texture2D


## The brass-framed lobby panel (nine-patch, LOBBY_PANEL_MARGIN), or null.
static func lobby_panel() -> Texture2D:
	return find(LOBBY_PANEL) as Texture2D


# ---- Class Trials (art guide, "Class Trials"): the intro card for each class,
# the party progress strip (strip backdrop, one chip per player, beat pips, the
# finished flourish), the spectator frame and banner, and the eight emotes with
# their sounds. Every texture is 2x PNG; draw it at 0.5. Each is null when
# missing, and the caller draws a plain brass panel or shape, or stays silent.

const TRIAL_DIR: String = "res://assets/ui/trials/"
## One card per class, 1920 x 1080 at 2x (960 x 540 on screen). Null for a class with no card.
const TRIAL_INTRO_CARD: String = "res://assets/ui/trials/intro_card_%s.png"
const TRIAL_INTRO_CARD_SIZE: Vector2 = Vector2(1920, 1080)
## Beat pips: done (brass with a tick), current (lamp-lit ring, pulse it) and upcoming (hollow). 32 x 32 at 2x.
const TRIAL_PIP: String = "res://assets/ui/trials/pip_%s.png"
const TRIAL_PIP_STATES: Array[StringName] = [&"done", &"current", &"upcoming"]
const TRIAL_PIP_SIZE: Vector2 = Vector2(32, 32)
## The strip's backdrop bar: nine-patch, 256 x 112 at 2x, stretched sideways only.
const TRIAL_STRIP_FRAME: String = "res://assets/ui/trials/strip_frame.png"
const TRIAL_STRIP_SIZE: Vector2 = Vector2(256, 112)
const TRIAL_STRIP_MARGIN_X: int = 64
## One chip per player (slot 1 to 6): colour band, shape mark, class-icon window (a hole: draw the icon under it),
## name plate, pip rail. 624 x 112 at 2x.
const TRIAL_CHIP_FRAME: String = "res://assets/ui/trials/chip_frame_%d.png"
const TRIAL_CHIP_SIZE: Vector2 = Vector2(624, 112)
## Where things go on a chip, in 2x chip pixels: the class icon (under the frame), the name, the pip rail,
## the state word and the watcher eye.
const TRIAL_CHIP_RECTS: Dictionary[StringName, Rect2] = {
	&"icon": Rect2(94, 22, 68, 68),
	&"name": Rect2(176, 10, 364, 44),
	&"pips": Rect2(180, 64, 222, 32),
	&"state": Rect2(414, 62, 196, 38),
	&"eye": Rect2(556, 12, 48, 32),
}
## The collapsed chip (an intent is live within 2 hexes): a ring in the player's colour with the shape mark,
## 96 x 96 at 2x. Draw the class icon under it; the ring's centre is open.
const TRIAL_CHIP_BADGE: String = "res://assets/ui/trials/chip_badge_%d.png"
const TRIAL_CHIP_BADGE_SIZE: Vector2 = Vector2(96, 96)
## Laurel and star for a chip whose trial is done, 256 x 128 at 2x.
const TRIAL_FLOURISH: String = "res://assets/ui/trials/finished_flourish.png"
## The eye on a trainee's chip, shown with the watcher count. 48 x 32 at 2x.
const TRIAL_WATCH_EYE: String = "res://assets/ui/trials/watch_eye.png"
## The border shown while spectating: nine-patch, 256 x 256 at 2x, with 96 px (2x) margins; the centre is open.
const SPECTATOR_FRAME: String = "res://assets/ui/trials/spectator_frame.png"
const SPECTATOR_FRAME_SIZE: Vector2 = Vector2(256, 256)
const SPECTATOR_FRAME_MARGIN: int = 96
## The "Watching <name>" plate: 560 x 96 at 2x; the name goes in SPECTATOR_BANNER_TEXT_RECT.
const SPECTATOR_BANNER: String = "res://assets/ui/trials/spectator_banner.png"
const SPECTATOR_BANNER_SIZE: Vector2 = Vector2(560, 96)
const SPECTATOR_BANNER_TEXT_RECT: Rect2 = Rect2(120, 24, 404, 48)
## Enemy heckle bubble (onboarding 4.3): a 256 x 128 nine-patch at 2x (draw at 0.5) with a short pointer at its
## lower left. HECKLE_BUBBLE_MARGIN is the NinePatchRect patch margins (left, top, right, bottom) in texture pixels;
## the pointer stays in the left and bottom margins, so stretching never widens it. Put HECKLE_BUBBLE_TIP just above
## the enemy's head (flip the bubble sideways for a bubble on the enemy's left, upside down for one below it) and the
## text inside HECKLE_BUBBLE_CONTENT_MARGIN (left, top, right, bottom padding), in dark ink.
const HECKLE_BUBBLE: String = "res://assets/ui/trials/heckle_bubble.png"
const HECKLE_BUBBLE_SIZE: Vector2 = Vector2(256, 128)
const HECKLE_BUBBLE_MARGIN: Vector4i = Vector4i(88, 40, 40, 62)
const HECKLE_BUBBLE_TIP: Vector2 = Vector2(50, 122)
const HECKLE_BUBBLE_CONTENT_MARGIN: Vector4i = Vector4i(28, 22, 28, 44)
## Emotes (onboarding 2.2): four cheers and four heckles, 128 x 128 at 2x, in the order of the wheel.
const EMOTE_IDS: Array[StringName] = [
	&"bravo", &"lovely_answer", &"bells_on_your_side", &"clap",
	&"butterfingers", &"yawn", &"rotten_tomato", &"wrong_way",
]
const EMOTE_CHEERS: Array[StringName] = [&"bravo", &"lovely_answer", &"bells_on_your_side", &"clap"]
const EMOTE_LABELS: Dictionary[StringName, String] = {
	&"bravo": "Bravo", &"lovely_answer": "Lovely Answer", &"bells_on_your_side": "Bell's on your side", &"clap": "Clap",
	&"butterfingers": "Butterfingers", &"yawn": "Yawn", &"rotten_tomato": "Rotten Tomato", &"wrong_way": "Wrong Way",
}
const EMOTE_ICON: String = "res://assets/ui/trials/emote_%s.png"
const EMOTE_SIZE: Vector2 = Vector2(128, 128)
## A white ring to draw over the icon with its modulate set to the watcher's ring colour.
const EMOTE_RING: String = "res://assets/ui/trials/emote_ring.png"
## Sound names as sfx() takes them, one per emote.
const EMOTE_BRAVO: String = "emote/emote_bravo"
const EMOTE_LOVELY_ANSWER: String = "emote/emote_lovely_answer"
const EMOTE_BELLS_ON_YOUR_SIDE: String = "emote/emote_bells_on_your_side"
const EMOTE_CLAP: String = "emote/emote_clap"
const EMOTE_BUTTERFINGERS: String = "emote/emote_butterfingers"
const EMOTE_YAWN: String = "emote/emote_yawn"
const EMOTE_ROTTEN_TOMATO: String = "emote/emote_rotten_tomato"
const EMOTE_WRONG_WAY: String = "emote/emote_wrong_way"
const EMOTE_SOUNDS: Dictionary[StringName, String] = {
	&"bravo": EMOTE_BRAVO, &"lovely_answer": EMOTE_LOVELY_ANSWER, &"bells_on_your_side": EMOTE_BELLS_ON_YOUR_SIDE,
	&"clap": EMOTE_CLAP, &"butterfingers": EMOTE_BUTTERFINGERS, &"yawn": EMOTE_YAWN,
	&"rotten_tomato": EMOTE_ROTTEN_TOMATO, &"wrong_way": EMOTE_WRONG_WAY,
}
## The pop: scale 0.4 at 0 s, 1.25 at 0.16 s, 0.94 at 0.28 s, 1.0 at 0.4 s (smooth between keys). An emote then
## stays up for EMOTE_SHOW_SECONDS in total and fades over its last EMOTE_FADE_SECONDS.
const EMOTE_POP_SECONDS: float = 0.4
const EMOTE_POP_KEYS: Array[Vector2] = [Vector2(0.0, 0.4), Vector2(0.16, 1.25), Vector2(0.28, 0.94), Vector2(0.4, 1.0)]
const EMOTE_SHOW_SECONDS: float = 3.0
const EMOTE_FADE_SECONDS: float = 0.3


## The Road at Dusk intro card for a class (brass and parchment: portrait, name, tagline, the five beats),
## or null when there is no card for it: draw a plain brass panel with the class name.
static func trial_intro_card(class_id: StringName) -> Texture2D:
	if not LOBBY_CLASSES.has(class_id):
		return null
	return find(TRIAL_INTRO_CARD % class_id) as Texture2D


## One beat pip: &"done", &"current" or &"upcoming" (anything else gives the upcoming pip). Null when missing:
## draw a filled, ringed or hollow circle.
static func trial_progress_pip(state: StringName) -> Texture2D:
	var key: StringName = state if TRIAL_PIP_STATES.has(state) else &"upcoming"
	return find(TRIAL_PIP % key) as Texture2D


## The strip's backdrop bar (nine-patch, TRIAL_STRIP_MARGIN_X each side), or null: draw a dark bar.
static func trial_strip_frame() -> Texture2D:
	return find(TRIAL_STRIP_FRAME) as Texture2D


## A player's chip for slot 1 to 6 (colour band and shape mark, class-icon window), or null for any other
## slot or a missing file: draw a brass rectangle with a band in the player colour.
static func trial_chip_frame(player_slot: int) -> Texture2D:
	if player_slot < 1 or player_slot > 6:
		return null
	return find(TRIAL_CHIP_FRAME % player_slot) as Texture2D


## The collapsed chip ring for slot 1 to 6, or null (draw a ring in the player colour).
static func trial_chip_badge(player_slot: int) -> Texture2D:
	if player_slot < 1 or player_slot > 6:
		return null
	return find(TRIAL_CHIP_BADGE % player_slot) as Texture2D


## The laurel and star that pops over a chip when its trial is done, or null (skip it).
static func trial_finished_flourish() -> Texture2D:
	return find(TRIAL_FLOURISH) as Texture2D


## The eye for a trainee's chip, or null (draw the word "watching").
static func trial_watch_eye() -> Texture2D:
	return find(TRIAL_WATCH_EYE) as Texture2D


## The spectator border (nine-patch, SPECTATOR_FRAME_MARGIN), or null: draw a thin teal outline.
static func spectator_frame() -> Texture2D:
	return find(SPECTATOR_FRAME) as Texture2D


## The "Watching <name>" plate, or null: draw a dark plate.
static func spectator_banner() -> Texture2D:
	return find(SPECTATOR_BANNER) as Texture2D


## The icon for an emote id (one of EMOTE_IDS), or null for an unknown id or a missing file: draw the label.
static func emote(emote_id: StringName) -> Texture2D:
	if not EMOTE_IDS.has(emote_id):
		return null
	return find(EMOTE_ICON % emote_id) as Texture2D


## The white ring to tint with a watcher's ring colour, or null (draw a circle outline).
static func emote_ring() -> Texture2D:
	return find(EMOTE_RING) as Texture2D


## The enemy heckle bubble (nine-patch, HECKLE_BUBBLE_MARGIN), or null: draw a pale rounded panel with a dark outline.
static func heckle_bubble() -> Texture2D:
	return find(HECKLE_BUBBLE) as Texture2D


## True for the four cheers, false for the four heckles and for unknown ids.
static func emote_is_cheer(emote_id: StringName) -> bool:
	return EMOTE_CHEERS.has(emote_id)


## The sound name for an emote, as sfx() takes it; empty for an unknown id.
static func emote_sound(emote_id: StringName) -> String:
	if EMOTE_SOUNDS.has(emote_id):
		return EMOTE_SOUNDS[emote_id]
	return ""


## The scale of a popping emote t seconds after it appears (EMOTE_POP_KEYS, smooth between keys); 1.0 from
## EMOTE_POP_SECONDS on.
static func emote_pop_scale(t: float) -> float:
	if t >= EMOTE_POP_SECONDS:
		return 1.0
	if t <= EMOTE_POP_KEYS[0].x:
		return EMOTE_POP_KEYS[0].y
	for i: int in range(EMOTE_POP_KEYS.size() - 1):
		var a: Vector2 = EMOTE_POP_KEYS[i]
		var b: Vector2 = EMOTE_POP_KEYS[i + 1]
		if t <= b.x:
			var u: float = (t - a.x) / (b.x - a.x)
			u = u * u * (3.0 - 2.0 * u)
			return a.y + (b.y - a.y) * u
	return 1.0


# ---- Fall Back and fight objectives (art guide, "Fall Back and fight objectives";
# core rules 5.8 and 10.1). Every accessor gives null when its file is missing:
# the caller then draws a plain shape or stays silent.

## Escape effect at the start hex and dust at the landing hex. Both face +x:
## rotate the node to the Fall Back direction. Names as vfx() takes them.
const FALL_BACK_VFX: String = "fall_back/fall_back"
const FALL_BACK_LAND_VFX: String = "fall_back/fall_back_land"
## Whoosh and boot scuff, under 0.4 s. Name as sfx() takes it.
const FALL_BACK_SFX: String = "fall_back/fall_back"
## Landing ring, and the "stays put" ring drawn on the caster's own hex when
## the landing is refused. White art: modulate with the caster's player colour.
const FALL_BACK_LANDING: String = "res://assets/ui/telegraphs/fall_back/fall_back_landing.svg"
const FALL_BACK_BLOCKED: String = "res://assets/ui/telegraphs/fall_back/fall_back_blocked.svg"
## The path preview reuses the player push path pieces (art guide section 18).
const FALL_BACK_PATH_STEP: String = "res://assets/ui/telegraphs/paths/path_step_player.svg"
const FALL_BACK_PATH_ARROW: String = "res://assets/ui/telegraphs/paths/path_arrow_player.svg"

const OBJECTIVE_ART: String = "res://assets/ui/objectives/%s.svg"
## Objective ids as EncounterData.objective names them, lower case, in rules order.
const OBJECTIVE_IDS: Array[StringName] = [&"clear", &"defend", &"hold", &"protect_citizens", &"destroy"]
## 160 x 72 at 2x. The screen writes the building's HP in this rect (2x badge pixels).
const BUILDING_HP_BADGE_SIZE: Vector2 = Vector2(160, 72)
const BUILDING_HP_TEXT_RECT: Rect2 = Rect2(64, 12, 84, 48)
## HP bar, 160 x 24 at 2x; the under marks half with a notch (the Hold line).
const BUILDING_HP_BAR_SIZE: Vector2 = Vector2(160, 24)
## Destroy timer ring, under, fill and centre plate, 112 x 112 at 2x. The plate
## takes the Bells left as a Label below its small bell.
const DESTROY_TIMER_SIZE: Vector2 = Vector2(112, 112)
## Objective banner: a nine-patch with this margin (2x px) on every side; the icon goes in the left margin.
const OBJECTIVE_BANNER_MARGIN: int = 48
## Objective icons are 96 x 96 at 2x.
const OBJECTIVE_ICON_SIZE: Vector2 = Vector2(96, 96)
## Hold pennant, 96 x 128 at 2x, planted once on the zone; its pole foot.
const HOLD_PENNANT_FOOT: Vector2 = Vector2(24, 120)


static func fall_back_vfx() -> PackedScene:
	return vfx(FALL_BACK_VFX)


static func fall_back_land_vfx() -> PackedScene:
	return vfx(FALL_BACK_LAND_VFX)


static func fall_back_sound() -> AudioStream:
	return sfx(FALL_BACK_SFX)


## The landing ring, or with `blocked` the "stays put" ring.
static func fall_back_landing(blocked: bool = false) -> Texture2D:
	return find(FALL_BACK_BLOCKED if blocked else FALL_BACK_LANDING) as Texture2D


static func fall_back_path_step() -> Texture2D:
	return find(FALL_BACK_PATH_STEP) as Texture2D


static func fall_back_path_arrow() -> Texture2D:
	return find(FALL_BACK_PATH_ARROW) as Texture2D


## Any file in assets/ui/objectives by its name without .svg.
static func objective_art(file: String) -> Texture2D:
	return find(OBJECTIVE_ART % file) as Texture2D


## The banner icon for an objective id in OBJECTIVE_IDS; null for any other id.
static func objective_icon(objective_id: StringName) -> Texture2D:
	if not OBJECTIVE_IDS.has(objective_id):
		return null
	return objective_art("objective_icon_%s" % objective_id)


static func objective_banner() -> Texture2D:
	return objective_art("objective_banner")


## Outline of a standing building hex, or with `fallen` the rubble of one at 0 HP.
static func building_hex(fallen: bool = false) -> Texture2D:
	return objective_art("building_hex_fallen" if fallen else "building_hex_outline")


static func building_hp_badge() -> Texture2D:
	return objective_art("building_hp_badge")


## The HP bar's under (with the half notch), or with `fill` its fill.
static func building_hp_bar(fill: bool) -> Texture2D:
	return objective_art("building_hp_bar_fill" if fill else "building_hp_bar_under")


## A Hold zone hex: the outline, or with `fill` the wash under it.
static func hold_zone_hex(fill: bool) -> Texture2D:
	return objective_art("hold_zone_hex_fill" if fill else "hold_zone_hex_outline")


static func hold_zone_pennant() -> Texture2D:
	return objective_art("hold_zone_pennant")


## Ring at a citizen's feet (hex art, drawn like a tile under the unit).
static func citizen_protect_ring() -> Texture2D:
	return objective_art("citizen_protect_ring")


## Shield over a citizen's head, 64 x 64 at 2x.
static func citizen_protect_badge() -> Texture2D:
	return objective_art("citizen_protect_badge")


## The exit hex citizens walk to.
static func citizen_exit_hex() -> Texture2D:
	return objective_art("citizen_exit_hex")


static func destroy_target_reticle() -> Texture2D:
	return objective_art("destroy_target_reticle")


## The Destroy timer ring: the under, or with `fill` the fill for a radial TextureProgressBar.
static func destroy_timer_ring(fill: bool) -> Texture2D:
	return objective_art("destroy_timer_ring_fill" if fill else "destroy_timer_ring_under")


static func destroy_timer_plate() -> Texture2D:
	return objective_art("destroy_timer_plate")


# ---- Bag rarity (art guide, "Dice bags" 24.7): tag and drawstring per rarity
# class, the reveal flash and the reveal sting. Each is null for an unknown
# class or a missing file; the caller keeps the plain brass tag and leather
# drawcord, skips the flash or stays silent.

## Per-class art: res://assets/dice/rarity/<class>/<file>.svg.
const RARITY_ART: String = "res://assets/dice/rarity/%s/%s.svg"
## One-shot CPUParticles2D flash centred on the bag; free it after 1.5 s.
const BAG_REVEAL_VFX: String = "res://assets/vfx/bags/reveal_%s.tscn"
## Reveal sting, at most 1.2 s.
const BAG_REVEAL_SFX: String = "res://assets/sfx/bags/reveal_%s.wav"
## A rarity tag alone (tag.svg, tag_glyph_*, tag_glow): 72 x 120 at 2x. The tag
## fills the top 72 x 102, the same box as the brass tag.svg, so tag_key_<n>.svg
## lines up at the top left; the Eldritch bell hangs in the 18 px below.
const RARITY_TAG_SIZE: Vector2 = Vector2(72, 120)
## Classes whose glow layer pulses, and the pulse period in seconds. The pulse
## stays at rest with reduced motion and under the HUD's flash reduction.
const RARITY_GLOW_PERIOD: Dictionary[StringName, float] = {&"aetherbound": 4.0, &"eldritch": 6.0}


static func _rarity_file(rarity: StringName, file: String) -> Texture2D:
	if not BagData.RARITIES.has(rarity):
		return null
	return find(RARITY_ART % [rarity, file]) as Texture2D


## The class's tag with its rivets and an empty key plate, but no glyph. With
## `on_bag`, on the bag's 128 x 128 canvas, covering the brass tag of
## bag_icon.svg and bag.png; otherwise alone (RARITY_TAG_SIZE).
static func rarity_tag(rarity: StringName, on_bag: bool = false) -> Texture2D:
	return _rarity_file(rarity, "bag_tag" if on_bag else "tag")


## The bag's style glyph (DiceBagArt glyph id: key, rook, crescent, ...) struck
## in the class's metal, drawn over rarity_tag on the same canvas.
static func rarity_tag_glyph(rarity: StringName, glyph: StringName, on_bag: bool = false) -> Texture2D:
	return _rarity_file(rarity, ("bag_glyph_%s" if on_bag else "tag_glyph_%s") % glyph)


## The class's drawstring on the bag's 128 x 128 canvas, drawn over the bag and
## under rarity_tag(rarity, true).
static func rarity_drawstring(rarity: StringName) -> Texture2D:
	return _rarity_file(rarity, "drawstring")


## The pulsing glow (Aetherbound lens, Eldritch sigil) between the tag and its
## glyph; null for the classes without one.
static func rarity_glow(rarity: StringName, on_bag: bool = false) -> Texture2D:
	if not RARITY_GLOW_PERIOD.has(rarity):
		return null
	return _rarity_file(rarity, "bag_glow" if on_bag else "tag_glow")


## The reveal flash for a bag of this class, or null.
static func bag_reveal_vfx(rarity: StringName) -> PackedScene:
	if not BagData.RARITIES.has(rarity):
		return null
	return find(BAG_REVEAL_VFX % rarity) as PackedScene


## The reveal sting for a bag of this class, or null.
static func bag_reveal_sting(rarity: StringName) -> AudioStream:
	if not BagData.RARITIES.has(rarity):
		return null
	return find(BAG_REVEAL_SFX % rarity) as AudioStream


# ---- Card element badges (art guide, "Card element badges"). Null when
# missing; the card then shows no badge.

## One badge per ElementData id, 96 x 96: draw it into a CARD_ELEMENT_RECTS rect.
const ELEMENT_BADGE: String = "res://assets/ui/hud/cards/elements/%s.svg"
## Where a card's element badges sit, in 2x frame pixels (CARD_FRAME_SIZE),
## for its first and second element: the right end of the category strip, then
## beside it over the art window's lower edge.
const CARD_ELEMENT_RECTS: Array[Rect2] = [Rect2(236, 228, 48, 48), Rect2(192, 228, 48, 48)]


## The badge for an element id (&"brine", &"steam", ...), or null.
static func element_badge(element_id: StringName) -> Texture2D:
	if element_id == &"":
		return null
	return find(ELEMENT_BADGE % element_id) as Texture2D


## A card's elements, taken from its effects in order, without repeats.
static func card_elements(card: CardData) -> Array[StringName]:
	var out: Array[StringName] = []
	if card == null:
		return out
	for effect: EffectData in card.effects:
		if effect != null and effect.element != &"" and not out.has(effect.element):
			out.append(effect.element)
	return out


# ---- Layered pop (art guide, "Layered pop"; first-night.md 1.5). Null when
# missing; the pop then shows the plain pop word and is silent.

const LAYERED_POP_VFX: String = "res://assets/vfx/layered/layered_pop.tscn"
const LAYER_STATUS_NOTE: String = "res://assets/sfx/layered/layer_status_note_%d.wav"
const LAYER_STING: String = "res://assets/sfx/layered/layer_sting.wav"
## One rising note per status in the pip row, for indices 0 to LAYER_STATUS_NOTES - 1.
const LAYER_STATUS_NOTES: int = 6
## Pixels at 1x between status pip centres; the scene's flares sit this far apart.
const LAYERED_PIP_SPACING: float = 24.0


## The Layered pop: "LAYERED" over the monster's pip row and a flare per pip
## in turn. Origin on the first pip; hide Flare<n> past the pip count, set
## Word.position.x to the middle of the row, free it after 0.9 s. Null when missing.
static func layered_pop_vfx() -> PackedScene:
	return find(LAYERED_POP_VFX) as PackedScene


## The status pip flare of the Layered pop, reused as the ring on a die that a
## card has loaded (Witness), or null.
const LOADED_DIE_RING: String = "res://assets/vfx/layered/pip_flare.svg"
## The pocket-watch tick of a loaded die (tools/art/gen_sfx.py), by sfx name.
const LOADED_DIE_SFX: String = "die_loaded_tick"


static func loaded_die_ring() -> Texture2D:
	return find(LOADED_DIE_RING) as Texture2D


## The short rising note for the status at `index` in the pip row (0 to 5),
## played as its flare goes off, or null.
static func layer_status_note(index: int) -> AudioStream:
	if index < 0 or index >= LAYER_STATUS_NOTES:
		return null
	return find(LAYER_STATUS_NOTE % index) as AudioStream


## The layer sting after the last note, or null. Chain escalation pitches it
## up by up to 3 semitones.
static func layer_sting() -> AudioStream:
	return find(LAYER_STING) as AudioStream


# ---- Projectiles (art guide section 28). Each is null when missing; the
# board then draws a plain dot, a plain line or stays silent.

## The projectile ids of art guide section 28.
const PROJECTILE_IDS: Array[StringName] = [&"bilge_gob", &"corpse_light", &"round_shot", &"ember", &"clinker", &"drift_log", &"rolling_keg"]
## Bodies that are not ids of their own: the Hermit Carronade's Chain Shot and
## the Vat-Mother's keg once a hero has turned it round.
const PROJECTILE_VARIANTS: Array[StringName] = [&"round_shot_chain", &"rolling_keg_reversed"]
## SpriteFrames with idle (looping wobble) and lunge (0.15 s, once, on each step).
const PROJECTILE_FRAMES: String = "res://assets/sprites/projectiles/%s/%s_frames.tres"
## The ember's white rim layer, tinted with the player colour.
const PROJECTILE_RIM_FRAMES: String = "res://assets/sprites/projectiles/%s/%s_rim_frames.tres"
## Body art is 2x: draw at this scale, centred on the shot's hex, rotated to its facing.
const PROJECTILE_ART_SCALE: float = 0.5
## Path pieces on the 256 x 296 hex canvas (draw at HEX_ART_SCALE), facing east.
const PROJECTILE_PATH: String = "res://assets/ui/projectiles/path_%s_%s.svg"
const PROJECTILE_PATH_PIECES: Array[String] = ["straight", "turn_left", "turn_right", "end"]
## Sounds: <id>_<kind> for these kinds, plus the shared ones below.
const PROJECTILE_SFX: String = "res://assets/sfx/projectiles/%s.wav"
const PROJECTILE_SOUND_KINDS: Array[StringName] = [&"launch", &"hit", &"wall", &"fizzle"]


static func _projectile_known(projectile_id: StringName) -> bool:
	return PROJECTILE_IDS.has(projectile_id) or PROJECTILE_VARIANTS.has(projectile_id)


## The body to draw for a shot: the first frame of its idle animation, or of
## `<id>_reversed` (a keg a hero has turned) when `turned`. Null when there is
## no art (draw a disc).
static func projectile_body(projectile_id: StringName, turned: bool = false) -> Texture2D:
	var frames: SpriteFrames = projectile_frames(StringName("%s_reversed" % projectile_id) if turned else projectile_id)
	if frames == null and turned:
		frames = projectile_frames(projectile_id)
	if frames == null:
		return null
	var anim: StringName = &"idle" if frames.has_animation(&"idle") else &"default"
	if not frames.has_animation(anim) or frames.get_frame_count(anim) == 0:
		return null
	return frames.get_frame_texture(anim, 0)


## A projectile's body (idle and lunge), or null.
static func projectile_frames(projectile_id: StringName) -> SpriteFrames:
	if not _projectile_known(projectile_id):
		return null
	return find(PROJECTILE_FRAMES % [projectile_id, projectile_id]) as SpriteFrames


## The tinted rim layer for a body that has one (the ember), or null.
static func projectile_rim_frames(projectile_id: StringName) -> SpriteFrames:
	if not PROJECTILE_IDS.has(projectile_id):
		return null
	return find(PROJECTILE_RIM_FRAMES % [projectile_id, projectile_id]) as SpriteFrames


## A path piece (straight, turn_left, turn_right, end) for a hero's or a
## monster's shot, or null. Hero pieces are white: modulate with the player colour.
static func projectile_path(hero: bool, piece: String) -> Texture2D:
	if not PROJECTILE_PATH_PIECES.has(piece):
		return null
	return find(PROJECTILE_PATH % ["hero" if hero else "monster", piece]) as Texture2D


## A projectile's launch, hit, wall or fizzle sound, or null.
static func projectile_sound(projectile_id: StringName, kind: StringName) -> AudioStream:
	if not PROJECTILE_IDS.has(projectile_id) or not PROJECTILE_SOUND_KINDS.has(kind):
		return null
	return find(PROJECTILE_SFX % ("%s_%s" % [projectile_id, kind])) as AudioStream


## The soft tick on a step: higher and glassy when a hero's shot steps, or null.
static func projectile_step_tick(hero: bool) -> AudioStream:
	return find(PROJECTILE_SFX % ("step_tick_hero" if hero else "step_tick_monster")) as AudioStream


## The rising tick in the last 0.5 s before a shot steps into a hero's hex, or null.
static func projectile_front_warning() -> AudioStream:
	return find(PROJECTILE_SFX % "front_warning") as AudioStream


## The clash of two shots, for everyone, or null.
static func projectile_clash_sound() -> AudioStream:
	return find(PROJECTILE_SFX % "clash") as AudioStream


# --- Night 1 audio: intent wind-ups and class hit-confirms (guide section 36) ----

const MONSTER_WINDUP_SFX: String = "res://assets/sfx/windups/%s/%s.wav"
const CLASS_HIT_CONFIRM_SFX: String = "res://assets/sfx/hit_confirm/%s.wav"


## A monster intent's 2.5 s wind-up sound (the body loops every 0.625 s, the
## last 0.75 s escalates), or null.
static func monster_windup_sound(monster_id: StringName, intent_id: StringName) -> AudioStream:
	if monster_id == &"" or intent_id == &"":
		return null
	# Night 3 and Night 4 fight ids differ from the shipped wind-up file names.
	var sprite_id: StringName = night3_sprite_id(monster_id)
	if sprite_id == &"the_unrung":
		sprite_id = &"unrung"
	var art_intent: StringName = night5_windup_intent(night4_windup_intent(night3_windup_intent(intent_id)))
	return find(MONSTER_WINDUP_SFX % [sprite_id, art_intent]) as AudioStream


## A class's hit-confirm (under 0.3 s) for its card hits on monsters, or null.
static func class_hit_confirm(class_id: StringName) -> AudioStream:
	if class_id == &"":
		return null
	return find(CLASS_HIT_CONFIRM_SFX % class_id) as AudioStream


# --- Story music (guide section 19) ----------------------------------------------

## Story sequence id -> its music cue.
const STORY_MUSIC: Dictionary[StringName, String] = {
	&"night1_intro": "res://assets/music/night1/intro.ogg",
	&"night1_approach": "res://assets/music/night1/approach.ogg",
	&"night2_intro": "res://assets/music/night2/intro.ogg",
	&"night2_approach": "res://assets/music/night2/approach.ogg",
	&"night3_intro": "res://assets/music/night3/intro.ogg",
	&"night3_approach": "res://assets/music/night3/approach.ogg",
	&"night4_intro": "res://assets/music/night4/intro.ogg",
	&"night4_approach": "res://assets/music/night4/approach.ogg",
	&"night5_intro": "res://assets/music/night5/intro.ogg",
	&"night5_approach": "res://assets/music/night5/approach.ogg",
}


## The music cue under a story sequence (the Night 1 intro's 60 s cue, the
## boss approach's 25 s wrong toll), or null.
static func story_music(sequence_id: StringName) -> AudioStream:
	if not STORY_MUSIC.has(sequence_id):
		return null
	return find(STORY_MUSIC[sequence_id]) as AudioStream


# --- Recorded Bell and dice variants, menu and combat music (guide section 37) --

const BELL_TOLL_VARIANT: String = "res://assets/sfx/bell_toll_%02d.wav"
const BELL_TOLL_VARIANTS: int = 4
const DICE_ROLL_VARIANT: String = "res://assets/sfx/dice_roll_%02d.wav"
const DICE_ROLL_VARIANTS: int = 5
const MENU_MUSIC: String = "res://assets/music/menu.ogg"
## combat_01 and combat_02 for ordinary fights, combat_03 for bosses and a
## node's last tide.
const COMBAT_MUSIC: String = "res://assets/music/combat_%02d.ogg"
const COMBAT_MUSIC_TRACKS: int = 3
const COMBAT_MUSIC_INTENSE: int = 3


## Recorded church bell `variant` (1 to BELL_TOLL_VARIANTS), or null.
static func bell_toll_variant(variant: int) -> AudioStream:
	if variant < 1 or variant > BELL_TOLL_VARIANTS:
		return null
	return find(BELL_TOLL_VARIANT % variant) as AudioStream


## Recorded dice roll `variant` (1 to DICE_ROLL_VARIANTS), or null.
static func dice_roll_variant(variant: int) -> AudioStream:
	if variant < 1 or variant > DICE_ROLL_VARIANTS:
		return null
	return find(DICE_ROLL_VARIANT % variant) as AudioStream


## The looping menu track, or null.
static func menu_music() -> AudioStream:
	return find(MENU_MUSIC) as AudioStream


## Combat track `track` (1 to COMBAT_MUSIC_TRACKS), or null.
static func combat_music(track: int) -> AudioStream:
	if track < 1 or track > COMBAT_MUSIC_TRACKS:
		return null
	return find(COMBAT_MUSIC % track) as AudioStream


# --- Night 2: the Brewery Wharves (guide section 38) ------------------------------
# Monster sprites load through enemy_frames(id), wind-up sounds through
# monster_windup_sound(monster, intent) and the kegs through projectile_frames
# and projectile_sound, like Night 1's. Everything here is null when missing.

## Night 2 enemy ids with SpriteFrames at ENEMY_FRAMES (the Vat-Mother's phases
## 2 and 3 are in her folder: vat_mother_frames(phase)).
const NIGHT2_ENEMIES: Array[StringName] = [&"drayman", &"hop_bine", &"head_of_froth", &"head_of_froth_split", &"vat_mother"]
const VAT_MOTHER_FRAMES: String = "res://assets/sprites/enemies/vat_mother/%s_frames.tres"
const VAT_MOTHER_PHASES: int = 3
## Wind-up SpriteFrames (windup, then idle holding the pose): folder, frames name, intent.
const NIGHT2_WINDUP: String = "res://assets/sprites/enemies/%s/windups/%s_%s.tres"
## Sprite frames name -> its intents with a wind-up pose.
const NIGHT2_WINDUPS: Dictionary[StringName, Array] = {
	&"drayman": [&"drayman_cask_lob", &"drayman_shove"],
	&"hop_bine": [&"hop_bine_pull", &"hop_bine_lash"],
	&"head_of_froth": [&"froth_slosh", &"froth_swell"],
	&"head_of_froth_split": [&"froth_spatter"],
	&"vat_mother": [&"vat_keg_roll", &"vat_ladle_sweep"],
	&"vat_mother_phase2": [&"vat_keg_volley", &"vat_froth_surge"],
	&"vat_mother_phase3": [&"vat_keg_roll", &"vat_last_orders"],
}
## Arena hex tiles, 256 x 296 PNG at 2x on the hex canvas (draw at 0.5).
const NIGHT2_TILE: String = "res://assets/tiles/night2/%s.png"
const NIGHT2_TILES: Array[StringName] = [&"wharf_planks", &"wort_canal", &"barrel_wall", &"vat_edge", &"wort_spill"]
## The arena backdrop, 1920 x 1080, behind the board.
const NIGHT2_BACKDROP: String = "res://assets/art/night2/backdrop.png"
## The Quiet Choir watchers (480 x 320 at 2x): "watching" or "turned".
const QUIET_CHOIR: String = "res://assets/art/night2/quiet_choir_%s.png"
## The middle watcher's feet in the Quiet Choir PNGs ...
const QUIET_CHOIR_ANCHOR: Vector2 = Vector2(240, 320)
## ... and where that point sits on the backdrop (on the malt-house ridge).
const QUIET_CHOIR_FEET: Vector2 = Vector2(1500, 352)
## The watchers are 2x art: draw them at half size over the 1x backdrop.
const QUIET_CHOIR_SCALE: float = 0.5
## Story panels: "intro" or "outro", 1-based index.
const NIGHT2_STORY_ART: String = "night2/%s_%02d"
const NIGHT2_INTRO_PANELS: int = 4
const NIGHT2_OUTRO_PANELS: int = 5
## Night 2 sounds under assets/sfx (bosses/ and enemies/).
const NIGHT2_SFX: String = "res://assets/sfx/%s.wav"
const NIGHT2_SOUNDS: Array[String] = [
	"bosses/vat_mother_shift_bell", "bosses/vat_mother_fork_hum", "bosses/vat_mother_keg_roll",
	"bosses/vat_mother_keg_reverse", "bosses/vat_mother_keg_burst", "bosses/vat_mother_rise",
	"bosses/vat_mother_phase2", "bosses/vat_mother_phase3", "bosses/vat_mother_approach",
	"bosses/vat_mother_defeat", "enemies/drayman_cask_lob", "enemies/drayman_cask_land",
	"enemies/hop_bine_pull", "enemies/head_of_froth_split", "enemies/head_of_froth_slosh",
	"enemies/drayman_shove", "enemies/drayman_surface", "enemies/hop_bine_lash",
	"enemies/hop_bine_surface", "enemies/froth_swell", "enemies/froth_spatter",
	"enemies/head_of_froth_surface", "bosses/vat_ladle_sweep",
]
## Combat stems and stings under assets/music/night2/. Stems share Night 1's 100 s loop.
const NIGHT2_MUSIC: String = "res://assets/music/night2/%s.ogg"
const NIGHT2_MUSIC_STEMS: Array[String] = ["ambience", "night", "boss", "peal"]
const NIGHT2_MUSIC_STINGS: Array[String] = ["phase_sting", "boss_defeated"]
## Sounds that loop seamlessly (import with loop on, or restart them on finished).
const NIGHT2_LOOPING_SOUNDS: Array[String] = ["bosses/vat_mother_fork_hum", "bosses/vat_mother_keg_roll"]


## The Vat-Mother's SpriteFrames for `phase` (1 to 3), or null.
static func vat_mother_frames(phase: int) -> SpriteFrames:
	if phase < 1 or phase > VAT_MOTHER_PHASES:
		return null
	return find(VAT_MOTHER_FRAMES % ("vat_mother" if phase == 1 else "vat_mother_phase%d" % phase)) as SpriteFrames


## A Night 2 wind-up pose (`windup` once, then `idle` holding it), or null.
static func night2_windup(frames_name: StringName, intent_id: StringName) -> SpriteFrames:
	if not NIGHT2_WINDUPS.has(frames_name) or not NIGHT2_WINDUPS[frames_name].has(intent_id):
		return null
	var folder: String = "vat_mother" if String(frames_name).begins_with("vat_mother") else String(frames_name)
	return find(NIGHT2_WINDUP % [folder, frames_name, intent_id]) as SpriteFrames


## The rolling keg's body: the monster's keg, or the keg a hero has turned round.
static func rolling_keg_frames(reversed: bool) -> SpriteFrames:
	return projectile_frames(&"rolling_keg_reversed" if reversed else &"rolling_keg")


## A Night 2 arena tile by name (NIGHT2_TILES), or null.
static func night2_tile(tile_name: StringName) -> Texture2D:
	if not NIGHT2_TILES.has(tile_name):
		return null
	return find(NIGHT2_TILE % tile_name) as Texture2D


## The Brewery Wharves backdrop, or null.
static func night2_backdrop() -> Texture2D:
	return find(NIGHT2_BACKDROP) as Texture2D


## The Quiet Choir on their roof, watching or turned away, or null. Draw at
## QUIET_CHOIR_SCALE with QUIET_CHOIR_ANCHOR on QUIET_CHOIR_FEET in backdrop pixels.
static func quiet_choir(turned: bool) -> Texture2D:
	return find(QUIET_CHOIR % ("turned" if turned else "watching")) as Texture2D


## The art name for StoryPanelData.art ("night2/intro_01"), or "" out of range.
static func night2_story_art(outro: bool, index: int) -> String:
	var count: int = NIGHT2_OUTRO_PANELS if outro else NIGHT2_INTRO_PANELS
	if index < 1 or index > count:
		return ""
	return NIGHT2_STORY_ART % ["outro" if outro else "intro", index]


## A Night 2 story panel (intro 1 to 4, outro 1 to 5), or null.
static func night2_story_panel(outro: bool, index: int) -> Texture2D:
	var art: String = night2_story_art(outro, index)
	if art == "":
		return null
	return find(STORY_ART % art) as Texture2D


## A Night 2 sound by name (NIGHT2_SOUNDS, such as "bosses/vat_mother_keg_reverse"), or null.
static func night2_sound(sound_name: String) -> AudioStream:
	if not NIGHT2_SOUNDS.has(sound_name):
		return null
	return find(NIGHT2_SFX % sound_name) as AudioStream


## A Night 2 combat stem or sting (NIGHT2_MUSIC_STEMS, NIGHT2_MUSIC_STINGS), or null.
static func night2_music(track: String) -> AudioStream:
	if not NIGHT2_MUSIC_STEMS.has(track) and not NIGHT2_MUSIC_STINGS.has(track):
		return null
	return find(NIGHT2_MUSIC % track) as AudioStream


# --- Night 3: the Chancery Cut (guide section 39) --------------------------------
# Monster sprites load through enemy_frames(id), wind-up sounds through
# monster_windup_sound(monster, intent). Everything here is null when missing.

## Night 3 enemy ids with SpriteFrames at ENEMY_FRAMES (the Auditor's phase 2
## is in its folder: auditor_frames(phase)).
const NIGHT3_ENEMIES: Array[StringName] = [&"witness_clerk", &"repossessor", &"galley_press", &"auditor"]
const AUDITOR_FRAMES: String = "res://assets/sprites/enemies/auditor/%s_frames.tres"
const AUDITOR_PHASES: int = 2
## Wind-up SpriteFrames (windup, then idle holding the pose): folder, frames name, intent.
const NIGHT3_WINDUP: String = "res://assets/sprites/enemies/%s/windups/%s_%s.tres"
## Sprite frames name -> its intents with a wind-up pose.
const NIGHT3_WINDUPS: Dictionary[StringName, Array] = {
	&"witness_clerk": [&"witness_tape_line", &"witness_blot"],
	&"repossessor": [&"repossessor_foreclose", &"repossessor_swing"],
	&"galley_press": [&"galley_press_type_line"],
	&"auditor": [&"auditor_ledger_row", &"auditor_cosign"],
	&"auditor_phase2": [&"auditor_ledger_row", &"auditor_closing_bell"],
}
## Arena hex tiles, 256 x 296 PNG at 2x on the hex canvas (draw at 0.5).
const NIGHT3_TILE: String = "res://assets/tiles/night3/%s.png"
const NIGHT3_TILES: Array[StringName] = [&"exchange_floor", &"chancery_canal", &"ledger_wall", &"counting_house"]
## The arena backdrop, 1920 x 1080, behind the board.
const NIGHT3_BACKDROP: String = "res://assets/art/night3/backdrop.png"
## Visual props: indemnity_padlock (256 x 256) and red_tape_tether (512 x 64), 2x art.
const NIGHT3_ART: String = "res://assets/art/night3/%s.png"
const NIGHT3_ART_NAMES: Array[StringName] = [&"indemnity_padlock", &"red_tape_tether"]
## Story panels: "intro" or "outro", 1-based index.
const NIGHT3_STORY_ART: String = "night3/%s_%02d"
const NIGHT3_INTRO_PANELS: int = 4
const NIGHT3_OUTRO_PANELS: int = 4
## Night 3 sounds under assets/sfx (bosses/ and enemies/).
const NIGHT3_SFX: String = "res://assets/sfx/%s.wav"
const NIGHT3_SOUNDS: Array[String] = [
	"bosses/auditor_rise", "bosses/auditor_phase2", "bosses/auditor_closing_bell",
	"bosses/auditor_cosign", "bosses/auditor_tape_snap", "bosses/auditor_ledger_row",
	"bosses/auditor_defeat", "bosses/auditor_approach",
	"enemies/witness_tape_snap", "enemies/witness_blot", "enemies/witness_surface",
	"enemies/repossessor_foreclose", "enemies/repossessor_swing", "enemies/repossessor_surface",
	"enemies/galley_press_roll", "enemies/galley_press_type_line", "enemies/galley_press_surface",
]
## Gameplay enemy id `witness` draws the shipped `witness_clerk` sprites.
const NIGHT3_SPRITE_IDS: Dictionary[StringName, StringName] = {
	&"witness": &"witness_clerk",
}
## Gameplay intent ids -> the art wind-up names shipped with Night 3.
const NIGHT3_WINDUP_INTENTS: Dictionary[StringName, StringName] = {
	&"witness_tape": &"witness_tape_line",
	&"witness_poke": &"witness_blot",
	&"repossessor_stamp": &"repossessor_swing",
	&"galley_wet_type": &"galley_press_type_line",
	&"auditor_row": &"auditor_ledger_row",
	&"auditor_closing_row": &"auditor_closing_bell",
	&"auditor_pen_snap": &"auditor_cosign",
}


## Sprite folder and frames name for a Night 3 gameplay enemy id.
static func night3_sprite_id(enemy_id: StringName) -> StringName:
	return NIGHT3_SPRITE_IDS.get(enemy_id, enemy_id)


## Art wind-up name for a Night 3 gameplay intent id, or the id itself.
static func night3_windup_intent(intent_id: StringName) -> StringName:
	return NIGHT3_WINDUP_INTENTS.get(intent_id, intent_id)


## The Auditor's SpriteFrames for `phase` (1 or 2), or null.
static func auditor_frames(phase: int) -> SpriteFrames:
	if phase < 1 or phase > AUDITOR_PHASES:
		return null
	return find(AUDITOR_FRAMES % ("auditor" if phase == 1 else "auditor_phase%d" % phase)) as SpriteFrames


## A Night 3 wind-up pose (`windup` once, then `idle` holding it), or null.
static func night3_windup(frames_name: StringName, intent_id: StringName) -> SpriteFrames:
	var frames_key: StringName = night3_sprite_id(frames_name)
	var art_intent: StringName = night3_windup_intent(intent_id)
	if not NIGHT3_WINDUPS.has(frames_key) or not NIGHT3_WINDUPS[frames_key].has(art_intent):
		return null
	var folder: String = "auditor" if String(frames_key).begins_with("auditor") else String(frames_key)
	return find(NIGHT3_WINDUP % [folder, frames_key, art_intent]) as SpriteFrames


## A Night 3 arena tile by name (NIGHT3_TILES), or null.
static func night3_tile(tile_name: StringName) -> Texture2D:
	if not NIGHT3_TILES.has(tile_name):
		return null
	return find(NIGHT3_TILE % tile_name) as Texture2D


## The Chancery Cut backdrop, or null.
static func night3_backdrop() -> Texture2D:
	return find(NIGHT3_BACKDROP) as Texture2D


## A Night 3 visual prop (`indemnity_padlock` or `red_tape_tether`), or null.
static func night3_art(art_name: StringName) -> Texture2D:
	if not NIGHT3_ART_NAMES.has(art_name):
		return null
	return find(NIGHT3_ART % art_name) as Texture2D


## The art name for StoryPanelData.art ("night3/intro_01"), or "" out of range.
static func night3_story_art(outro: bool, index: int) -> String:
	var count: int = NIGHT3_OUTRO_PANELS if outro else NIGHT3_INTRO_PANELS
	if index < 1 or index > count:
		return ""
	return NIGHT3_STORY_ART % ["outro" if outro else "intro", index]


## A Night 3 story panel (intro 1 to 4, outro 1 to 4), or null.
static func night3_story_panel(outro: bool, index: int) -> Texture2D:
	var art: String = night3_story_art(outro, index)
	if art == "":
		return null
	return find(STORY_ART % art) as Texture2D


## A Night 3 sound by name (NIGHT3_SOUNDS, such as "bosses/auditor_cosign"), or null.
static func night3_sound(sound_name: String) -> AudioStream:
	if not NIGHT3_SOUNDS.has(sound_name):
		return null
	return find(NIGHT3_SFX % sound_name) as AudioStream


## Combat stems and stings under assets/music/night3/. Stems share Night 1's 100 s loop.
const NIGHT3_MUSIC: String = "res://assets/music/night3/%s.ogg"
const NIGHT3_MUSIC_STEMS: Array[String] = ["ambience", "night", "boss", "peal"]
const NIGHT3_MUSIC_STINGS: Array[String] = ["phase_sting", "boss_defeated"]


## A Night 3 combat stem or sting (NIGHT3_MUSIC_STEMS, NIGHT3_MUSIC_STINGS), or null.
static func night3_music(track: String) -> AudioStream:
	if not NIGHT3_MUSIC_STEMS.has(track) and not NIGHT3_MUSIC_STINGS.has(track):
		return null
	return find(NIGHT3_MUSIC % track) as AudioStream


# --- Night 4: the Foundry Locks (guide section 40) --------------------------------
# Monster sprites load through enemy_frames(id), wind-up sounds through
# monster_windup_sound(monster, intent). Everything here is null when missing.

## Night 4 enemy ids with SpriteFrames at ENEMY_FRAMES (the Unrung's phase 2
## is in its folder: unrung_frames(phase)).
const NIGHT4_ENEMIES: Array[StringName] = [&"slag_hauler", &"riveter", &"kiln_toad", &"unrung"]
const UNRUNG_FRAMES: String = "res://assets/sprites/enemies/unrung/%s_frames.tres"
const UNRUNG_PHASES: int = 2
const NIGHT4_WINDUP: String = "res://assets/sprites/enemies/%s/windups/%s_%s.tres"
const NIGHT4_WINDUPS: Dictionary[StringName, Array] = {
	&"slag_hauler": [&"slag_hauler_charge", &"slag_hauler_dump"],
	&"riveter": [&"riveter_plate", &"riveter_hammer"],
	&"kiln_toad": [&"kiln_toad_vent", &"kiln_toad_slam"],
	&"unrung": [&"unrung_mould_pour"],
	&"unrung_phase2": [&"unrung_near_ring", &"unrung_far_ring"],
}
const NIGHT4_TILE: String = "res://assets/tiles/night4/%s.png"
const NIGHT4_TILES: Array[StringName] = [&"foundry_floor", &"steaming_canal", &"slag_tile", &"foundry_wall", &"lock_gate"]
const NIGHT4_BACKDROP: String = "res://assets/art/night4/backdrop.png"
const NIGHT4_ART: String = "res://assets/art/night4/%s.png"
const NIGHT4_ART_NAMES: Array[StringName] = [&"barnacle_shell", &"mould_crack"]
const NIGHT4_STORY_ART: String = "night4/%s_%02d"
const NIGHT4_INTRO_PANELS: int = 4
const NIGHT4_OUTRO_PANELS: int = 4
const NIGHT4_SFX: String = "res://assets/sfx/%s.wav"
const NIGHT4_SOUNDS: Array[String] = [
	"bosses/unrung_rise", "bosses/unrung_mould_shatter", "bosses/unrung_phase2",
	"bosses/unrung_near_ring", "bosses/unrung_far_ring", "bosses/unrung_slag_pour",
	"bosses/unrung_defeat", "bosses/unrung_approach",
	"enemies/slag_hauler_charge", "enemies/slag_hauler_dump", "enemies/slag_hauler_surface",
	"enemies/riveter_plate", "enemies/riveter_hammer", "enemies/riveter_surface",
	"enemies/kiln_toad_vent", "enemies/kiln_toad_slam", "enemies/kiln_toad_surface",
]
const NIGHT4_MUSIC: String = "res://assets/music/night4/%s.ogg"
const NIGHT4_MUSIC_STEMS: Array[String] = ["ambience", "night", "boss", "peal"]
const NIGHT4_MUSIC_STINGS: Array[String] = ["phase_sting", "boss_defeated"]
## Fight intent ids whose shipped wind-up files use the art-pass names.
const NIGHT4_WINDUP_INTENTS: Dictionary[StringName, StringName] = {
	&"hauler_charge": &"slag_hauler_charge",
	&"toad_fill": &"kiln_toad_slam",
	&"toad_steam": &"kiln_toad_vent",
	&"unrung_pour": &"unrung_mould_pour",
}


## The shipped wind-up name for a Night 4 fight intent, or the id unchanged.
static func night4_windup_intent(intent_id: StringName) -> StringName:
	return NIGHT4_WINDUP_INTENTS.get(intent_id, intent_id)


## The Unrung's SpriteFrames for `phase` (1 or 2), or null.
static func unrung_frames(phase: int) -> SpriteFrames:
	if phase < 1 or phase > UNRUNG_PHASES:
		return null
	return find(UNRUNG_FRAMES % ("unrung" if phase == 1 else "unrung_phase2")) as SpriteFrames


## A Night 4 wind-up pose (`windup` once, then `idle` holding it), or null.
static func night4_windup(frames_name: StringName, intent_id: StringName) -> SpriteFrames:
	var frames_key: StringName = frames_name
	if String(frames_name).begins_with("the_unrung"):
		frames_key = &"unrung_phase2" if String(frames_name).contains("phase") else &"unrung"
	var intent: StringName = night4_windup_intent(intent_id)
	if not NIGHT4_WINDUPS.has(frames_key) or not NIGHT4_WINDUPS[frames_key].has(intent):
		return null
	var folder: String = "unrung" if String(frames_key).begins_with("unrung") else String(frames_key)
	return find(NIGHT4_WINDUP % [folder, frames_key, intent]) as SpriteFrames


## A Night 4 arena tile by name (NIGHT4_TILES), or null.
static func night4_tile(tile_name: StringName) -> Texture2D:
	if not NIGHT4_TILES.has(tile_name):
		return null
	return find(NIGHT4_TILE % tile_name) as Texture2D


## The Foundry Locks backdrop, or null.
static func night4_backdrop() -> Texture2D:
	return find(NIGHT4_BACKDROP) as Texture2D


## A Night 4 accent (barnacle_shell, mould_crack), or null.
static func night4_art(art_name: StringName) -> Texture2D:
	if not NIGHT4_ART_NAMES.has(art_name):
		return null
	return find(NIGHT4_ART % art_name) as Texture2D


## The art name for StoryPanelData.art ("night4/intro_01"), or "" out of range.
static func night4_story_art(outro: bool, index: int) -> String:
	var count: int = NIGHT4_OUTRO_PANELS if outro else NIGHT4_INTRO_PANELS
	if index < 1 or index > count:
		return ""
	return NIGHT4_STORY_ART % ["outro" if outro else "intro", index]


## A Night 4 story panel (intro 1 to 4, outro 1 to 4), or null.
static func night4_story_panel(outro: bool, index: int) -> Texture2D:
	var art: String = night4_story_art(outro, index)
	if art == "":
		return null
	return find(STORY_ART % art) as Texture2D


## A Night 4 sound by name (NIGHT4_SOUNDS, such as "bosses/unrung_near_ring"), or null.
static func night4_sound(sound_name: String) -> AudioStream:
	if not NIGHT4_SOUNDS.has(sound_name):
		return null
	return find(NIGHT4_SFX % sound_name) as AudioStream


## A Night 4 music stem or sting by file stem, or null.
static func night4_music(track: String) -> AudioStream:
	if track not in NIGHT4_MUSIC_STEMS and track not in NIGHT4_MUSIC_STINGS and track not in ["intro", "approach"]:
		return null
	return find(NIGHT4_MUSIC % track) as AudioStream


# --- Night 5: the Constant (guide section 42) ------------------------------------
# Monster sprites load through enemy_frames(id), wind-up sounds through
# monster_windup_sound(monster, intent). Everything here is null when missing.

## Night 5 enemy ids with SpriteFrames at ENEMY_FRAMES (the Precentor's phases
## 2 and 3 are in his folder: precentor_frames(phase)).
const NIGHT5_ENEMIES: Array[StringName] = [&"hush_acolyte", &"leviathan_tendril", &"precentor"]
const PRECENTOR_FRAMES: String = "res://assets/sprites/enemies/precentor/%s_frames.tres"
const PRECENTOR_PHASES: int = 3
## Wind-up SpriteFrames (windup, then idle holding the pose): folder, frames name, intent.
const NIGHT5_WINDUP: String = "res://assets/sprites/enemies/%s/windups/%s_%s.tres"
## Sprite frames name -> its intents with a wind-up pose.
const NIGHT5_WINDUPS: Dictionary[StringName, Array] = {
	&"hush_acolyte": [&"detune", &"call_the_deep"],
	&"leviathan_tendril": [&"tendril_slam", &"tendril_sweep"],
	&"precentor": [&"precentor_downbeat", &"precentor_detune", &"precentor_choir_chord"],
	&"precentor_phase2": [&"precentor_downbeat", &"precentor_detune", &"precentor_choir_chord"],
	&"precentor_phase3": [&"precentor_downbeat", &"precentor_detune", &"precentor_choir_chord"],
}
## Arena hex tiles, 256 x 296 PNG at 2x on the hex canvas (draw at 0.5).
const NIGHT5_TILE: String = "res://assets/tiles/night5/%s.png"
const NIGHT5_TILES: Array[StringName] = [&"tower_stone", &"moat_canal", &"bell_pillar", &"tower_parapet"]
## The arena backdrop, 1920 x 1080, behind the board.
const NIGHT5_BACKDROP: String = "res://assets/art/night5/backdrop.png"
## Tuning Weights, Leviathan eyes and the Detune fork, under assets/art/night5.
const NIGHT5_ART: String = "res://assets/art/night5/%s.png"
const NIGHT5_ARTS: Array[StringName] = [
	&"brass_weight", &"iron_weight",
	&"leviathan_eye_closed", &"leviathan_eye_half", &"leviathan_eye_wide",
	&"detune_fork_icon",
]
## Story panels: "intro" or "outro", 1-based index.
const NIGHT5_STORY_ART: String = "night5/%s_%02d"
const NIGHT5_INTRO_PANELS: int = 4
const NIGHT5_OUTRO_PANELS: int = 4
## Night 5 sounds under assets/sfx (bosses/, enemies/ and props/).
const NIGHT5_SFX: String = "res://assets/sfx/%s.wav"
const NIGHT5_SOUNDS: Array[String] = [
	"bosses/precentor_rise", "bosses/precentor_phase2", "bosses/precentor_phase3",
	"bosses/precentor_downbeat", "bosses/precentor_detune", "bosses/precentor_choir_chord",
	"bosses/precentor_defeat", "bosses/precentor_approach",
	"bosses/leviathan_surge", "bosses/leviathan_eye_close",
	"enemies/hush_acolyte_detune", "enemies/hush_acolyte_call_deep", "enemies/hush_acolyte_surface",
	"enemies/leviathan_tendril_slam", "enemies/leviathan_tendril_sweep", "enemies/leviathan_tendril_surface",
	"props/tuning_weight_clang",
]
## Combat stems and one-shot stings under assets/music/night5.
const NIGHT5_MUSIC: String = "res://assets/music/night5/%s.ogg"
const NIGHT5_MUSIC_CUES: Array[StringName] = [
	&"intro", &"approach", &"ambience", &"night", &"boss", &"peal", &"phase_sting", &"boss_defeated",
]
const NIGHT5_LOOPING_MUSIC: Array[StringName] = [&"ambience", &"night", &"boss", &"peal"]


## The Precentor's SpriteFrames for `phase` (1 to 3), or null.
static func precentor_frames(phase: int) -> SpriteFrames:
	if phase < 1 or phase > PRECENTOR_PHASES:
		return null
	return find(PRECENTOR_FRAMES % ("precentor" if phase == 1 else "precentor_phase%d" % phase)) as SpriteFrames


## Art wind-up name for a Night 5 gameplay intent. night5_art.tres "windup"
## points precentor_hush at precentor_choir_chord and the other fight ids at
## the pose that was drawn for them. An id with no alias is itself.
static func night5_windup_intent(intent_id: StringName) -> StringName:
	var named: String = String(NightArt.intent_art(intent_id).get("windup", ""))
	if named != "":
		return StringName(named)
	return intent_id


## A Night 5 wind-up pose (`windup` once, then `idle` holding it), or null.
static func night5_windup(frames_name: StringName, intent_id: StringName) -> SpriteFrames:
	var art_intent: StringName = night5_windup_intent(intent_id)
	if not NIGHT5_WINDUPS.has(frames_name) or not NIGHT5_WINDUPS[frames_name].has(art_intent):
		return null
	var folder: String = "precentor" if String(frames_name).begins_with("precentor") else String(frames_name)
	return find(NIGHT5_WINDUP % [folder, frames_name, art_intent]) as SpriteFrames


## A Night 5 arena tile by name (NIGHT5_TILES), or null.
static func night5_tile(tile_name: StringName) -> Texture2D:
	if not NIGHT5_TILES.has(tile_name):
		return null
	return find(NIGHT5_TILE % tile_name) as Texture2D


## The Constant tower backdrop, or null.
static func night5_backdrop() -> Texture2D:
	return find(NIGHT5_BACKDROP) as Texture2D


## A Night 5 painting by name (NIGHT5_ARTS: Weights, eyes, Detune fork), or null.
static func night5_art(art_name: StringName) -> Texture2D:
	if not NIGHT5_ARTS.has(art_name):
		return null
	return find(NIGHT5_ART % art_name) as Texture2D


## The art name for StoryPanelData.art ("night5/intro_01"), or "" out of range.
static func night5_story_art(outro: bool, index: int) -> String:
	var count: int = NIGHT5_OUTRO_PANELS if outro else NIGHT5_INTRO_PANELS
	if index < 1 or index > count:
		return ""
	return NIGHT5_STORY_ART % ["outro" if outro else "intro", index]


## A Night 5 story panel (intro 1 to 4, outro 1 to 4), or null.
static func night5_story_panel(outro: bool, index: int) -> Texture2D:
	var art: String = night5_story_art(outro, index)
	if art == "":
		return null
	return find(STORY_ART % art) as Texture2D


## A Night 5 sound by name (NIGHT5_SOUNDS, such as "props/tuning_weight_clang"), or null.
static func night5_sound(sound_name: String) -> AudioStream:
	if not NIGHT5_SOUNDS.has(sound_name):
		return null
	return find(NIGHT5_SFX % sound_name) as AudioStream


## A Night 5 music cue (NIGHT5_MUSIC_CUES), or null. Combat stems loop.
static func night5_music(cue: StringName) -> AudioStream:
	if not NIGHT5_MUSIC_CUES.has(cue):
		return null
	return find(NIGHT5_MUSIC % cue) as AudioStream


# --- Screen backdrops and banners (art guide section 43) -------------------------
# Painted 1920 x 1080 PNG backdrops and transparent ornamental banners.
# Every accessor returns null when AssetLookup.enabled is false or the file
# is missing; the caller keeps its plain panel or layered SVG fallback.

const SCREEN_ART: String = "res://assets/art/screens/%s.png"
const SCREEN_BACKDROPS: Array[StringName] = [
	&"title_backdrop", &"long_night_rest_backdrop", &"victory_backdrop", &"defeat_backdrop",
]
const SCREEN_BANNERS: Array[StringName] = [
	&"long_night_rest_banner", &"victory_banner", &"defeat_banner",
]
const SCREEN_BACKDROP_SIZE: Vector2 = Vector2(1920, 1080)


## A screen painting by file stem (SCREEN_BACKDROPS or SCREEN_BANNERS), or null.
static func screen_art(stem: StringName) -> Texture2D:
	if stem == &"":
		return null
	if not SCREEN_BACKDROPS.has(stem) and not SCREEN_BANNERS.has(stem):
		return null
	return find(SCREEN_ART % stem) as Texture2D


## Title screen: Lockhaven canals at night, 1920 x 1080, or null.
static func title_backdrop() -> Texture2D:
	return screen_art(&"title_backdrop")


## Long Night Rest sanctuary between Endless Watches, or null.
## The Long Night Rest screen reads this; it is not wired here.
static func long_night_rest_backdrop() -> Texture2D:
	return screen_art(&"long_night_rest_backdrop")


## Ornamental header for the Long Night Rest screen, or null.
static func long_night_rest_banner() -> Texture2D:
	return screen_art(&"long_night_rest_banner")


## Dawn over calm Lockhaven canals after a win, or null.
static func victory_backdrop() -> Texture2D:
	return screen_art(&"victory_backdrop")


## Ornamental victory header, or null.
static func victory_banner() -> Texture2D:
	return screen_art(&"victory_banner")


## Rain, extinguished lamps and a rising tide after a loss, or null.
static func defeat_backdrop() -> Texture2D:
	return screen_art(&"defeat_backdrop")


## Ornamental defeat header, or null.
static func defeat_banner() -> Texture2D:
	return screen_art(&"defeat_banner")


## Victory or defeat backdrop for a fight or night outcome, or null.
static func outcome_backdrop(won: bool) -> Texture2D:
	return victory_backdrop() if won else defeat_backdrop()


## Victory or defeat banner for a fight or night outcome, or null.
static func outcome_banner(won: bool) -> Texture2D:
	return victory_banner() if won else defeat_banner()


