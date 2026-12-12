extends GutTest
## The Night 2 Brewery Wharves tileset loads headless: a pointy-top hex TileSet at
## 2x, every tile named and tagged with the rules cell it stands for, and every
## single-tile PNG in place (docs/art/asset-manifest.md, art guide section 19).

const DIR: String = "res://assets/tiles/night2/"
const TILESET: String = DIR + "brewery_wharves_tileset.tres"
const CELLS: Array[String] = ["street", "canal", "wellspring", "wall", "hazard", "edge", "prop", "light"]
const REQUIRED: Array[String] = [
	"wharf_planks_a", "brewery_cobbles_a", "canal_water", "canal_wellspring", "vat", "barrels", "mooring_post",
	"overlay_beer_spill", "overlay_foam", "prop_crane", "prop_warehouse", "gas_lamp", "brazier", "light_gas_lamp", "light_brazier",
	"quay_edge_ne", "quay_edge_e", "quay_edge_se", "quay_edge_sw", "quay_edge_w", "quay_edge_nw",
]


func _tiles(ts: TileSet) -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	for i: int in ts.get_source_count():
		var sid: int = ts.get_source_id(i)
		var atlas: TileSetAtlasSource = ts.get_source(sid) as TileSetAtlasSource
		for k: int in atlas.get_tiles_count():
			var c: Vector2i = atlas.get_tile_id(k)
			var td: TileData = atlas.get_tile_data(c, 0)
			out[String(td.get_custom_data("name"))] = {"source": sid, "coords": c, "cell": String(td.get_custom_data("cell")), "region": atlas.texture_region_size}
	return out


func test_tileset_is_a_pointy_top_hex_set_at_2x() -> void:
	var ts: TileSet = load(TILESET) as TileSet
	assert_not_null(ts)
	assert_eq(ts.tile_shape, TileSet.TILE_SHAPE_HEXAGON)
	assert_eq(ts.tile_offset_axis, TileSet.TILE_OFFSET_AXIS_HORIZONTAL, "pointy-top")
	assert_eq(ts.tile_size, Vector2i(256, 296))
	for i: int in ts.get_source_count():
		var atlas: TileSetAtlasSource = ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
		assert_not_null(atlas.texture, atlas.resource_name)


func test_every_tile_is_named_tagged_and_has_its_png() -> void:
	var tiles: Dictionary[String, Dictionary] = _tiles(load(TILESET) as TileSet)
	for name: String in REQUIRED:
		assert_true(tiles.has(name), name)
	for name: String in tiles:
		var t: Dictionary = tiles[name]
		assert_true(CELLS.has(String(t["cell"])), "%s cell %s" % [name, t["cell"]])
		var tex: Texture2D = load(DIR + name + ".png") as Texture2D
		assert_not_null(tex, name)
		if tex != null:
			assert_eq(Vector2i(tex.get_size()), t["region"] as Vector2i, "%s size" % name)


func test_hex_tiles_and_props_keep_the_shared_canvases() -> void:
	var tiles: Dictionary[String, Dictionary] = _tiles(load(TILESET) as TileSet)
	for name: String in tiles:
		var region: Vector2i = tiles[name]["region"]
		if name.begins_with("prop_") or name.begins_with("light_"):
			assert_eq(region, Vector2i(512, 592), name)
		else:
			assert_eq(region, Vector2i(256, 296), name)


func test_tilemap_layer_places_every_tile() -> void:
	var ts: TileSet = load(TILESET) as TileSet
	var layer: TileMapLayer = TileMapLayer.new()
	layer.tile_set = ts
	add_child_autofree(layer)
	var tiles: Dictionary[String, Dictionary] = _tiles(ts)
	var x: int = 0
	for name: String in tiles:
		layer.set_cell(Vector2i(x, 0), int(tiles[name]["source"]), tiles[name]["coords"])
		assert_eq(String(layer.get_cell_tile_data(Vector2i(x, 0)).get_custom_data("name")), name)
		x += 1
	assert_almost_eq(layer.map_to_local(Vector2i(0, 1)).y - layer.map_to_local(Vector2i(0, 0)).y, 222.0, 0.5, "rows 3/4 of a hex apart")
