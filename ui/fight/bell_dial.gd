class_name BellDial
extends Control
## The Bell bar. Full the moment a Bell rings, then it drains to empty as
## the next Bell approaches. No count and no time.


## Width and height of the dial at its smallest. It draws to fit its rect.
const SIDE: float = 128.0

var fraction: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(p_fraction: float) -> void:
	fraction = clampf(p_fraction, 0.0, 1.0)
	queue_redraw()


## Remaining ticks over the Bell period. 1 just after a ring, 0 when the next ring is due.
static func fill_fraction(remaining_ticks: int, period_ticks: int) -> float:
	if period_ticks <= 0:
		return 0.0
	return clampf(float(maxi(remaining_ticks, 0)) / float(period_ticks), 0.0, 1.0)


## Bell length in ticks. RulesData.bell_seconds through the simulation clock.
static func period_ticks(rules: RulesData, clock: SimClock) -> int:
	if rules == null:
		return 1
	if clock != null:
		return maxi(clock.seconds_to_ticks(rules.bell_seconds), 1)
	return maxi(rules.seconds_to_ticks(rules.bell_seconds), 1)


## The fight's period is bell_ticks, copied at setup from the rules through the clock.
## A modifier that replaces the Bell length replaces this too.
static func fraction_for(battle: Battle) -> float:
	if battle == null:
		return 0.0
	var period: int = battle.bell_ticks
	if period <= 0:
		period = period_ticks(battle.rules, battle.clock)
	var remaining: int = maxi(battle.next_bell_tick - battle.tick, 0)
	return fill_fraction(remaining, period)


func _draw() -> void:
	var k: float = minf(size.x, size.y) / 156.0
	var c: Vector2 = size / 2.0
	var frame: Texture2D = AssetLookup.hud("bell_dial_frame")
	draw_circle(c, 70.0 * k, FightPalette.INK)
	if frame != null:
		draw_texture_rect(frame, Rect2(c - Vector2(78, 78) * k, Vector2(156, 156) * k), false)
	draw_arc(c, 62.0 * k, 0.0, TAU, 48, Color(FightPalette.DIM, 0.4), 10.0 * k)
	draw_arc(c, 62.0 * k, -PI / 2.0, -PI / 2.0 + TAU * fraction, 48, FightPalette.LAMP, 10.0 * k)
	if frame == null:
		var font: Font = ThemeDB.fallback_font
		draw_string(font, c + Vector2(-60, 10) * k, "Bell", HORIZONTAL_ALIGNMENT_CENTER, 120.0 * k, int(24 * k), FightPalette.BONE)
