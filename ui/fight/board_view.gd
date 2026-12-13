class_name BoardView
extends Node2D
## The hex board of one fight: tiles from the arena, butter and terrain,
## highlights, enemy telegraphs, units, damage numbers and VFX, and the
## camera (zoom, edge pan, arena clamp). It reads the Battle and never changes it.

const IMPACT_SECONDS: float = 0.3
## Dread art (docs/art/asset-manifest.md), under res://assets/ui/telegraphs/.
const DREAD_OUTLINE: String = "dread/dread_hex_outline"
const DREAD_FILL: String = "dread/dread_hex_fill"
const DREAD_BADGE: String = "dread/dread_badge"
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
## Hexes a Kick drawback would push the player through (the last is where
## they land), and whether that is unsafe.
var kick_path: Array[Vector2i] = []
var kick_danger: bool = false
## Guarded monsters that would hurt the player back, and the total damage.
var guard_hexes: Array[Vector2i] = []
var reflected_damage: int = 0
## Push and skid paths. Off hides them and falls back to the Kick arrow.
var show_skid_paths: bool = true
## Paths of the card under the pointer. Enemy paths come from the battle.
var card_paths: Array[PathForecast] = []

var _tiles: Node2D
var _overlay: Node2D
var _telegraphs: Node2D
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


func is_board_hex(h: Vector2i) -> bool:
	return battle.board.cell(h) != Board.Cell.NONE


# --- State --------------------------------------------------------------------

## Brings units, overlays and telegraphs up to date with the Battle.
func refresh() -> void:
	for u: Unit in battle.units:
		var v: UnitView = _views.get(u.id, null)
		if v == null:
			if not u.alive:
				continue
			v = UnitView.new()
			var frames: SpriteFrames = null
			if u.is_hero():
				frames = AssetLookup.hero_frames(u.hero.class_data.id)
			elif u.enemy != null:
				frames = AssetLookup.enemy_frames(u.enemy.id)
			v.setup(u, frames)
			_units.add_child(v)
			_views[u.id] = v
		if v.dead:
			continue
		v.sync(u)
		if u.on_board() and FightPalette.hex_center(u.hex) != v.position:
			v.move_to(u.hex)
		if not u.alive and not v.dead:
			v.die()
	_tiles.queue_redraw()
	_overlay.queue_redraw()
	_telegraphs.queue_redraw()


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
	kick_path = []
	kick_danger = false
	guard_hexes = []
	reflected_damage = 0
	card_paths = []
	_overlay.queue_redraw()
	_telegraphs.queue_redraw()


## Highlights for aiming a card: `valid` hexes to pick, and what the core's
## preview says the aimed play would hit, who it would hurt, and where a
## Kick would land. `friendly` false hides the ally warnings (setting).
func set_preview(valid: Array[Vector2i], p: AimPreview, friendly: bool = true, drawbacks: bool = true) -> void:
	valid_hexes = valid
	area_hexes = p.hit_hexes
	danger_hexes = []
	if friendly:
		danger_hexes = p.friendly_hexes
	kick_path = []
	kick_danger = false
	guard_hexes = p.guard_hexes
	reflected_damage = p.reflected_damage
	if drawbacks:
		var kick: AimPreview.DrawbackCost = p.cost_of(DrawbackData.Kind.KICK)
		if kick != null:
			kick_path = kick.kick_path
			kick_danger = kick.kick_danger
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


## The Volley badge over the shared target: x2 for the second card, x3 after.
func volley_badge(target_id: int, count: int, percent: int) -> Node2D:
	var v: UnitView = _views.get(target_id, null)
	if v == null:
		return null
	var badge: Node2D = Node2D.new()
	badge.name = "VolleyBadge"
	badge.position = v.position + Vector2(70, -200)
	var tex: Texture2D = AssetLookup.hud("volley_badge_x3" if count >= 3 else "volley_badge_x2")
	if tex != null:
		var s: Sprite2D = Sprite2D.new()
		s.texture = tex
		s.scale = Vector2(0.75, 0.75)
		badge.add_child(s)
	var l: Label = Label.new()
	l.text = "VOLLEY ×%s" % _percent_text(percent)
	l.position = Vector2(-90, 40)
	l.size = Vector2(180, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override(&"font_color", FightPalette.BRASS)
	l.add_theme_font_size_override(&"font_size", 26)
	badge.add_child(l)
	if tex == null:
		var c: Label = Label.new()
		c.text = "×%d" % mini(count, 3)
		c.position = Vector2(-40, -30)
		c.size = Vector2(80, 60)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_theme_font_size_override(&"font_size", 44)
		c.add_theme_color_override(&"font_color", FightPalette.BRASS)
		badge.add_child(c)
	_fx.add_child(badge)
	var tw: Tween = badge.create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(badge, "modulate:a", 0.0, 0.4)
	tw.tween_callback(badge.queue_free)
	return badge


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

func _draw_hex_art(layer: Node2D, tex: Texture2D, h: Vector2i, scale_by: float = 1.0, modulate_by: Color = Color.WHITE) -> void:
	var size: Vector2 = tex.get_size() * AssetLookup.HEX_ART_SCALE * scale_by
	layer.draw_texture_rect(tex, Rect2(FightPalette.hex_center(h) - size / 2.0, size), false, modulate_by)


func _draw_tiles() -> void:
	var board: Board = battle.board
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
		var tex: Texture2D = AssetLookup.tile(file)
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
	if not kick_path.is_empty() and not show_skid_paths:
		_draw_kick()
	if has_hover:
		var tex: Texture2D = AssetLookup.tile("highlight_hover")
		if tex != null:
			_draw_hex_art(_overlay, tex, hover)
		else:
			_outline(hover, FightPalette.BONE, 4.0, Color(FightPalette.BONE, 0.12))


## The Kick drawback: an arrow from the hero along the push, and the landing
## hex, red when it is unsafe.
func _draw_kick() -> void:
	var col: Color = FightPalette.HOSTILE if kick_danger else FightPalette.BONE
	var land: Vector2i = kick_path.back()
	var self_tex: Texture2D = AssetLookup.hud("drawback_self_hex")
	for h: Vector2i in kick_path:
		if h != land and kick_danger and self_tex != null:
			_draw_hex_art(_overlay, self_tex, h)
	var tex: Texture2D = AssetLookup.hud("drawback_kick_landing")
	if kick_danger and self_tex != null:
		_draw_hex_art(_overlay, self_tex, land)
	if tex != null:
		_draw_hex_art(_overlay, tex, land, 1.0, Color(1, 0.55, 0.55) if kick_danger else Color.WHITE)
	else:
		_outline(land, col, 5.0, Color(col, 0.2))
	var from: Vector2 = unit_position(hero_id) + Vector2(0, -20)
	var to: Vector2 = FightPalette.hex_center(land)
	_overlay.draw_line(from, to, col, 5.0)
	var dir: Vector2 = (to - from).normalized()
	if dir != Vector2.ZERO:
		var side: Vector2 = dir.orthogonal() * 14.0
		_overlay.draw_colored_polygon(PackedVector2Array([to, to - dir * 24.0 + side, to - dir * 24.0 - side]), col)


func _outline(h: Vector2i, col: Color, width: float, fill: Color) -> void:
	var pts: PackedVector2Array = FightPalette.hex_points(FightPalette.hex_center(h), HexCoord.HEX_SIZE - 4.0)
	if fill.a > 0.0:
		_overlay.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	_overlay.draw_polyline(pts, col, width)


## Dread (core rules 6.4): a thick double outline on every hex, drawn over
## the aimed or marked hex so its colour still shows.
func _draw_dread_hex(h: Vector2i, progress: float) -> void:
	var fill: Texture2D = AssetLookup.telegraph(DREAD_FILL)
	var outline: Texture2D = AssetLookup.telegraph(DREAD_OUTLINE)
	if fill != null:
		_draw_hex_art(_telegraphs, fill, h, maxf(progress, 0.05))
	if outline != null:
		_draw_hex_art(_telegraphs, outline, h)
		return
	var c: Vector2 = FightPalette.hex_center(h)
	for inset: float in [3.0, 15.0]:
		var pts: PackedVector2Array = FightPalette.hex_points(c, HexCoord.HEX_SIZE - inset)
		pts.append(pts[0])
		_telegraphs.draw_polyline(pts, FightPalette.HOSTILE, 5.0)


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


## The skull on a Dread intent's order badge (drawn above the number).
func _draw_dread_badge(badge: Vector2) -> void:
	var tex: Texture2D = AssetLookup.telegraph(DREAD_BADGE)
	if tex != null:
		_telegraphs.draw_texture_rect(tex, Rect2(badge - Vector2(32, 32), Vector2(64, 64)), false)
		return
	_telegraphs.draw_arc(badge, 23.0, 0.0, TAU, 24, FightPalette.HOSTILE, 4.0)
	draw_skull(_telegraphs, badge + Vector2(0, -36), 12.0, FightPalette.BONE)


## Shape fallback for the Dread skull: a cranium, two eyes and a jaw.
static func draw_skull(canvas: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	canvas.draw_circle(at, r, col)
	canvas.draw_rect(Rect2(at + Vector2(-r * 0.6, r * 0.5), Vector2(r * 1.2, r * 0.7)), col)
	canvas.draw_circle(at + Vector2(-r * 0.4, 0.0), r * 0.28, FightPalette.INK)
	canvas.draw_circle(at + Vector2(r * 0.4, 0.0), r * 0.28, FightPalette.INK)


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
			continue
		var summon: bool = owner != null and owner.team == Unit.Team.HEROES
		var aimed: bool = it.data.anchor == IntentData.Anchor.AIMED
		var prefix: String = "summon" if summon else ("aimed" if aimed else "marked")
		var col: Color = FightPalette.SIGNAL if summon else (FightPalette.aimed if aimed else FightPalette.marked)
		var due: int = battle.intent_due_tick(it)
		var span: int = maxi(due - it.declared_tick, 1)
		var progress: float = clampf(float(battle.tick - it.declared_tick) / float(span), 0.0, 1.0)
		# Per-monster telegraph art from the night tables (NightArt), else the anchor's own.
		var art: Dictionary = {} if summon else NightArt.intent_art(it.data.id)
		var outline: Texture2D = _night_tel(art, "hex_outline", prefix + "_hex_outline")
		var fill: Texture2D = _night_tel(art, "hex_fill", prefix + "_hex_fill")
		for h: Vector2i in hexes:
			if not is_board_hex(h):
				continue
			var c: Vector2 = FightPalette.hex_center(h)
			if fill != null:
				_draw_hex_art(_telegraphs, fill, h, maxf(progress, 0.05), Color(col if summon else Color.WHITE, 0.85))
			else:
				_telegraphs.draw_colored_polygon(FightPalette.hex_points(c, (HexCoord.HEX_SIZE - 6.0) * maxf(progress, 0.05)), Color(col, 0.45))
			if outline != null:
				_draw_hex_art(_telegraphs, outline, h)
			else:
				var pts: PackedVector2Array = FightPalette.hex_points(c, HexCoord.HEX_SIZE - 6.0)
				pts.append(pts[0])
				_telegraphs.draw_polyline(pts, col, 4.0)
			if it.data.dread:
				_draw_dread_hex(h, progress)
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
			_telegraphs.draw_line(unit_position(owner.id) + Vector2(0, -40), anchor, col, 3.0)
		# Damage in the first hex; order badge with a countdown ring, and the
		# speed and time left beside it.
		_telegraphs.draw_string_outline(font, anchor + Vector2(-50, 14), str(it.damage), HORIZONTAL_ALIGNMENT_CENTER, 100.0, 44, 8, FightPalette.INK)
		_telegraphs.draw_string(font, anchor + Vector2(-50, 14), str(it.damage), HORIZONTAL_ALIGNMENT_CENTER, 100.0, 44, FightPalette.BONE)
		var badge: Vector2 = anchor + Vector2(0, -52)
		_telegraphs.draw_circle(badge, 20.0, FightPalette.INK)
		_telegraphs.draw_arc(badge, 20.0, 0.0, TAU, 24, col, 3.0)
		if it.data.dread:
			_draw_dread_badge(badge)
		var ring: Texture2D = _night_tel(art, "badge_ring", "")
		if ring != null:
			var rs: Vector2 = ring.get_size() * 0.9
			_telegraphs.draw_texture_rect(ring, Rect2(badge - rs / 2.0, rs), false)
		_telegraphs.draw_arc(badge, 26.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - progress), 24, Color(col, 0.9), 4.0)
		_telegraphs.draw_string(font, badge + Vector2(-20, 9), str(it.order), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 24, FightPalette.BONE)
		var secs: float = maxf(float(due - battle.tick) / float(battle.rules.tick_rate), 0.0)
		var label: String = "%s%s %.1f s" % ["Dread " if it.data.dread else "", it.speed_name().capitalize(), secs]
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


func _draw_bump_label(h: Vector2i, n: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var slot: Vector2 = FightPalette.hex_center(h) + BUMP_SLOT
	var text: String = "+%d" % n
	var at: Vector2 = slot + Vector2(-18, 5)
	_telegraphs.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 36.0, BUMP_LABEL_SIZE, 4, PathStyle.color(&"outline"))
	_telegraphs.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 36.0, BUMP_LABEL_SIZE, PathStyle.color(&"splash_ring"))
