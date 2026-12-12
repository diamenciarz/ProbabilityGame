extends SceneTree
## Builds res://assets/tiles/night2/brewery_wharves_tileset.tres from the atlases
## and catalogue that tools/art/gen_night2_tiles.py --pack writes.
## Run: godot --headless --import && godot --headless -s tools/art/build_night2_tileset.gd

const DIR: String = "res://assets/tiles/night2/"
const CATALOGUE: String = DIR + "brewery_wharves_tiles.json"
const OUT: String = DIR + "brewery_wharves_tileset.tres"


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOGUE))
	var ts: TileSet = TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_HEXAGON
	ts.tile_layout = TileSet.TILE_LAYOUT_STACKED
	ts.tile_offset_axis = TileSet.TILE_OFFSET_AXIS_HORIZONTAL  # pointy-top hexes
	var size: Array = data["tile_size"]
	ts.tile_size = Vector2i(int(size[0]), int(size[1]))
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "name")
	ts.set_custom_data_layer_type(0, TYPE_STRING)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(1, "cell")
	ts.set_custom_data_layer_type(1, TYPE_STRING)
	for src: Dictionary in data["sources"]:
		var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
		atlas.resource_name = String(src["kind"])
		atlas.texture = load(String(src["texture"])) as Texture2D
		var region: Array = src["region"]
		atlas.texture_region_size = Vector2i(int(region[0]), int(region[1]))
		ts.add_source(atlas, int(src["id"]))
		for t: Dictionary in src["tiles"]:
			var coords: Vector2i = Vector2i(int(t["coords"][0]), int(t["coords"][1]))
			atlas.create_tile(coords)
			var td: TileData = atlas.get_tile_data(coords, 0)
			td.set_custom_data("name", String(t["name"]))
			td.set_custom_data("cell", String(t["cell"]))
			if int(region[1]) > int(size[1]):
				# Big props and light pools: the base at (256, 380) sits on the hex centre.
				td.texture_origin = Vector2i(0, 380 - int(region[1]) / 2)
	var err: Error = ResourceSaver.save(ts, OUT)
	print("tileset written: %s (%s)" % [OUT, error_string(err)])
	quit(0 if err == OK else 1)
