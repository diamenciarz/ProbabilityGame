extends GutTest


func test_neighbors_are_six_distinct_hexes_at_distance_one() -> void:
	var origin: HexCoord = HexCoord.new(2, -1)
	var seen: Dictionary = {}
	for n: HexCoord in origin.neighbors():
		assert_eq(origin.distance_to(n), 1, "neighbor %s" % n)
		seen[n.to_vector()] = true
	assert_eq(seen.size(), 6)


func test_neighbor_direction_wraps() -> void:
	var h: HexCoord = HexCoord.new(0, 0)
	assert_true(h.neighbor(6).equals(h.neighbor(0)))
	assert_true(h.neighbor(-1).equals(h.neighbor(5)))


func test_distance() -> void:
	var a: HexCoord = HexCoord.new(0, 0)
	assert_eq(a.distance_to(a), 0)
	assert_eq(a.distance_to(HexCoord.new(3, 0)), 3)
	assert_eq(a.distance_to(HexCoord.new(0, -4)), 4)
	assert_eq(a.distance_to(HexCoord.new(2, -5)), 5)
	assert_eq(HexCoord.new(-2, 3).distance_to(HexCoord.new(1, -1)), 4)
	assert_eq(HexCoord.new(1, 2).distance_to(HexCoord.new(-3, 1)), HexCoord.new(-3, 1).distance_to(HexCoord.new(1, 2)))


func test_cube_coordinate_sums_to_zero() -> void:
	var h: HexCoord = HexCoord.new(3, -7)
	assert_eq(h.q + h.r + h.s(), 0)


func test_to_pixel_pointy_top_128px() -> void:
	assert_eq(HexCoord.new(0, 0).to_pixel(), Vector2.ZERO)
	# East neighbor is exactly one hex width to the right.
	assert_almost_eq(HexCoord.new(1, 0).to_pixel(), Vector2(128.0, 0.0), Vector2(0.001, 0.001))
	# Next row is offset half a hex and 0.75 hex heights down.
	var row_y: float = 128.0 / sqrt(3.0) * 1.5
	assert_almost_eq(HexCoord.new(0, 1).to_pixel(), Vector2(64.0, row_y), Vector2(0.001, 0.001))
	assert_almost_eq(HexCoord.new(-1, 2).to_pixel(), Vector2(0.0, row_y * 2.0), Vector2(0.001, 0.001))


func test_hex_constants() -> void:
	assert_eq(HexCoord.HEX_WIDTH, 128.0)
	assert_almost_eq(HexCoord.HEX_HEIGHT, 147.8, 0.1)


func test_pixel_round_trip() -> void:
	for q: int in range(-5, 6):
		for r: int in range(-5, 6):
			var h: HexCoord = HexCoord.new(q, r)
			assert_true(HexCoord.from_pixel(h.to_pixel()).equals(h), "round trip %s" % h)


func test_from_pixel_inside_hex_stays_in_hex() -> void:
	var h: HexCoord = HexCoord.new(2, -3)
	var center: Vector2 = h.to_pixel()
	# Points just inside the inscribed circle (radius 64) all map back to h.
	for i: int in 12:
		var offset: Vector2 = Vector2.from_angle(TAU * float(i) / 12.0) * 60.0
		assert_true(HexCoord.from_pixel(center + offset).equals(h), "offset %s" % offset)


func test_from_pixel_across_edge_is_neighbor() -> void:
	var h: HexCoord = HexCoord.new(0, 0)
	var east: Vector2 = h.to_pixel() + Vector2(70.0, 0.0)
	assert_true(HexCoord.from_pixel(east).equals(HexCoord.new(1, 0)))
