class_name BoardView
extends Node2D
## The hex board of one fight: tiles from the arena, butter and terrain,
## highlights, enemy telegraphs, units, damage numbers and VFX, and the
## camera (zoom, edge pan, arena clamp). It reads the Battle and never changes it.

const IMPACT_SECONDS: float = 0.3
## One hex of a path, at the 2x art scale. Pivot is the left end of the step.
const PATH_SCALE: float = 0.5
## "+N" size, and the slot on bump_*.svg (circle at (104, 22) of 128, halved).
const BUMP_LABEL_SIZE: int = 14
const BUMP_SLOT: Vector2 = Vector2(20, -21)
## Procedural line, half of the 2x SVG (9 px stroke, 16 px ink, dash 30 gap 16).
const PATH_STROKE: float = 4.5
const PATH_INK: float = 8.0
const PATH_DASH: float = 15.0
const PATH_GAP: float = 8.0
## How far above a unit's position its intent glyph sits (a boss stands taller).
const HEAD_GLYPH_LIFT: float = 110.0
const HEAD_GLYPH_BOSS_LIFT: float = 150.0

var battle: Battle
var hero_id: int = -1
var camera: Camera2D
## Zoom and pan state. `user_zoom` is what the player framed; a punch
## multiplies it and then puts it back.
var camera_rig: BoardCamera = BoardCamera.new()
var user_zoom: Vector2 = Vector2.ONE
## Pointer hex (null-free: `has_hover` says if there is one).
var hover: Vector2i = Vector2i.ZERO
var has_hover: bool = false
## Hexes the player may pick now (card targets or Move destinations).
var valid_hexes: Array[Vector2i] = []
## Hexes the aimed card or Move would affect.
var area_hexes: Array[Vector2i] = []
## Allies the aimed card would hurt (friendly fire, from Battle.aim_preview).
var danger_hexes: Array[Vector2i] = []
## Guarded monsters that would hurt the player back, and the total damage.
var guard_hexes: Array[Vector2i] = []
var reflected_damage: int = 0
## Push and skid paths. Off hides them.
var show_skid_paths: bool = true
## Steady escalation rims instead of pulsing ones (accessibility setting).
var reduced_motion: bool = false
## Paths of the card under the pointer. Enemy paths come from the battle.
var card_paths: Array[PathForecast] = []

var _tiles: Node2D
var _overlay: Node2D
var _telegraphs: Node2D
var _shots: Node2D
var _units: Node2D
var _fx: Node2D
var _views: Dictionary[int, UnitView] = {}
var _impacts: Array[Dictionary] = []
var _hex_size: Vector2 = Vector2(HexCoord.HEX_WIDTH, HexCoord.HEX_HEIGHT)


func setup(p_battle: Battle, p_hero_id: int) -> void:
	battle = p_battle
	hero_id = p_hero_id
	name = "Board"
	_tiles = _layer("Tiles", _draw_tiles)
	_overlay = _layer("Overlay", _draw_overlay)
	_telegraphs = _layer("Telegraphs", _draw_telegraphs)
	_shots = _layer("Shots", _draw_shots)
	_units = Node2D.new()
	_units.name = "Units"
	_units.y_sort_enabled = true
	add_child(_units)
	_fx = Node2D.new()
	_fx.name = "Fx"
	add_child(_fx)
	camera = Camera2D.new()
	camera.name = "Camera"
	add_child(camera)
	camera.make_current()
	refresh()


func _layer(layer_name: String, painter: Callable) -> Node2D:
	var n: Node2D = Node2D.new()
	n.name = layer_name
	n.draw.connect(painter)
	add_child(n)
	return n


func view_of(id: int) -> UnitView:
	return _views.get(id, null)


## True when the unit sits inside the camera's view of a `view_size` screen.
## Missing camera or size counts as on screen, so the off-screen icon stays hidden.
func unit_on_screen(id: int, view_size: Vector2) -> bool:
	var v: UnitView = _views.get(id, null)
	if v == null or camera == null or view_size.x <= 0.0 or view_size.y <= 0.0:
		return true
	if camera.zoom.x <= 0.0 or camera.zoom.y <= 0.0:
		return true
	var half: Vector2 = view_size / (camera.zoom * 2.0)
	var center: Vector2 = camera.get_screen_center_position()
	return Rect2(center - half, half * 2.0).has_point(v.global_position)


func unit_count() -> int:
	return _views.size()


# --- Camera -------------------------------------------------------------------

## Frames the arena in the free band, a little zoomed out from the fit
## (`BoardCamera.START_ZOOM_SCALE`). A later call, such as a resize, refits.
func fit_camera(view_size: Vector2) -> void:
	if battle == null or view_size.x <= 0.0 or view_size.y <= 0.0:
		return
	camera_rig.fit(arena_rect(), view_size)
	if camera_rig.fitted:
		_apply_rig()


## Wheel zoom toward `screen_pos`, clamped to the rig's min and max.
func zoom_at(screen_pos: Vector2, view_size: Vector2, notches: float) -> void:
	if battle == null or view_size.x <= 0.0:
		return
	if not camera_rig.fitted:
		fit_camera(view_size)
	camera_rig.zoom_at(screen_pos, view_size, notches, arena_rect())
	_apply_rig()


## Edge pan. Does not write zoom, so a punch or the room-clear tween keeps it.
func edge_pan(cursor: Vector2, view_size: Vector2, delta: float, focused: bool, over_hud: bool) -> void:
	if battle == null or not camera_rig.fitted:
		return
	if camera_rig.pan_edge(cursor, view_size, delta, focused, over_hud, arena_rect()):
		if camera != null:
			camera.position = camera_rig.position


func set_edge_pan_enabled(on: bool) -> void:
	camera_rig.edge_pan_enabled = on


func _apply_rig() -> void:
	user_zoom = Vector2(camera_rig.zoom, camera_rig.zoom)
	if camera == null:
		return
	camera.zoom = user_zoom
	camera.position = camera_rig.position


## Pixel bounds of every arena hex.
func arena_rect() -> Rect2:
	var r: Rect2 = Rect2()
	var first: bool = true
	for h: Vector2i in battle.board.hexes():
		var c: Vector2 = FightPalette.hex_center(h)
		var hr: Rect2 = Rect2(c - _hex_size / 2.0, _hex_size)
		r = hr if first else r.merge(hr)
		first = false
	return r


## The hex under a point given in this viewport's screen coordinates.
func hex_at_screen(screen_pos: Vector2) -> Vector2i:
	var world: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen_pos
	return HexCoord.from_pixel(to_local(world)).to_vector()


## Where hex `h`'s centre is in this viewport's screen coordinates.
func screen_of_hex(h: Vector2i) -> Vector2:
	return get_viewport().get_canvas_transform() * to_global(HexCoord.from_vector(h).to_pixel())


## Where unit `id` is drawn, in this viewport's screen coordinates.
func screen_of_unit(id: int) -> Vector2:
	return get_viewport().get_canvas_transform() * to_global(unit_position(id))


## Where the intent glyph over unit `id`'s head is drawn, in this viewport's screen coordinates.
func screen_of_head_glyph(id: int) -> Vector2:
	var u: Unit = battle.unit(id)
	var lift: float = HEAD_GLYPH_BOSS_LIFT if u != null and _is_boss(u) else HEAD_GLYPH_LIFT
	return get_viewport().get_canvas_transform() * to_global(unit_position(id) + Vector2(0, -lift))


func is_board_hex(h: Vector2i) -> bool:
	return battle.board.cell(h) != Board.Cell.NONE


# --- State --------------------------------------------------------------------

## Brings units, overlays and telegraphs up to date with the Battle.
func refresh() -> void:
	for u: Unit in battle.units:
		var v: UnitView = _views.get(u.id, null)
		if v == null:
			if not u.alive or u.off_board:
				continue
			v = UnitView.new()
			var frames: SpriteFrames = null
			if u.is_hero():
				frames = AssetLookup.hero_frames(u.hero.class_data.id)
			elif u.enemy != null and u.enemy.id == &"precentor":
				frames = AssetLookup.precentor_frames(u.phase_index + 1)
			elif u.enemy != null:
				frames = AssetLookup.enemy_frames(u.enemy.id)
			v.setup(u, frames)
			_units.add_child(v)
			_views[u.id] = v
		if v.dead:
			continue
		var singing: bool = _detune_on(u.id)
		if v.detune != singing:
			v.detune = singing
			v.queue_redraw()
		v.sync(u)
		if u.enemy != null and u.enemy.id == &"precentor" and v.sprite != null:
			var phase_frames: SpriteFrames = AssetLookup.precentor_frames(u.phase_index + 1)
			if phase_frames != null and v.sprite.sprite_frames != phase_frames:
				v.sprite.sprite_frames = phase_frames
		if u.on_board() and FightPalette.hex_center(u.hex) != v.position:
			v.move_to(u.hex)
		if not u.alive and not v.dead:
			v.die()
	_tiles.queue_redraw()
	_overlay.queue_redraw()
	_telegraphs.queue_redraw()
	_shots.queue_redraw()


## True while `id` has a live Detune (an intent that shifts the Bell).
func _detune_on(id: int) -> bool:
	for it: Intent in battle.intents:
		if it.owner_id == id and it.data != null and it.data.shift_bell != 0.0:
			return true
	return false


func set_hover(h: Vector2i, on: bool) -> void:
	if h == hover and on == has_hover:
		return
	hover = h
	has_hover = on and is_board_hex(h)
	_overlay.queue_redraw()


func set_highlights(valid: Array[Vector2i], area: Array[Vector2i]) -> void:
	valid_hexes = valid
	area_hexes = area
	danger_hexes = []
	guard_hexes = []
	reflected_damage = 0
	card_paths = []
	_overlay.queue_redraw()
	_telegraphs.queue_redraw()


## Highlights for aiming a card: `valid` hexes to pick, and what the core's
## preview says the aimed play would hit, and who it would hurt. `friendly` false hides the ally warnings (setting).
func set_preview(valid: Array[Vector2i], p: AimPreview, friendly: bool = true, drawbacks: bool = true) -> void:
	valid_hexes = valid
	area_hexes = p.hit_hexes
	danger_hexes = []
	if friendly:
		danger_hexes = p.friendly_hexes
	guard_hexes = p.guard_hexes
	reflected_damage = p.reflected_damage
	_overlay.queue_redraw()


## Paths of the card under the pointer. Enemy telegraph paths are read
## from the battle while drawing.
func set_card_paths(paths: Array[PathForecast]) -> void:
	card_paths = paths
	_telegraphs.queue_redraw()


func clear_highlights() -> void:
	set_highlights([], [])


func _process(delta: float) -> void:
	if _impacts.is_empty():
		return
	for imp: Dictionary in _impacts:
		imp["t"] = float(imp["t"]) - delta
	_impacts = _impacts.filter(func(d: Dictionary) -> bool: return float(d["t"]) > 0.0)
	_telegraphs.queue_redraw()


# --- Effects (from BattleEvents) ---------------------------------------------

## Flashes every hex an intent just hit.
func impact(hexes: Array[Vector2i]) -> void:
	for h: Vector2i in hexes:
		_impacts.append({"hex": h, "t": IMPACT_SECONDS})


## Radial impact burst and ring at a world point. Reduced motion draws a
## short ring only. Missing particle art still draws the ring.
func impact_burst(at: Vector2, colour: Color, weight: StringName, reduced_motion: bool = false) -> void:
	if _fx == null:
		return
	var ring: Node2D = Node2D.new()
	ring.name = "ImpactBurst"
	ring.position = at
	ring.set_meta(&"colour", colour)
	ring.set_meta(&"weight", weight)
	ring.set_meta(&"t", 0.0)
	ring.set_meta(&"life", 0.18 if reduced_motion else 0.32)
	ring.draw.connect(func() -> void: _draw_burst_ring(ring))
	_fx.add_child(ring)
	if not reduced_motion:
		vfx("hit_spark", at, colour)
	var tw: Tween = ring.create_tween()
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(ring):
			ring.set_meta(&"t", v)
			ring.queue_redraw()
	, 0.0, 1.0, float(ring.get_meta(&"life")))
	tw.tween_callback(ring.queue_free)


func _draw_burst_ring(ring: Node2D) -> void:
	var t: float = float(ring.get_meta(&"t", 0.0))
	var col: Color = ring.get_meta(&"colour", FightPalette.LAMP)
	var weight: StringName = ring.get_meta(&"weight", &"standard")
	var reach: float = 28.0
	match weight:
		&"heavy":
			reach = 38.0
		&"crit", &"boss_phase":
			reach = 52.0
		&"collision", &"friendly_fire":
			reach = 42.0
	var r: float = lerpf(10.0, reach, t)
	ring.draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(col, 1.0 - t), 3.0)
	ring.draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 24, Color(FightPalette.BONE, 0.55 * (1.0 - t)), 2.0)
	for i: int in 8:
		var a: float = TAU * float(i) / 8.0
		var p: Vector2 = Vector2.from_angle(a) * r
		ring.draw_circle(p, lerpf(4.0, 1.0, t), Color(col, 0.8 * (1.0 - t)))


## A floating number (damage, heal, Ward) over unit `id`.
func float_text(id: int, text: String, colour: Color, style: String = "damage_number_plain", big: bool = false) -> Label:
	var v: UnitView = _views.get(id, null)
	if v == null:
		return null
	var l: Label = Label.new()
	l.text = text
	l.name = "Float"
	var ls: LabelSettings = AssetLookup.label_settings(style)
	if ls != null:
		ls = ls.duplicate() as LabelSettings
		ls.font_color = colour
		if big:
			ls.font_size = roundi(ls.font_size * 1.3)
		l.label_settings = ls
	else:
		l.add_theme_color_override(&"font_color", colour)
		l.add_theme_font_size_override(&"font_size", 52 if big else 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(240, 60)
	l.position = v.position + Vector2(-120, -230 + randf_range(-10.0, 10.0))
	_fx.add_child(l)
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 60.0, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.tween_callback(l.queue_free)
	return l


static func _percent_text(percent: int) -> String:
	var s: String = "%.2f" % (float(percent) / 100.0)
	return s.trim_suffix("0").trim_suffix(".0") if s.ends_with("0") else s


## Instances a VFX scene at a hex (or unit) for about a second. Missing art
## does nothing.
func vfx(file: String, at: Vector2, tint: Color = Color.WHITE) -> Node:
	var scene: PackedScene = AssetLookup.vfx(file)
	if scene == null:
		return null
	var n: Node = scene.instantiate()
	var n2d: Node2D = n as Node2D
	if n2d != null:
		n2d.position = at
		n2d.modulate = tint
	_fx.add_child(n)
	var particles: CPUParticles2D = n as CPUParticles2D
	if particles != null:
		particles.emitting = true
	get_tree().create_timer(1.2).timeout.connect(n.queue_free)
	return n


func unit_position(id: int) -> Vector2:
	var v: UnitView = _views.get(id, null)
	return v.position if v != null else Vector2.ZERO


# --- Drawing ------------------------------------------------------------------

## A kind glyph centred at `at`, turned by `angle` (push and pull follow the aim), at `scale_by` of hex-art size.
func _draw_glyph(tex: Texture2D, at: Vector2, angle: float, scale_by: float) -> void:
	var k: float = AssetLookup.HEX_ART_SCALE * scale_by
	_telegraphs.draw_set_transform(at, angle, Vector2(k, k))
	_telegraphs.draw_texture(tex, -tex.get_size() / 2.0)
	_telegraphs.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The glyph's turn for an intent: push and pull glyphs point along the line from
## the attacker to its far hex; every other glyph stays upright.
func _glyph_turn(it: Intent, owner: Unit, hexes: Array[Vector2i]) -> float:
	if owner == null or hexes.is_empty():
		return 0.0
	var k: StringName = IntentTelegraphArt.kind(it.data)
	if k != &"push" and k != &"pull":
		return 0.0
	var from: Vector2 = unit_position(owner.id)
	var to: Vector2 = FightPalette.hex_center(hexes[hexes.size() - 1])
	return 0.0 if from.distance_to(to) < 1.0 else (to - from).angle()


## A quiet step (no hexes) shows its routine badge over the monster: a coiled
## spiral for a wind-up, a broken breath curl for Winded (art guide section 20).
func _draw_quiet_badge(it: Intent, owner: Unit) -> void:
	if owner == null or owner.team == Unit.Team.HEROES or it.data.offsets.size() > 0:
		return
	var key: String = "quiet_winded" if it.data.self_status == &"exposed" else "quiet_windup"
	var tex: Texture2D = RoutineTellArt.ui_texture(key)
	if tex != null:
		_draw_glyph(tex, unit_position(owner.id) + Vector2(0, -(HEAD_GLYPH_BOSS_LIFT if _is_boss(owner) else HEAD_GLYPH_LIFT)), 0.0, 1.6)


func _is_boss(u: Unit) -> bool:
	return u.enemy != null and not u.enemy.phases.is_empty()


func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
	var length: float = a.distance_to(b)
	if length < 1.0:
		return
	var step: Vector2 = (b - a) / length
	var t: float = 0.0
	while t < length:
		var end: float = minf(t + 12.0, length)
		_telegraphs.draw_line(a + step * t, a + step * end, col, 4.0)
		t += 20.0


## Rolling shots (projectiles 5 and 9): the lane still ahead as a dashed line,
## then the body. A monster shot uses its intent's art (a keg, and the turned
## keg once a hero has sent it back); without art, a disc: brass for a hero
## shot, rust for a monster shot, lamp gold once turned.
func _draw_shots() -> void:
	if battle == null or battle._projectiles == null:
		return
	for s: BattleProjectiles.Shot in battle._projectiles.live:
		var col: Color = FightPalette.BRASS
		var art_id: StringName = &""
		if s.is_monster():
			col = FightPalette.LAMP if s.turned else FightPalette.HOSTILE
			art_id = s.intent.projectile_id
		var lane: Array[Vector2i] = battle._projectiles.path(s)
		for i: int in range(1, lane.size()):
			var a: Vector2 = FightPalette.hex_center(lane[i - 1])
			var b: Vector2 = FightPalette.hex_center(lane[i])
			var length: float = a.distance_to(b)
			var t: float = 0.0
			while t < length:
				var end: float = minf(t + 10.0, length)
				_shots.draw_line(a.lerp(b, t / length), a.lerp(b, end / length), Color(col, 0.55), 3.0)
				t += 18.0
		var at: Vector2 = FightPalette.hex_center(s.hex)
		var tex: Texture2D = AssetLookup.projectile_body(art_id, s.turned) if art_id != &"" else null
		if tex != null:
			var size: Vector2 = tex.get_size() * AssetLookup.PROJECTILE_ART_SCALE
			_shots.draw_set_transform(at, float(s.direction) * -PI / 3.0, Vector2.ONE)
			_shots.draw_texture_rect(tex, Rect2(-size / 2.0, size), false)
			_shots.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			_shots.draw_circle(at, 20.0 if s.is_monster() else 12.0, col)
			_shots.draw_arc(at, 20.0 if s.is_monster() else 12.0, 0.0, TAU, 24, FightPalette.INK, 3.0)


func _draw_hex_art(layer: Node2D, tex: Texture2D, h: Vector2i, scale_by: float = 1.0, modulate_by: Color = Color.WHITE) -> void:
	var size: Vector2 = tex.get_size() * AssetLookup.HEX_ART_SCALE * scale_by
	layer.draw_texture_rect(tex, Rect2(FightPalette.hex_center(h) - size / 2.0, size), false, modulate_by)


func _draw_tiles() -> void:
	var board: Board = battle.board
	var district: StringName = board.arena.district if board.arena != null else &""
	var backdrop: Texture2D = AssetLookup.district_backdrop(district)
	if backdrop != null:
		var bsize: Vector2 = backdrop.get_size()
		_tiles.draw_texture_rect(backdrop, Rect2(FightPalette.hex_center(Vector2i.ZERO) - bsize / 2.0, bsize), false)
	for h: Vector2i in board.hexes():
		var cell: Board.Cell = board.cell(h)
		var file: String = "tile_floor_cobble"
		var col: Color = FightPalette.SLATE
		if cell == Board.Cell.CANAL or cell == Board.Cell.WELLSPRING:
			file = "tile_water_canal"
			col = FightPalette.CANAL
		elif cell == Board.Cell.WALL:
			file = "tile_wall"
			col = FightPalette.INK
		elif cell == Board.Cell.BUILDING:
			_draw_building(h)
			continue
		var tex: Texture2D = AssetLookup.district_tile(district, file)
		var c: Vector2 = FightPalette.hex_center(h)
		if tex != null:
			_draw_hex_art(_tiles, tex, h)
		else:
			_tiles.draw_colored_polygon(FightPalette.hex_points(c, HexCoord.HEX_SIZE - 2.0), col)
		var edge: PackedVector2Array = FightPalette.hex_points(c, HexCoord.HEX_SIZE - 1.0)
		edge.append(edge[0])
		_tiles.draw_polyline(edge, Color(FightPalette.INK, 0.7), 2.0)
		if cell == Board.Cell.WELLSPRING:
			_tiles.draw_arc(c, 30.0, 0.0, TAU, 24, FightPalette.BILE, 4.0)


## Placeholder until a building tile exists: a brass house and its HP.
func _draw_building(h: Vector2i) -> void:
	var c: Vector2 = FightPalette.hex_center(h)
	_tiles.draw_colored_polygon(FightPalette.hex_points(c, HexCoord.HEX_SIZE - 2.0), FightPalette.BRASS.darkened(0.55))
	var roof: PackedVector2Array = PackedVector2Array([
		c + Vector2(-30, 6),
		c + Vector2(0, -34),
		c + Vector2(30, 6),
	])
	_tiles.draw_colored_polygon(roof, FightPalette.LAMP)
	_tiles.draw_rect(Rect2(c + Vector2(-16, 6), Vector2(32, 26)), FightPalette.BRASS)
	var edge: PackedVector2Array = FightPalette.hex_points(c, HexCoord.HEX_SIZE - 1.0)
	edge.append(edge[0])
	_tiles.draw_polyline(edge, FightPalette.BRASS, 3.0)
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var hp: int = battle.board.building_hp_of(h)
	_tiles.draw_string(font, c + Vector2(-24, 48), str(hp), HORIZONTAL_ALIGNMENT_CENTER, 48.0, 18, FightPalette.INK)


func _draw_overlay() -> void:
	var board: Board = battle.board
	for h: Vector2i in board.terrain:
		var tex: Texture2D = AssetLookup.tile("tile_hazard_bile")
		if tex != null:
			_draw_hex_art(_overlay, tex, h, 1.0, Color(1, 1, 1, 0.8))
		else:
			_overlay.draw_colored_polygon(FightPalette.hex_points(FightPalette.hex_center(h), 50.0), Color(FightPalette.BILE, 0.5))
	for h: Vector2i in board.butter:
		var melting: bool = board.butter[h] <= 1
		var tex: Texture2D = AssetLookup.tile("overlay_butter_trail_melting" if melting else "overlay_butter_trail")
		if tex != null:
			_draw_hex_art(_overlay, tex, h)
		else:
			_overlay.draw_colored_polygon(FightPalette.hex_points(FightPalette.hex_center(h), 48.0), Color(FightPalette.element(&"cheese"), 0.35 if melting else 0.6))
	_draw_status_hexes()
	_draw_hold_hexes()
	for h: Vector2i in area_hexes:
		_outline(h, Color(FightPalette.LAMP, 0.9), 4.0, Color(FightPalette.LAMP, 0.18))
	for h: Vector2i in valid_hexes:
		var tex: Texture2D = AssetLookup.tile("highlight_reachable")
		if tex != null:
			_draw_hex_art(_overlay, tex, h)
		else:
			_outline(h, Color(FightPalette.SIGNAL, 0.9), 3.0, Color(FightPalette.SIGNAL, 0.15))
	for h: Vector2i in danger_hexes:
		var tex: Texture2D = AssetLookup.hud("drawback_ally_hex")
		if tex == null:
			tex = AssetLookup.telegraph("ally_danger_hex_outline")
		if tex != null:
			_draw_hex_art(_overlay, tex, h)
		else:
			_outline(h, FightPalette.HOSTILE, 6.0, Color(FightPalette.HOSTILE, 0.25))
	for h: Vector2i in guard_hexes:
		_outline(h, FightPalette.HOSTILE, 6.0, Color(FightPalette.HOSTILE, 0.3))
	if not guard_hexes.is_empty():
		var font: Font = ThemeDB.fallback_font
		var at: Vector2 = unit_position(hero_id) + Vector2(-60, -110)
		_overlay.draw_string_outline(font, at, "-%d" % reflected_damage, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 40, 8, FightPalette.INK)
		_overlay.draw_string(font, at, "-%d" % reflected_damage, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 40, FightPalette.HOSTILE)
	if has_hover:
		var tex: Texture2D = AssetLookup.tile("highlight_hover")
		if tex != null:
			_draw_hex_art(_overlay, tex, hover)
		else:
			_outline(hover, FightPalette.BONE, 4.0, Color(FightPalette.BONE, 0.12))


func _outline(h: Vector2i, col: Color, width: float, fill: Color) -> void:
	var pts: PackedVector2Array = FightPalette.hex_points(FightPalette.hex_center(h), HexCoord.HEX_SIZE - 4.0)
	if fill.a > 0.0:
		_overlay.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	_overlay.draw_polyline(pts, col, width)


## Fine Print: the intent a monster in range plans to declare at the next
## Bell, drawn under the live telegraphs. No order badge; it is not declared.
func _draw_fine_print() -> void:
	var viewer: Unit = battle.unit(hero_id)
	if viewer == null:
		return
	var font: Font = ThemeDB.fallback_font
	for p: PlannedIntent in battle.planned_intents(viewer):
		var aimed: bool = p.data.anchor == IntentData.Anchor.AIMED
		var col: Color = FightPalette.aimed if aimed else FightPalette.marked
		var hexes: Array[Vector2i] = battle.planned_hexes(p)
		if hexes.is_empty():
			continue
		for h: Vector2i in hexes:
			if not is_board_hex(h):
				continue
			var pts: PackedVector2Array = FightPalette.hex_points(FightPalette.hex_center(h), HexCoord.HEX_SIZE - 8.0)
			_telegraphs.draw_colored_polygon(pts, Color(col, 0.12))
			pts.append(pts[0])
			_telegraphs.draw_polyline(pts, Color(col, 0.45), 2.0)
		var anchor: Vector2 = FightPalette.hex_center(hexes[0])
		_telegraphs.draw_string(font, anchor + Vector2(-40, 8), str(p.damage), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 28, Color(FightPalette.BONE, 0.75))
		_telegraphs.draw_string(font, anchor + Vector2(-40, 32), "next", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 18, Color(col, 0.7))


## A night table's telegraph file for `key`, or the anchor's `fallback` file.
func _night_tel(art: Dictionary, key: String, fallback: String) -> Texture2D:
	var tex: Texture2D = NightArt.find(key, String(art.get(key, ""))) as Texture2D
	if tex != null or fallback.is_empty():
		return tex
	return AssetLookup.telegraph(fallback)


## The safe hex a ring of marked hexes surrounds (Old Gloam's Toll Ring).
func _draw_ring_centre(art: Dictionary, hexes: Array[Vector2i]) -> void:
	var tex: Texture2D = NightArt.find("centre", String(art["centre"])) as Texture2D
	if tex == null:
		return
	var sum: Vector2i = Vector2i.ZERO
	for h: Vector2i in hexes:
		sum += h
	if sum.x % hexes.size() != 0 or sum.y % hexes.size() != 0:
		return
	var centre: Vector2i = sum / hexes.size()
	if is_board_hex(centre) and not hexes.has(centre):
		_draw_hex_art(_telegraphs, tex, centre)


## Marks the one hex a big boss holds; its sprite leans over the neighbours.
func _draw_footprints() -> void:
	for u: Unit in battle.units:
		if u.enemy == null or not u.alive or not u.on_board():
			continue
		var art: Dictionary = NightArt.enemy_art(u.enemy.id)
		if art.has("footprint"):
			var tex: Texture2D = NightArt.find("footprint", String(art["footprint"])) as Texture2D
			if tex != null:
				_draw_hex_art(_telegraphs, tex, u.hex)


func _draw_telegraphs() -> void:
	_draw_footprints()
	_draw_fine_print()
	var font: Font = ThemeDB.fallback_font
	for it: Intent in battle.intents:
		var owner: Unit = battle.unit(it.owner_id)
		if owner == null and not it.canal:
			continue
		var hexes: Array[Vector2i] = battle.intent_hexes(it)
		if hexes.is_empty():
			_draw_quiet_badge(it, owner)
			continue
		var summon: bool = owner != null and owner.team == Unit.Team.HEROES
		var aimed: bool = it.data.anchor == IntentData.Anchor.AIMED
		var prefix: String = "summon" if summon else ("aimed" if aimed else "marked")
		var col: Color = FightPalette.SIGNAL if summon else (FightPalette.aimed if aimed else FightPalette.marked)
		var due: int = battle.intent_due_tick(it)
		var span: int = maxi(due - it.declared_tick, 1)
		var progress: float = clampf(float(battle.tick - it.declared_tick) / float(span), 0.0, 1.0)
		# Per-monster telegraph art from the night tables (NightArt), else the anchor's own;
		# IntentTelegraphArt can replace a NightArt outline that names the wrong anchor.
		var art: Dictionary = {} if summon else NightArt.intent_art(it.data.id)
		var fix: String = "" if summon else IntentTelegraphArt.outline_fix(it.data.id)
		var outline: Texture2D = AssetLookup.telegraph(fix) if fix != "" else _night_tel(art, "hex_outline", prefix + "_hex_outline")
		var fill: Texture2D = _night_tel(art, "hex_fill", prefix + "_hex_fill")
		# Readability (art guide section 35): the whole area is filled from the first frame, the
		# attack-kind glyph sits on every hex, and the last 0.75 s pulse a Bone rim and brighten.
		var secs_left: float = maxf(float(due - battle.tick) / float(battle.rules.tick_rate), 0.0)
		var esc: float = IntentTelegraphArt.escalation(secs_left)
		var urgency: float = IntentTelegraphArt.urgency(secs_left)
		var pulse: float = IntentTelegraphArt.pulse(secs_left, reduced_motion)
		var urgent_pulse: float = IntentTelegraphArt.urgency_pulse(secs_left, reduced_motion)
		var rim: Texture2D = IntentTelegraphArt.escalate_rim() if esc > 0.0 or urgency > 0.0 else null
		var glyph: Texture2D = IntentTelegraphArt.kind_glyph(IntentTelegraphArt.kind(it.data))
		var turn: float = _glyph_turn(it, owner, hexes)
		var heat: float = maxf(esc, urgency)
		for h: Vector2i in hexes:
			if not is_board_hex(h):
				continue
			var c: Vector2 = FightPalette.hex_center(h)
			var fill_a: float = lerpf(0.58, 0.92, heat)
			if urgency > 0.0:
				fill_a = lerpf(fill_a, 0.98, urgent_pulse * 0.35)
			if fill != null:
				_draw_hex_art(_telegraphs, fill, h, 1.0, Color(col if summon else Color.WHITE, fill_a))
				_draw_hex_art(_telegraphs, fill, h, maxf(progress, 0.05), Color(col if summon else Color.WHITE, lerpf(0.85, 1.0, heat)))
			else:
				_telegraphs.draw_colored_polygon(FightPalette.hex_points(c, HexCoord.HEX_SIZE - 6.0), Color(col, lerpf(0.28, 0.5, heat)))
				_telegraphs.draw_colored_polygon(FightPalette.hex_points(c, (HexCoord.HEX_SIZE - 6.0) * maxf(progress, 0.05)), Color(col, lerpf(0.5, 0.72, heat)))
			if outline != null:
				_draw_hex_art(_telegraphs, outline, h, 1.0, Color(1, 1, 1, lerpf(0.9, 1.0, heat)))
			else:
				var pts: PackedVector2Array = FightPalette.hex_points(c, HexCoord.HEX_SIZE - 6.0)
				pts.append(pts[0])
				_telegraphs.draw_polyline(pts, col, lerpf(4.0, 6.0, heat))
			if rim != null:
				_draw_hex_art(_telegraphs, rim, h, lerpf(1.0, 1.08, heat), Color(1, 1, 1, maxf(pulse, urgent_pulse)))
			if glyph != null:
				_draw_glyph(glyph, c, turn, 1.0)
			_draw_telegraph_overlap(h, it, owner, col)
		if art.has("centre"):
			_draw_ring_centre(art, hexes)
	if show_skid_paths:
		for forecast: PathForecast in battle.telegraph_paths():
			_draw_forecast(forecast)
		for forecast: PathForecast in card_paths:
			_draw_forecast(forecast)
	for it: Intent in battle.intents:
		var owner: Unit = battle.unit(it.owner_id)
		if owner == null and not it.canal:
			continue
		var hexes: Array[Vector2i] = battle.intent_hexes(it)
		if hexes.is_empty():
			continue
		var summon: bool = owner != null and owner.team == Unit.Team.HEROES
		var aimed: bool = it.data.anchor == IntentData.Anchor.AIMED
		var col: Color = FightPalette.SIGNAL if summon else (FightPalette.aimed if aimed else FightPalette.marked)
		var due: int = battle.intent_due_tick(it)
		var span: int = maxi(due - it.declared_tick, 1)
		var progress: float = clampf(float(battle.tick - it.declared_tick) / float(span), 0.0, 1.0)
		var art: Dictionary = {} if summon else NightArt.intent_art(it.data.id)
		var anchor: Vector2 = FightPalette.hex_center(hexes[0])
		if aimed and not summon and owner != null:
			var from: Vector2 = unit_position(owner.id) + Vector2(0, -40)
			var aim_w: float = lerpf(3.5, 6.0, IntentTelegraphArt.urgency(maxf(float(due - battle.tick) / float(battle.rules.tick_rate), 0.0)))
			_telegraphs.draw_line(from, anchor, Color(FightPalette.INK, 0.7), aim_w + 3.0)
			_telegraphs.draw_line(from, anchor, col, aim_w)
			var far: Vector2 = FightPalette.hex_center(hexes[hexes.size() - 1])
			var aim_dir: Vector2 = far - from
			if aim_dir.length() > 1.0:
				_draw_arrowhead(far, aim_dir.angle(), col)
			if hexes.size() >= 3:
				_draw_cone_guides(owner, hexes, col)
		if not summon and owner != null:
			# Who: a Marked area gets a dashed link to its attacker, and every attacker carries its
			# intent's kind glyph over its head, so the glyph on the hexes leads back to one monster.
			if not aimed and not _is_boss(owner):
				_dashed(unit_position(owner.id) + Vector2(0, -40), anchor, col)
			var head_glyph: Texture2D = IntentTelegraphArt.kind_glyph(IntentTelegraphArt.kind(it.data))
			if head_glyph != null:
				_draw_glyph(head_glyph, unit_position(owner.id) + Vector2(0, -(HEAD_GLYPH_BOSS_LIFT if _is_boss(owner) else HEAD_GLYPH_LIFT)), 0.0, 0.8)
		# Damage in the first hex; order badge with a countdown ring, and the
		# speed and time left beside it.
		_telegraphs.draw_string_outline(font, anchor + Vector2(-50, 14), str(it.damage), HORIZONTAL_ALIGNMENT_CENTER, 100.0, 44, 8, FightPalette.INK)
		_telegraphs.draw_string(font, anchor + Vector2(-50, 14), str(it.damage), HORIZONTAL_ALIGNMENT_CENTER, 100.0, 44, FightPalette.BONE)
		var badge: Vector2 = anchor + Vector2(0, -52)
		_telegraphs.draw_circle(badge, 20.0, FightPalette.INK)
		_telegraphs.draw_arc(badge, 20.0, 0.0, TAU, 24, col, 3.0)
		var ring: Texture2D = _night_tel(art, "badge_ring", "")
		if ring != null:
			var rs: Vector2 = ring.get_size() * 0.9
			_telegraphs.draw_texture_rect(ring, Rect2(badge - rs / 2.0, rs), false)
		var secs: float = maxf(float(due - battle.tick) / float(battle.rules.tick_rate), 0.0)
		var count_w: float = lerpf(4.0, 7.0, IntentTelegraphArt.urgency(secs))
		_telegraphs.draw_arc(badge, 26.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - progress), 24, Color(col, lerpf(0.9, 1.0, IntentTelegraphArt.urgency(secs))), count_w)
		_telegraphs.draw_string(font, badge + Vector2(-20, 9), str(it.order), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 24, FightPalette.BONE)
		var label: String = "%s %.1f s" % [it.speed_name().capitalize(), secs]
		if it.push > 0:
			label += ", push %d" % it.push
		if it.data.pull > 0:
			label += ", pull %d" % it.data.pull
		if it.routine_steps > 1:
			var gap: float = 10.0
			var origin: Vector2 = badge + Vector2(-float(it.routine_steps - 1) * gap * 0.5, -34.0)
			for i: int in it.routine_steps:
				var filled: bool = i + 1 <= it.routine_step
				_telegraphs.draw_circle(origin + Vector2(float(i) * gap, 0.0), 4.0 if i + 1 == it.routine_step else 2.5, col if filled else Color(col, 0.35))
		_telegraphs.draw_string_outline(font, anchor + Vector2(-90, 50), label, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 24, 6, FightPalette.INK)
		_telegraphs.draw_string(font, anchor + Vector2(-90, 50), label, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 24, col.lightened(0.3))
	var flash: Texture2D = AssetLookup.telegraph("impact_flash")
	for imp: Dictionary in _impacts:
		var hit: Vector2i = imp["hex"]
		var k: float = 1.0 - float(imp["t"]) / IMPACT_SECONDS
		if flash != null:
			_draw_hex_art(_telegraphs, flash, hit, lerpf(0.8, 1.1, k), Color(1, 1, 1, 1.0 - k))
		else:
			_telegraphs.draw_colored_polygon(FightPalette.hex_points(FightPalette.hex_center(hit), HexCoord.HEX_SIZE * lerpf(0.8, 1.1, k)), Color(1, 1, 1, 0.6 * (1.0 - k)))


## Dashed steps through every entered hex, an arrow on the landing, and the
## end: a bump starburst with +N, or a canal splash (a skull when they drown).
func _draw_forecast(f: PathForecast) -> void:
	if f.empty():
		return
	var kind: String = PathStyle.variant(f)
	var col: Color = PathStyle.color(StringName(kind))
	var points: Array[Vector2i] = [f.origin]
	points.append_array(f.path)
	for i: int in range(1, points.size()):
		_draw_path_step(points[i - 1], points[i], kind, col)
	var land: Vector2i = f.landing()
	var prev: Vector2i = points[points.size() - 2] if points.size() >= 2 else f.origin
	var aim: Vector2i = land if land != prev else f.origin + HexCoord.DIRECTIONS[posmod(f.direction, 6)]
	var angle: float = (FightPalette.hex_center(aim) - FightPalette.hex_center(prev if land != prev else f.origin)).angle()
	_draw_path_marker(land, angle, PathStyle.icon(StringName("arrow_" + kind), "path_arrow_" + kind), col, true)
	if f.has_bump:
		var burst: Texture2D = PathStyle.icon(StringName("bump_" + kind), "bump_" + kind)
		_draw_path_marker(f.bump_hex, 0.0, burst, col, false)
		if burst == null:
			_draw_starburst(FightPalette.hex_center(f.bump_hex), col)
		_draw_bump_label(f.bump_hex, f.bump_damage)
	elif f.canal:
		var file: String = "canal_drowned" if f.drown else "canal_splash"
		var splash: Texture2D = PathStyle.icon(StringName(file), file)
		_draw_path_marker(land, 0.0, splash, col, false)
		if splash == null:
			_draw_splash(FightPalette.hex_center(land), f.drown)


func _draw_path_step(a: Vector2i, b: Vector2i, kind: String, col: Color) -> void:
	var from: Vector2 = FightPalette.hex_center(a)
	var to: Vector2 = FightPalette.hex_center(b)
	var tex: Texture2D = PathStyle.icon(StringName("step_" + kind), "path_step_" + kind)
	if tex != null:
		_telegraphs.draw_set_transform(from, (to - from).angle(), Vector2(PATH_SCALE, PATH_SCALE))
		_telegraphs.draw_texture(tex, Vector2(0, -tex.get_height() / 2.0))
		_telegraphs.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	_draw_dashed(from, to, col)


func _draw_path_marker(h: Vector2i, angle: float, tex: Texture2D, col: Color, arrow: bool) -> void:
	if tex == null:
		if arrow:
			_draw_arrowhead(FightPalette.hex_center(h), angle, col)
		return
	var c: Vector2 = FightPalette.hex_center(h)
	_telegraphs.draw_set_transform(c, angle, Vector2(PATH_SCALE, PATH_SCALE))
	_telegraphs.draw_texture(tex, -tex.get_size() / 2.0)
	_telegraphs.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_dashed(a: Vector2, b: Vector2, col: Color) -> void:
	var delta: Vector2 = b - a
	var length: float = delta.length()
	if length < 1.0:
		return
	var step: Vector2 = delta / length
	var ink: Color = PathStyle.color(&"outline")
	_telegraphs.draw_line(a, b, ink, PATH_INK)
	var t: float = 0.0
	while t < length:
		var end: float = minf(t + PATH_DASH, length)
		_telegraphs.draw_line(a + step * t, a + step * end, col, PATH_STROKE)
		t = end + PATH_GAP


func _draw_arrowhead(at: Vector2, angle: float, col: Color) -> void:
	var dir: Vector2 = Vector2.from_angle(angle)
	var side: Vector2 = dir.orthogonal() * 12.0
	var tip: Vector2 = at + dir * 16.0
	_telegraphs.draw_colored_polygon(PackedVector2Array([tip, at - dir * 10.0 + side, at - dir * 10.0 - side]), col)


func _draw_starburst(at: Vector2, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in 12:
		var ang: float = TAU * float(i) / 12.0
		var r: float = 30.0 if i % 2 == 0 else 14.0
		pts.append(at + Vector2.from_angle(ang) * r)
	_telegraphs.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	_telegraphs.draw_polyline(pts, PathStyle.color(&"outline"), 3.0)


func _draw_splash(at: Vector2, drown: bool) -> void:
	var water: Color = PathStyle.color(&"splash_water")
	var ring: Color = PathStyle.color(&"splash_ring")
	_telegraphs.draw_circle(at, 26.0, water)
	_telegraphs.draw_arc(at, 32.0, 0.0, TAU, 28, ring, 3.0)
	_telegraphs.draw_arc(at, 42.0, 0.0, TAU, 28, Color(ring, 0.55), 2.0)
	if drown:
		draw_skull(_telegraphs, at, 12.0, ring)


## A skull shape: a cranium, two eyes and a jaw.
static func draw_skull(canvas: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	canvas.draw_circle(at, r, col)
	canvas.draw_rect(Rect2(at + Vector2(-r * 0.6, r * 0.5), Vector2(r * 1.2, r * 0.7)), col)
	canvas.draw_circle(at + Vector2(-r * 0.4, 0.0), r * 0.28, FightPalette.INK)
	canvas.draw_circle(at + Vector2(r * 0.4, 0.0), r * 0.28, FightPalette.INK)


func _draw_bump_label(h: Vector2i, n: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var slot: Vector2 = FightPalette.hex_center(h) + BUMP_SLOT
	var text: String = "+%d" % n
	var at: Vector2 = slot + Vector2(-18, 5)
	_telegraphs.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 36.0, BUMP_LABEL_SIZE, 4, PathStyle.color(&"outline"))
	_telegraphs.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 36.0, BUMP_LABEL_SIZE, PathStyle.color(&"splash_ring"))


## Status washes on occupied hexes: element families plus Night 1-5 signatures.
func _draw_status_hexes() -> void:
	if battle == null:
		return
	for u: Unit in battle.units:
		if u == null or not u.alive or not u.on_board():
			continue
		var cues: Array[Dictionary] = []
		for id: StringName in u.statuses:
			var inst: StatusInstance = u.statuses[id]
			var el: StringName = inst.data.element if inst.data != null else &""
			cues.append(CombatJuice.status_cue(id, el))
		if _detune_on(u.id):
			cues.append(CombatJuice.status_cue(&"detune"))
		if cues.is_empty():
			continue
		var cue: Dictionary = cues[0]
		var col: Color = cue.get("colour", FightPalette.BONE) as Color
		var c: Vector2 = FightPalette.hex_center(u.hex)
		_overlay.draw_colored_polygon(FightPalette.hex_points(c, HexCoord.HEX_SIZE - 10.0), Color(col, 0.16))
		var edge: PackedVector2Array = FightPalette.hex_points(c, HexCoord.HEX_SIZE - 8.0)
		edge.append(edge[0])
		_overlay.draw_polyline(edge, Color(col, 0.7), 2.5)
		_draw_hex_cue_mark(StringName(str(cue.get("shape", "ring"))), c + Vector2(0, 28), col)


func _draw_hex_cue_mark(shape: StringName, at: Vector2, col: Color) -> void:
	match shape:
		&"crystal":
			_overlay.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(5, 0), at + Vector2(0, 7), at + Vector2(-5, 0)]), col)
		&"wedge":
			_overlay.draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 5), at + Vector2(6, 5), at + Vector2(0, -7)]), col)
		&"fork":
			_overlay.draw_line(at + Vector2(0, 7), at + Vector2(0, -2), col, 2.0)
			_overlay.draw_line(at + Vector2(-4, -7), at + Vector2(4, -7), col, 2.0)
		&"pennant":
			_overlay.draw_colored_polygon(PackedVector2Array([at + Vector2(-2, -8), at + Vector2(8, -4), at + Vector2(-2, 0)]), col)
			_overlay.draw_line(at + Vector2(-2, -8), at + Vector2(-2, 8), FightPalette.BRASS, 2.0)
		&"droplet":
			_overlay.draw_circle(at + Vector2(0, 2), 5.0, col)
			_overlay.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -8), at + Vector2(4, 1), at + Vector2(-4, 1)]), col)
		&"puff":
			_overlay.draw_circle(at, 5.0, Color(col, 0.85))
			_overlay.draw_circle(at + Vector2(5, -2), 3.5, Color(col, 0.6))
		&"blot":
			_overlay.draw_circle(at, 6.0, col)
			_overlay.draw_circle(at + Vector2(4, 3), 3.0, col.darkened(0.2))
		&"bubble":
			_overlay.draw_arc(at, 6.0, 0.0, TAU, 16, col, 2.0)
		&"drip":
			_overlay.draw_circle(at, 4.0, col)
			_overlay.draw_line(at, at + Vector2(0, 8), col, 2.0)
		&"seal":
			_overlay.draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), col)
		_:
			_overlay.draw_arc(at, 6.0, 0.0, TAU, 14, col, 2.0)


## Hold fights mark standing building hexes with a canal-teal pennant wash.
func _draw_hold_hexes() -> void:
	if battle == null or battle.setup == null or battle.setup.encounter == null:
		return
	if battle.setup.encounter.objective != EncounterData.Objective.HOLD:
		return
	var cue: Dictionary = CombatJuice.status_cue(&"brace")
	var col: Color = cue.get("colour", FightPalette.SIGNAL) as Color
	for h: Vector2i in battle.board.hexes():
		if battle.board.cell(h) != Board.Cell.BUILDING:
			continue
		if battle.board.building_hp_of(h) <= 0:
			continue
		var c: Vector2 = FightPalette.hex_center(h)
		_overlay.draw_colored_polygon(FightPalette.hex_points(c, HexCoord.HEX_SIZE - 12.0), Color(col, 0.14))
		_draw_hex_cue_mark(&"pennant", c + Vector2(0, -8), col)


## Distinct warning outline when a telegraph hex holds a hero or another enemy.
func _draw_telegraph_overlap(h: Vector2i, it: Intent, owner: Unit, fallback: Color) -> void:
	if battle == null or battle.board == null:
		return
	var occupants: Array[Dictionary] = []
	var sitting: Unit = battle.board.unit_at(h)
	if sitting != null and sitting.alive:
		occupants.append({
			"hero": sitting.is_hero(),
			"enemy": sitting.kind == Unit.Kind.MONSTER,
			"owner": owner != null and sitting.id == owner.id,
		})
	var kind: StringName = CombatJuice.telegraph_overlap_kind(occupants)
	if kind == &"none":
		return
	var col: Color = CombatJuice.overlap_outline(kind, fallback)
	var pts: PackedVector2Array = FightPalette.hex_points(FightPalette.hex_center(h), HexCoord.HEX_SIZE - 3.0)
	pts.append(pts[0])
	_telegraphs.draw_polyline(pts, FightPalette.INK, 7.0)
	_telegraphs.draw_polyline(pts, col, 4.0)
	if kind == &"enemy":
		_telegraphs.draw_arc(FightPalette.hex_center(h), 18.0, 0.0, TAU, 16, Color(col, 0.85), 2.0)


## Cone intents get two side aim lines so the spread reads without colour alone.
func _draw_cone_guides(owner: Unit, hexes: Array[Vector2i], col: Color) -> void:
	if owner == null or hexes.size() < 3:
		return
	var from: Vector2 = unit_position(owner.id) + Vector2(0, -40)
	var left: Vector2 = FightPalette.hex_center(hexes[1])
	var right: Vector2 = FightPalette.hex_center(hexes[hexes.size() - 1])
	_telegraphs.draw_line(from, left, Color(col, 0.7), 2.5)
	_telegraphs.draw_line(from, right, Color(col, 0.7), 2.5)
