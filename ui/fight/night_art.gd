class_name NightArt
extends Resource
## The art lookup table for one night's monsters: every intent id and boss
## phase id in its data/enemies/*.tres, mapped to telegraph, VFX, SFX, sprite
## and music files (docs/art/asset-manifest.md, "Night 1 wiring"). Values are
## names under AssetLookup's folders (telegraphs, vfx, sfx, hud) or full
## res:// paths. A missing entry or file just means the generic art is used.
##
## Intent keys: hex_outline, hex_fill, centre (drawn on the hex the marked
## hexes surround), badge_ring (drawn around the order badge), declare_sfx,
## resolve_vfx, resolve_sfx, aim ("line": at the owner, turned down the line;
## "centre": at the middle of the hit hexes).
## Phase keys: frames, icon, enter_vfx, enter_sfx, sting, music (the music
## layer for the phase: "boss" or "peal").
## Enemy keys: surface_vfx, surface_sfx, burst_vfx, burst_sfx, swell_vfx,
## swell_sfx, death_vfx, death_sfx, death_sting, footprint, split_vfx, split_sfx
## (Head of Froth). Rolling-shot intents (the Vat-Mother's keg) add launch_sfx,
## hit_sfx, wall_sfx and turn_sfx.
## Old Gloam's bell heart (art guide section 16.2): clapper, clapper_strike_l,
## clapper_strike_r (SpriteFrames, about 120 ms), clapper_strike_sfx and its
## _l / _r variants, clapper_fallback_sfx, gloam_icon, gloam_icon_clapper, plus
## the values clapper_pivot, clapper_rim_degrees and gloam_icon_pivot. Each
## phase entry carries clapper_hinge, the hinge pixel on that phase's frames.

const PATH: String = "res://data/art/night%d_art.tres"
## Keys whose values name files, and the AssetLookup folder each lives in.
const KINDS: Dictionary[String, String] = {
	"hex_outline": "telegraph", "hex_fill": "telegraph", "centre": "telegraph", "badge_ring": "telegraph",
	"footprint": "telegraph", "declare_sfx": "sfx", "resolve_sfx": "sfx", "enter_sfx": "sfx", "surface_sfx": "sfx",
	"burst_sfx": "sfx", "swell_sfx": "sfx", "death_sfx": "sfx", "resolve_vfx": "vfx", "enter_vfx": "vfx",
	"surface_vfx": "vfx", "burst_vfx": "vfx", "swell_vfx": "vfx", "death_vfx": "vfx", "icon": "hud",
	"frames": "path", "sting": "path", "death_sting": "path",
	"clapper": "path", "clapper_strike_l": "path", "clapper_strike_r": "path", "clapper_strike_sfx": "sfx",
	"clapper_strike_sfx_l": "sfx", "clapper_strike_sfx_r": "sfx", "clapper_fallback_sfx": "sfx",
	"gloam_icon": "hud", "gloam_icon_clapper": "hud",
	"launch_sfx": "sfx", "hit_sfx": "sfx", "wall_sfx": "sfx", "turn_sfx": "sfx",
	"split_vfx": "vfx", "split_sfx": "sfx",
}
## If a key's file is missing, find_in() tries the key named here next.
const FALLBACKS: Dictionary[String, String] = {
	"clapper_strike_sfx_l": "clapper_strike_sfx", "clapper_strike_sfx_r": "clapper_strike_sfx",
	"clapper_strike_sfx": "clapper_fallback_sfx",
}

@export var night: int = 1
@export var intents: Dictionary[StringName, Dictionary] = {}
@export var phases: Dictionary[StringName, Dictionary] = {}
@export var enemies: Dictionary[StringName, Dictionary] = {}
## Music stems by layer (ambience, night, boss, peal): full res:// paths.
@export var music: Dictionary[String, String] = {}

static var _loaded: Dictionary[int, NightArt] = {}


## The table for night `n`, or null if there is none.
static func for_night(n: int) -> NightArt:
	if not _loaded.has(n):
		var path: String = PATH % n
		_loaded[n] = load(path) as NightArt if ResourceLoader.exists(path) else null
	return _loaded[n]


## Every table that exists for nights 1 to 5. A missing night is skipped, so
## Night 4 art still loads when Night 3's table is not on disk yet.
static func all() -> Array[NightArt]:
	var out: Array[NightArt] = []
	for n: int in range(1, 6):
		var table: NightArt = for_night(n)
		if table != null:
			out.append(table)
	return out


## The entry for an intent id from any night's table, or an empty Dictionary.
static func intent_art(id: StringName) -> Dictionary:
	for t: NightArt in all():
		if t.intents.has(id):
			return t.intents[id]
	return {}


static func phase_art(id: StringName) -> Dictionary:
	for t: NightArt in all():
		if t.phases.has(id):
			return t.phases[id]
	return {}


static func enemy_art(id: StringName) -> Dictionary:
	for t: NightArt in all():
		if t.enemies.has(id):
			return t.enemies[id]
	return {}


## The res:// path a table value names, by its key.
static func resolve(key: String, value: String) -> String:
	if value.begins_with("res://"):
		return value
	match KINDS.get(key, ""):
		"telegraph":
			return AssetLookup.TELEGRAPHS % value
		"sfx":
			return AssetLookup.SFX % value
		"vfx":
			return AssetLookup.VFX % value
		"hud":
			return AssetLookup.HUD % value
	return value


## The loaded resource a table value names, or null.
static func find(key: String, value: String) -> Resource:
	if value.is_empty():
		return null
	return AssetLookup.find(resolve(key, value))


## The resource an entry names under `key`, following FALLBACKS while a file is
## missing; null if nothing in the chain exists (the art is then left out).
static func find_in(entry: Dictionary, key: String) -> Resource:
	var k: String = key
	while not k.is_empty():
		var res: Resource = find(k, String(entry.get(k, "")))
		if res != null:
			return res
		k = FALLBACKS.get(k, "")
	return null


## Every file the table names that does not exist, as "section/id/key: path".
func missing() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for section: String in ["intents", "phases", "enemies"]:
		var entries: Dictionary[StringName, Dictionary] = get(section)
		for id: StringName in entries:
			var entry: Dictionary = entries[id]
			for key: String in entry:
				if not KINDS.has(key):
					continue
				var path: String = resolve(key, String(entry[key]))
				if not ResourceLoader.exists(path):
					out.append("%s/%s/%s: %s" % [section, id, key, path])
	for layer: String in music:
		if not ResourceLoader.exists(music[layer]):
			out.append("music/%s: %s" % [layer, music[layer]])
	return out
