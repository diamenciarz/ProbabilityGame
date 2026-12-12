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
