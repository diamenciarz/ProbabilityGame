class_name UnitView
extends Node2D
## One unit on the board: its sprite (or a shape when the art is missing),
## player ring, HP bar, Ward and statuses. It only shows state the Battle
## already has and plays animations the fight screen asks for.

signal clapper_struck(anim: StringName)

const BAR_WIDTH: float = 100.0
const BAR_Y: float = -168.0
## Height of the drawn shape when there is no sprite.
const SHAPE_HEIGHT: float = 120.0

var unit_id: int = -1
var is_hero: bool = false
var is_monster: bool = false
var is_summon: bool = false
var player_index: int = 0
var title: String = ""
var hp: int = 1
var max_hp: int = 1
## Boss phase thresholds, as fractions of the HP bar (65% and 30% for Old Gloam).
var phase_notches: PackedFloat32Array = PackedFloat32Array()
var ward: int = 0
var status_text: String = ""
var downed: bool = false
var dead: bool = false
## Guards (core rules 6.5): Riposte held, Barnacle shell left.
var riposte: bool = false
var shell: int = 0
var mould: bool = false
## A live Detune (shift_bell) on this unit: the tuning-fork badge.
var detune: bool = false
## Long Night elite affix label, or empty.
var affix_label: String = ""
var sprite: AnimatedSprite2D
## Night 5 Tuning Weight painting. Null for every other unit.
var prop: Texture2D
## Old Gloam only. Hidden until a Gloam phase is supplied.
var clapper: GloamClapperView
var _shape_colour: Color = FightPalette.BONE
var _flash: float = 0.0
var _tween: Tween
## Live status families drawn as painterly washes under the sprite.
var status_cues: Array[Dictionary] = []
var _knock: Tween


## Builds the view for `u`. `frames` may be null (shape fallback).
func setup(u: Unit, frames: SpriteFrames) -> void:
	unit_id = u.id
	is_hero = u.is_hero()
	is_monster = u.kind == Unit.Kind.MONSTER
	is_summon = u.kind == Unit.Kind.SUMMON
	name = "Unit%d" % u.id
	if is_hero:
		title = u.hero.class_data.display_name
		player_index = u.hero.player_id
		_shape_colour = FightPalette.PLAYER_RINGS[player_index % FightPalette.PLAYER_RINGS.size()]
	elif is_monster:
		title = u.enemy.display_name
		if u.enemy.elite_affix != &"":
			affix_label = String(u.enemy.elite_affix).capitalize()
			title = "%s · %s" % [title, affix_label]
		_shape_colour = FightPalette.BILE
	else:
		title = u.summon.display_name if u.summon != null else String(u.name)
		_shape_colour = FightPalette.SIGNAL
	if u.name == &"brass_weight" or u.name == &"iron_weight":
		prop = AssetLookup.night5_art(u.name)
	if frames != null:
		sprite = AnimatedSprite2D.new()
		sprite.name = "Sprite"
		sprite.sprite_frames = frames
		sprite.centered = true
		sprite.offset = AssetLookup.SPRITE_OFFSET
		sprite.scale = AssetLookup.SPRITE_SCALE
		add_child(sprite)
		sprite.animation_finished.connect(_on_animation_finished)
		play(&"idle")
	if u.enemy != null and u.enemy.id == &"old_gloam":
		_add_clapper(u)
	position = FightPalette.hex_center(u.hex)
	sync(u)


func _add_clapper(u: Unit) -> void:
	clapper = GloamClapperView.new()
	clapper.name = "Clapper"
	clapper.visible = false
	clapper.rim_hit.connect(func(anim: StringName) -> void: clapper_struck.emit(anim))
	_place_clapper(u)
	if sprite != null:
		sprite.add_child(clapper)
	else:
		add_child(clapper)


## The boss phase id, or empty when this unit has no phases.
func _boss_phase_id(u: Unit) -> StringName:
	if u.enemy == null or u.enemy.phases.is_empty():
		return &""
	var i: int = clampi(u.phase_index, 0, u.enemy.phases.size() - 1)
	return u.enemy.phases[i].id


## Hinge from the art table when the boss sprite is there. The shape
## fallback keeps its own offset, and a missing hinge keeps the hard-coded mouth.
func _place_clapper(u: Unit) -> void:
	if clapper == null:
		return
	if sprite == null:
		clapper.position = Vector2(0, -70)
		return
	clapper.position = GloamClapper.pivot_for_phase(_boss_phase_id(u))


## Shows the Gloam swing, or hides the clapper when `phase` is null.
func apply_gloam(phase: GloamPhase) -> void:
	if clapper != null:
		clapper.apply_phase(phase)


## Copies what the view shows from the unit.
func sync(u: Unit) -> void:
	var now_mould: bool = u.shell_guard != null and u.shell_guard.kind == GuardData.Kind.MOULD
	var changed: bool = hp != u.hp or max_hp != u.max_hp or ward != u.ward or riposte != (u.riposte != null) or shell != u.shell or mould != now_mould
	riposte = u.riposte != null
	shell = u.shell
	mould = now_mould
	hp = maxi(u.hp, 0)
	max_hp = u.max_hp
	ward = u.ward
	phase_notches = PackedFloat32Array()
	if u.enemy != null:
		for phase: BossPhaseData in u.enemy.phases:
			if phase.hp_below_percent < 100:
				phase_notches.append(float(phase.hp_below_percent) / 100.0)
	var parts: PackedStringArray = PackedStringArray()
	for id: StringName in u.statuses:
		var inst: StatusInstance = u.statuses[id]
		var n: String = inst.data.display_name if not inst.data.display_name.is_empty() else String(id)
		parts.append(n + (" %d" % inst.stacks if inst.stacks > 1 else ""))
	var st: String = ", ".join(parts)
	var now_downed: bool = u.hero != null and u.hero.downed
	var cues: Array[Dictionary] = []
	for id: StringName in u.statuses:
		var inst: StatusInstance = u.statuses[id]
		var el: StringName = inst.data.element if inst.data != null else &""
		cues.append(CombatJuice.status_cue(id, el))
	if detune:
		cues.append(CombatJuice.status_cue(&"detune"))
	status_cues = cues
	if changed or st != status_text or now_downed != downed:
		status_text = st
		downed = now_downed
		queue_redraw()
	elif not cues.is_empty():
		queue_redraw()
	_place_clapper(u)


## Plays a sprite animation if the art has it; idle comes back afterwards.
func play(anim: StringName) -> void:
	if anim == &"hit":
		_flash = 1.0
		queue_redraw()
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return
	if dead and anim != &"down":
		return
	sprite.play(anim)


func _on_animation_finished() -> void:
	if sprite.animation != &"down" and not dead:
		sprite.play(&"idle")


## Slides to `hex` over `seconds`.
func move_to(hex: Vector2i, seconds: float = 0.15) -> void:
	var target: Vector2 = FightPalette.hex_center(hex)
	if position == target:
		return
	if _tween != null:
		_tween.kill()
	if seconds <= 0.0 or not is_inside_tree():
		position = target
		return
	play(&"move")
	_tween = create_tween()
	_tween.tween_property(self, "position", target, seconds)
	_tween.tween_callback(func() -> void: play(&"idle"))


## Directional knock-bump and squash-and-stretch. Reduced motion skips it.
func knock_bump(dir: Vector2, weight: StringName, reduced_motion: bool = false) -> void:
	var profile: Dictionary = CombatJuice.knock_profile(weight, reduced_motion)
	var bump: float = float(profile["bump_px"])
	if bump <= 0.0 or not is_inside_tree():
		return
	if _knock != null:
		_knock.kill()
	var squash: Vector2 = profile["squash"] as Vector2
	var stretch: Vector2 = profile["stretch"] as Vector2
	var away: Vector2 = dir.normalized() * bump if dir != Vector2.ZERO else Vector2(bump, 0.0)
	var home: Vector2 = position
	_knock = create_tween()
	_knock.tween_property(self, "scale", squash, 0.05)
	_knock.parallel().tween_property(self, "position", home + away, 0.05)
	_knock.tween_property(self, "scale", stretch, 0.06)
	_knock.tween_property(self, "scale", Vector2.ONE, 0.08)
	_knock.parallel().tween_property(self, "position", home, 0.08)


## Brief pop when a boss swaps phase frames.
func phase_pop(reduced_motion: bool = false) -> void:
	if reduced_motion or not is_inside_tree():
		queue_redraw()
		return
	if _knock != null:
		_knock.kill()
	scale = Vector2.ONE * 0.86
	_knock = create_tween()
	_knock.tween_property(self, "scale", Vector2.ONE * 1.12, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_knock.tween_property(self, "scale", Vector2.ONE, 0.1)


func die() -> void:
	dead = true
	play(&"down")
	if not is_inside_tree():
		visible = false
		return
	var tw: Tween = create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void: visible = false)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 4.0, 0.0)
		queue_redraw()


func _draw() -> void:
	# Player ring under a hero's feet.
	if is_hero:
		var ring: Color = _shape_colour
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 40.0, 0.0, TAU, 40, ring, 5.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_status_cues()
	if sprite == null and prop != null:
		var size: Vector2 = prop.get_size() * 0.45
		draw_texture_rect(prop, Rect2(Vector2(-size.x * 0.5, -size.y), size), false)
	elif sprite == null:
		_draw_shape()
	elif _flash > 0.0:
		sprite.modulate = Color(1, 1, 1).lerp(Color(2, 2, 2), _flash)
	elif sprite != null:
		sprite.modulate = Color(0.6, 0.6, 0.6) if downed else Color.WHITE
	# HP bar. A Tuning Weight is an object and has none.
	if prop != null:
		return
	var frac: float = float(hp) / float(maxi(max_hp, 1))
	var bar: Rect2 = Rect2(-BAR_WIDTH / 2.0, BAR_Y, BAR_WIDTH, 12.0)
	draw_rect(bar.grow(3.0), FightPalette.INK)
	var fill_col: Color = FightPalette.HEAL if is_hero or is_summon else FightPalette.HOSTILE
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), fill_col)
	for notch: float in phase_notches:
		var x: float = bar.position.x + bar.size.x * notch
		draw_line(Vector2(x, bar.position.y - 2.0), Vector2(x, bar.position.y + bar.size.y + 2.0), FightPalette.BONE, 2.0)
	var font: Font = ThemeDB.fallback_font
	var text: String = "%d/%d" % [hp, max_hp]
	if ward > 0:
		text += "  +%d Ward" % ward
	draw_string_outline(font, Vector2(-BAR_WIDTH, BAR_Y - 8.0), text, HORIZONTAL_ALIGNMENT_CENTER, BAR_WIDTH * 2.0, 26, 6, FightPalette.INK)
	draw_string(font, Vector2(-BAR_WIDTH, BAR_Y - 8.0), text, HORIZONTAL_ALIGNMENT_CENTER, BAR_WIDTH * 2.0, 26, FightPalette.BONE)
	if not status_text.is_empty():
		draw_string_outline(font, Vector2(-BAR_WIDTH * 1.2, 34.0), status_text, HORIZONTAL_ALIGNMENT_CENTER, BAR_WIDTH * 2.4, 22, 6, FightPalette.INK)
		draw_string(font, Vector2(-BAR_WIDTH * 1.2, 34.0), status_text, HORIZONTAL_ALIGNMENT_CENTER, BAR_WIDTH * 2.4, 22, FightPalette.LAMP)
	if detune:
		var fork: Texture2D = detune_icon()
		if fork != null:
			draw_texture_rect(fork, Rect2(-22.0, -96.0, 44.0, 44.0), false)
	_draw_guards(font)
	if affix_label != "":
		var badge: Vector2 = Vector2(-BAR_WIDTH / 2.0 - 26.0, BAR_Y + 6.0)
		draw_circle(badge, 16.0, FightPalette.INK)
		draw_circle(badge, 14.0, FightPalette.BRASS)
		draw_string_outline(font, badge + Vector2(-14, 6), affix_label.substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 18, 4, FightPalette.INK)
		draw_string(font, badge + Vector2(-14, 6), affix_label.substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 18, FightPalette.BONE)
	if downed:
		draw_string(font, Vector2(-BAR_WIDTH, -60.0), "DOWNED", HORIZONTAL_ALIGNMENT_CENTER, BAR_WIDTH * 2.0, 22, FightPalette.HOSTILE)


## Guard icons beside the HP bar, so the danger shows before a card is aimed:
## crossed blades for Riposte, a shell with its number for Barnacle.
## The Detune tuning fork, shared with the stave badge.
func detune_icon() -> Texture2D:
	return AssetLookup.night5_art(FightHud.DETUNE_BADGE)


func _draw_guards(font: Font) -> void:
	var at: Vector2 = Vector2(BAR_WIDTH / 2.0 + 26.0, BAR_Y + 6.0)
	if riposte:
		var tex: Texture2D = AssetLookup.icon("guard_riposte")
		if tex != null:
			draw_texture_rect(tex, Rect2(at - Vector2(20, 20), Vector2(40, 40)), false)
		else:
			draw_circle(at, 20.0, FightPalette.INK)
			draw_line(at + Vector2(-12, -12), at + Vector2(12, 12), FightPalette.HOSTILE, 4.0)
			draw_line(at + Vector2(12, -12), at + Vector2(-12, 12), FightPalette.HOSTILE, 4.0)
			draw_line(at + Vector2(-14, 4), at + Vector2(-4, 14), FightPalette.BONE, 3.0)
			draw_line(at + Vector2(14, 4), at + Vector2(4, 14), FightPalette.BONE, 3.0)
		at.x += 44.0
	if shell > 0:
		var tex2: Texture2D = AssetLookup.icon("guard_barnacle")
		if tex2 != null:
			draw_texture_rect(tex2, Rect2(at - Vector2(20, 20), Vector2(40, 40)), false)
		else:
			var pts: PackedVector2Array = PackedVector2Array()
			for i: int in 9:
				var a: float = PI + PI * float(i) / 8.0
				pts.append(at + Vector2(cos(a) * 20.0, sin(a) * 20.0 + 8.0))
			draw_colored_polygon(pts, FightPalette.BRASS.darkened(0.3))
			draw_polyline(pts, FightPalette.BONE, 2.0)
		var label: String = "M" if mould else str(shell)
		draw_string_outline(font, at + Vector2(-20, 14), label, HORIZONTAL_ALIGNMENT_CENTER, 40.0, 22, 5, FightPalette.INK)
		draw_string(font, at + Vector2(-20, 14), label, HORIZONTAL_ALIGNMENT_CENTER, 40.0, 22, FightPalette.BONE)


## Painterly status washes and family marks under the unit. Headless and
## missing-art runs still draw the wash; they never load extra textures.
func _draw_status_cues() -> void:
	if status_cues.is_empty():
		return
	var i: int = 0
	for cue: Dictionary in status_cues:
		var col: Color = cue.get("colour", FightPalette.BONE) as Color
		var shape: StringName = StringName(str(cue.get("shape", "ring")))
		var y: float = -18.0 - float(i) * 6.0
		draw_set_transform(Vector2(0, 8), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 46.0 + float(i) * 3.0, Color(col, 0.22))
		draw_arc(Vector2.ZERO, 50.0 + float(i) * 3.0, 0.0, TAU, 28, Color(col, 0.7), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_draw_cue_mark(shape, Vector2(-36.0 + float(i) * 14.0, y), col)
		i += 1
		if i >= 4:
			break


func _draw_cue_mark(shape: StringName, at: Vector2, col: Color) -> void:
	match shape:
		&"crystal":
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -8), at + Vector2(6, 0), at + Vector2(0, 8), at + Vector2(-6, 0)]), col)
		&"wedge":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 6), at + Vector2(7, 6), at + Vector2(0, -8)]), col)
		&"droplet":
			draw_circle(at + Vector2(0, 2), 5.0, col)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -8), at + Vector2(4, 1), at + Vector2(-4, 1)]), col)
		&"puff":
			draw_circle(at, 5.0, Color(col, 0.85))
			draw_circle(at + Vector2(5, -2), 3.5, Color(col, 0.6))
		&"blot":
			draw_circle(at, 6.0, col)
			draw_circle(at + Vector2(4, 3), 3.0, col.darkened(0.2))
		&"bubble":
			draw_arc(at, 6.0, 0.0, TAU, 16, col, 2.0)
			draw_circle(at + Vector2(-2, -2), 1.5, FightPalette.BONE)
		&"drip":
			draw_circle(at, 4.0, col)
			draw_line(at, at + Vector2(0, 8), col, 2.0)
		&"pennant":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-2, -8), at + Vector2(8, -4), at + Vector2(-2, 0)]), col)
			draw_line(at + Vector2(-2, -8), at + Vector2(-2, 8), FightPalette.BRASS, 2.0)
		&"seal":
			draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), col)
			draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), FightPalette.BONE, false, 1.5)
		&"fork":
			draw_line(at + Vector2(0, 8), at + Vector2(0, -2), col, 2.0)
			draw_line(at + Vector2(-4, -8), at + Vector2(-4, -1), col, 2.0)
			draw_line(at + Vector2(4, -8), at + Vector2(4, -1), col, 2.0)
			draw_line(at + Vector2(-4, -1), at + Vector2(4, -1), col, 2.0)
		_:
			draw_arc(at, 6.0, 0.0, TAU, 16, col, 2.0)


## Shape fallback: a cloaked triangle for heroes, a dome for monsters, a
## square for summons, standing on the hex centre.
func _draw_shape() -> void:
	var col: Color = _shape_colour.lerp(Color.WHITE, _flash)
	if downed:
		col = col.darkened(0.5)
	var h: float = SHAPE_HEIGHT
	if is_hero:
		draw_colored_polygon(PackedVector2Array([Vector2(0, -h), Vector2(34, 0), Vector2(-34, 0)]), col.darkened(0.55))
		draw_circle(Vector2(0, -h + 6.0), 16.0, col)
	elif is_monster:
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in 17:
			var a: float = PI + PI * float(i) / 16.0
			pts.append(Vector2(cos(a) * 44.0, sin(a) * h * 0.8))
		draw_colored_polygon(pts, col.darkened(0.6))
		draw_polyline(pts, col, 3.0)
		draw_circle(Vector2(12, -h * 0.5), 6.0, col)
	else:
		draw_rect(Rect2(-28, -60, 56, 56), col.darkened(0.5))
		draw_rect(Rect2(-28, -60, 56, 56), col, false, 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(-90, 24), title, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 20, FightPalette.BONE)
