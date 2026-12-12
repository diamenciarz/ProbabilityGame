extends SceneTree
## Renders a sample Brewery Wharves map with the Night 2 TileSet to /tmp/night2_map.png
## for the mockup (docs/art/mockups/brewery_wharves.png).
## Run: xvfb-run -a godot --rendering-driver opengl3 -s tools/art/render_night2_map.gd

const TILESET: String = "res://assets/tiles/night2/brewery_wharves_tileset.tres"
const COLS: int = 11
const ROWS: int = 7

var _names: Dictionary[String, Array] = {}


func _initialize() -> void:
	var ts: TileSet = load(TILESET) as TileSet
	for i: int in ts.get_source_count():
		var sid: int = ts.get_source_id(i)
		var atlas: TileSetAtlasSource = ts.get_source(sid) as TileSetAtlasSource
		for k: int in atlas.get_tiles_count():
			var c: Vector2i = atlas.get_tile_id(k)
			_names[String(atlas.get_tile_data(c, 0).get_custom_data("name"))] = [sid, c]
	root.size = Vector2i(1400, 900)
	var world: Node2D = Node2D.new()
	world.scale = Vector2(0.5, 0.5)
	world.position = Vector2(64, 100)
	root.add_child(world)
	var ground: TileMapLayer = _layer(world, ts, "Ground")
	var edges_a: TileMapLayer = _layer(world, ts, "EdgesA")
	var edges_b: TileMapLayer = _layer(world, ts, "EdgesB")
	var hazards: TileMapLayer = _layer(world, ts, "Hazards")
	var light: TileMapLayer = _layer(world, ts, "Light")
	var mat: CanvasItemMaterial = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = mat
	var things: TileMapLayer = _layer(world, ts, "Things")
	things.y_sort_enabled = true
	for r: int in ROWS:
		for c: int in COLS:
			var name: String = "brewery_cobbles_a" if (r + c) % 3 else "brewery_cobbles_b"
			if r == 1 and c == 5:
				name = "brewery_cobbles_drain"
			if r >= 3:
				name = ["wharf_planks_a", "wharf_planks_b", "wharf_planks_wet"][(c + r) % 3] if r <= 4 else "canal_water"
			if r == 6 and c == 5:
				name = "canal_wellspring"
			_put(ground, Vector2i(c, r), name)
			if r == 4:
				_put(edges_a, Vector2i(c, r), "quay_edge_se")
				_put(edges_b, Vector2i(c, r), "quay_edge_sw")
	_put(hazards, Vector2i(3, 3), "overlay_beer_spill")
	_put(hazards, Vector2i(4, 2), "overlay_beer_spill")
	_put(hazards, Vector2i(7, 4), "overlay_foam")
	for spot: Array in [[Vector2i(1, 1), "vat"], [Vector2i(8, 1), "vat"], [Vector2i(4, 1), "barrels"], [Vector2i(6, 2), "barrels"],
			[Vector2i(2, 2), "gas_lamp"], [Vector2i(9, 3), "gas_lamp"], [Vector2i(6, 4), "brazier"], [Vector2i(1, 4), "mooring_post"],
			[Vector2i(4, 4), "mooring_post"], [Vector2i(10, 4), "prop_crane"], [Vector2i(2, 0), "prop_warehouse"], [Vector2i(7, 0), "prop_warehouse"]]:
		_put(things, spot[0], spot[1])
	for spot: Array in [[Vector2i(2, 2), "light_gas_lamp"], [Vector2i(9, 3), "light_gas_lamp"], [Vector2i(6, 4), "light_brazier"]]:
		_put(light, spot[0], spot[1])
	for u: Array in [[Vector2i(3, 5), "enemies/dredger"], [Vector2i(7, 2), "enemies/bell_jar_abbess"], [Vector2i(5, 3), "heroes/stoker"],
			[Vector2i(3, 4), "heroes/kitchen_witch"], [Vector2i(8, 5), "enemies/spawnling"]]:
		var id: String = String(u[1]).get_file()
		var tex: Texture2D = load("res://assets/sprites/%s/%s_idle_0.png" % [u[1], id]) as Texture2D
		var s: Sprite2D = Sprite2D.new()
		s.texture = tex
		s.offset = Vector2(0, -84)
		s.position = ground.map_to_local(u[0])
		things.add_child(s)
	var tint: CanvasModulate = CanvasModulate.new()
	tint.color = Color(0.82, 0.84, 0.95)
	root.add_child(tint)
	RenderingServer.set_default_clear_color(Color("#0E1420"))
	for i: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("/tmp/night2_map.png")
	print("map rendered")
	quit()


func _layer(parent: Node, ts: TileSet, layer_name: String) -> TileMapLayer:
	var l: TileMapLayer = TileMapLayer.new()
	l.name = layer_name
	l.tile_set = ts
	parent.add_child(l)
	return l


func _put(layer: TileMapLayer, cell: Vector2i, name: String) -> void:
	var at: Array = _names[name]
	layer.set_cell(cell, int(at[0]), at[1])
