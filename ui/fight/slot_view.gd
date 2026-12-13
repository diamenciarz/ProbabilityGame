class_name SlotView
extends Button
## One hand slot: the card, its cooldown ring while locked, the key that
## plays it, and a pop when the slot draws.

const CATEGORY_COLOURS: Array[Color] = [FightPalette.BRASS, FightPalette.PLUM, FightPalette.SIGNAL]
const FRAMES: Array[String] = ["card_frame_arts", "card_frame_rites", "card_frame_calls"]

var slot: int = 0
var card: CardData
var keepsake: bool = false
## Seconds left on the slot's cooldown and the fraction of it still to run.
var seconds_left: float = 0.0
var locked_fraction: float = 0.0
var playable: bool = false
var selected: bool = false
var key_text: String = ""
## Seconds a Jam on the card being aimed would lock this slot for (0: none).
var jam_preview: float = 0.0
## True while a telegraph is showing and playing this card would Answer it
## (Battle.answer_eligible) and the slot is ready: a faint brass edge glow
## pulses on the card. The HUD sets it every frame.
var answer_glow: bool = false
## False (reduced motion) holds the glow at a steady alpha.
var glow_pulse: bool = true
var _glow_t: float = 0.0

const GLOW_PERIOD_S: float = 1.2
const GLOW_ALPHA_MIN: float = 0.25
const GLOW_ALPHA_MAX: float = 0.6


func _init() -> void:
	custom_minimum_size = Vector2(150, 200)
	focus_mode = Control.FOCUS_NONE
	pivot_offset = custom_minimum_size / 2.0
	set_process(false)


## Turns the Answer edge glow on or off. It pulses only while on.
func set_answer_glow(on: bool) -> void:
	if on == answer_glow:
		return
	answer_glow = on
	_glow_t = 0.0
	set_process(on and glow_pulse)
	queue_redraw()


func set_glow_pulse(on: bool) -> void:
	if on == glow_pulse:
		return
	glow_pulse = on
	set_process(answer_glow and on)
	queue_redraw()


## The glow's alpha now: a slow breath between GLOW_ALPHA_MIN and GLOW_ALPHA_MAX,
## or the middle value without pulsing.
func glow_alpha() -> float:
	if not glow_pulse:
		return (GLOW_ALPHA_MIN + GLOW_ALPHA_MAX) / 2.0
	return lerpf(GLOW_ALPHA_MIN, GLOW_ALPHA_MAX, 0.5 - 0.5 * cos(TAU * _glow_t / GLOW_PERIOD_S))


func _process(delta: float) -> void:
	_glow_t += delta
	queue_redraw()


func show_state(p_card: CardData, p_keepsake: bool, secs: float, frac: float, p_playable: bool, p_selected: bool, p_jam: float = 0.0) -> void:
	if p_card == card and p_keepsake == keepsake and is_equal_approx(secs, seconds_left) and p_playable == playable and p_selected == selected and is_equal_approx(p_jam, jam_preview):
		return
	jam_preview = p_jam
	card = p_card
	keepsake = p_keepsake
	seconds_left = secs
	locked_fraction = frac
	playable = p_playable
	selected = p_selected
	queue_redraw()


## The draw pop when the slot unlocks and draws.
func pop() -> void:
	if not is_inside_tree():
		return
	scale = Vector2(1.15, 1.15)
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	var burst: Texture2D = AssetLookup.hud("draw_pop_burst")
	if burst != null:
		var s: TextureRect = TextureRect.new()
		s.texture = burst
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s.size = size
		add_child(s)
		var t2: Tween = s.create_tween()
		t2.tween_property(s, "modulate:a", 0.0, 0.4)
		t2.tween_callback(s.queue_free)


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	var font: Font = ThemeDB.fallback_font
	var cat: int = card.group if card != null else 0
	var col: Color = CATEGORY_COLOURS[cat]
	draw_rect(r, FightPalette.INK)
	var frame: Texture2D = AssetLookup.hud(FRAMES[cat] if card != null else "hand_slot_empty")
	if frame != null:
		draw_texture_rect(frame, r, false, Color(1, 1, 1, 1.0 if playable else 0.55))
	else:
		draw_rect(r.grow(-3.0), col.darkened(0.6))
	draw_rect(r, FightPalette.BONE if selected else col, false, 6.0 if selected else 3.0)
	if answer_glow and card != null:
		var a: float = glow_alpha()
		var glow: Texture2D = AssetLookup.answer_glow()
		if glow != null:
			draw_texture_rect(glow, r, false, Color(1, 1, 1, a))
		else:
			draw_rect(r.grow(-2.0), Color(FightPalette.BRASS.lightened(0.3), a), false, 6.0)
	if card != null:
		draw_string(font, Vector2(8, size.y - 58), card.display_name, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16.0, 17, FightPalette.BONE)
		draw_string(font, Vector2(8, size.y - 34), "%s s" % str(card.cooldown_seconds), HORIZONTAL_ALIGNMENT_CENTER, size.x - 16.0, 15, FightPalette.DIM)
	if keepsake:
		draw_circle(Vector2(size.x - 18, 18), 10.0, FightPalette.HOSTILE.darkened(0.3))
	if card != null and not card.drawbacks.is_empty():
		var badge: Texture2D = AssetLookup.hud("drawback_badge")
		if badge != null:
			draw_texture_rect(badge, Rect2(Vector2(6, 6), Vector2(28, 28)), false)
		else:
			draw_circle(Vector2(18, 18), 9.0, FightPalette.HOSTILE)
	if locked_fraction > 0.0:
		var c: Vector2 = Vector2(size.x / 2.0, size.y / 2.0 - 20.0)
		draw_rect(r, Color(0, 0, 0, 0.45))
		draw_arc(c, 44.0, 0.0, TAU, 40, Color(FightPalette.DIM, 0.6), 8.0)
		draw_arc(c, 44.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - locked_fraction), 40, FightPalette.LAMP, 8.0)
		draw_string(font, c + Vector2(-44, 8), "%.1f s" % seconds_left, HORIZONTAL_ALIGNMENT_CENTER, 88.0, 22, FightPalette.BONE)
	if jam_preview > 0.0:
		var chain: Texture2D = AssetLookup.hud("drawback_jam_slot")
		if chain != null:
			draw_texture_rect(chain, r, false)
		else:
			draw_rect(r, Color(FightPalette.HOSTILE, 0.25))
			draw_rect(r.grow(-2.0), FightPalette.HOSTILE, false, 4.0)
		draw_string(font, Vector2(0, 28), "Jam %s s" % str(snappedf(jam_preview, 0.1)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, FightPalette.HOSTILE.lightened(0.3))
	draw_string(font, Vector2(0, size.y - 6), key_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, FightPalette.LAMP)
