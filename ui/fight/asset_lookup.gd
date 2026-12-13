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
const CLASS_POSE: String = "res://assets/sprites/classes/%s/pose.png"
const TABLE_SURFACE: String = "res://assets/ui/table/table_surface.png"
const DICE_SPOT: String = "res://assets/ui/table/dice_spot_%s.svg"
const DICE_SPOT_FALLBACK: String = "res://assets/ui/table/dice_spot.svg"
const DIE_LANDED: String = "res://assets/dice/%s/landed.png"
const DIE_TUMBLE: String = "res://assets/dice/%s/tumble_%d.png"
const DIE_FRAMES: String = "res://assets/dice/%s/%s_frames.tres"
const DIE_FACE: String = "res://assets/dice/faces/%s.svg"
const DICE_SOUND: String = "res://assets/sfx/dice/%s_%s_%d.wav"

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

## Tabletop HUD (art guide section 21). Dice sprites are 160 x 160 at 2x with
## the die's centre at the canvas centre; face icons are 80 x 80 at 2x and go
## centred on the die, upright. Draw both at DIE_ART_SCALE.
const DIE_ART_SCALE: float = 0.5
const DIE_TUMBLE_FRAMES: int = 4
## The tumble is 4 frames at 8 fps, then the landed frame and its face.
const DIE_TUMBLE_SECONDS: float = 0.5
## Variants per material and sound kind (&"tumble" or &"land").
const DICE_SOUND_VARIANTS: int = 3
## Die id -> material (art guide section 9); names the dice sounds.
const DIE_MATERIAL: Dictionary[StringName, StringName] = {
	&"cog_d4": &"iron",
	&"brass_d6": &"brass",
	&"copper_d8": &"copper",
	&"witchbone_d10": &"bone",
	&"moon_d12": &"moonstone",
	&"bent_coin_d2": &"coin",
}
## Played when a die has no face icon or sound of its own.
const DICE_SOUND_FALLBACK: Dictionary[StringName, String] = {&"tumble": "dice_roll", &"land": "dice_land"}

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
	return find(ENEMY_FRAMES % [enemy_id, enemy_id]) as SpriteFrames


static func telegraph(file: String) -> Texture2D:
	return find(TELEGRAPHS % file) as Texture2D


static func tile(file: String) -> Texture2D:
	return find(TILES % file) as Texture2D


static func hud(file: String) -> Texture2D:
	return find(HUD % file) as Texture2D


static func icon(file: String) -> Texture2D:
	return find(ICONS % file) as Texture2D


static func vfx(file: String) -> PackedScene:
	return find(VFX % file) as PackedScene


static func label_settings(file: String) -> LabelSettings:
	return find(VFX_LABELS % file) as LabelSettings


static func sfx(file: String) -> AudioStream:
	return find(SFX % file) as AudioStream


## The painted panel for picture `index` (from 0) of story sequence
## `sequence_id`, or null (the screen then shows the picture's description).
static func story_panel(sequence_id: StringName, index: int) -> Texture2D:
	var path: String = story_panel_path(sequence_id, index)
	return find(path) as Texture2D if path != "" else null


## The res:// path that panel would have, or "" for a sequence with no art.
static func story_panel_path(sequence_id: StringName, index: int) -> String:
	if not STORY_SEQUENCES.has(sequence_id):
		return ""
	var entry: Array = STORY_SEQUENCES[sequence_id]
	return STORY_PANEL % [str(entry[0]), int(entry[1]) + index]


## A class's showcase pose (feet at POSE_FEET), or null.
static func class_pose(class_id: StringName) -> Texture2D:
	return find(CLASS_POSE % class_id) as Texture2D


## The tabletop strip under the hand: 1920 x 320, seamless left to right, so
## it can tile (texture repeat) or stretch. Null if missing.
static func table_surface() -> Texture2D:
	return find(TABLE_SURFACE) as Texture2D


## A dice group's marked spot on the table (240 x 240), or the plain spot for
## a group without its own sigil, or null.
static func dice_spot(group_id: StringName) -> Texture2D:
	var own: Texture2D = find(DICE_SPOT % group_id) as Texture2D
	return own if own != null else find(DICE_SPOT_FALLBACK) as Texture2D


## A die's landed body (no face; the face icon goes on top), or null.
static func die_body(die_id: StringName) -> Texture2D:
	return find(DIE_LANDED % die_id) as Texture2D


## Tumble frame `index` (0 to DIE_TUMBLE_FRAMES - 1) of a die, or null.
static func die_tumble(die_id: StringName, index: int) -> Texture2D:
	return find(DIE_TUMBLE % [die_id, index]) as Texture2D


## SpriteFrames with "tumble" (4 frames, 8 fps, once) and "landed", or null.
static func die_frames(die_id: StringName) -> SpriteFrames:
	return find(DIE_FRAMES % [die_id, die_id]) as SpriteFrames


## The face icon file name for a face: pips_N, essence_<element> (essence when
## unattuned), motion, ward, star, crack or blank.
static func face_id_for(face: Face) -> String:
	match face.kind:
		Face.Kind.PIPS:
			return "pips_%d" % face.pips
		Face.Kind.ESSENCE:
			return "essence_%s" % face.element if face.element != &"" else "essence"
		Face.Kind.MOTION:
			return "motion"
		Face.Kind.WARD:
			return "ward"
		Face.Kind.STAR:
			return "star"
		Face.Kind.CRACK:
			return "crack"
	return "blank"


## The icon for a face id, falling back from an element's Essence to the plain
## Essence icon; null for anything else missing (the HUD then writes the face).
static func die_face(face_id: String) -> Texture2D:
	var tex: Texture2D = find(DIE_FACE % face_id) as Texture2D
	if tex == null and face_id.begins_with("essence_"):
		tex = find(DIE_FACE % "essence") as Texture2D
	return tex


## A tumble or landing sound for a die: variant 1 to DICE_SOUND_VARIANTS of
## its material (pick one at random each roll), else the generic dice sound.
static func dice_sound(die_id: StringName, kind: StringName, variant: int) -> AudioStream:
	var material: StringName = DIE_MATERIAL.get(die_id, &"")
	var v: int = clampi(variant, 1, DICE_SOUND_VARIANTS)
	var own: AudioStream = null
	if material != &"":
		own = find(DICE_SOUND % [material, kind, v]) as AudioStream
	if own != null:
		return own
	return sfx(DICE_SOUND_FALLBACK.get(kind, "dice_land"))
