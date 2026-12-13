class_name GloamClapper
extends RefCounted
## Old Gloam's clapper: one rim-to-rim swing per Gloam period.
## 0° hangs straight down. The rims are ±MAX_ANGLE.
##
## The swing is a pendulum. With rim speed ratio r (peak speed at the
## bottom, r times that at each rim):
##   A = max_angle / sqrt(1 - r²)
##   phi_rim = asin(max_angle / A)
##   phi = -phi_rim + 2 * phi_rim * u
##   angle = dir * A * sin(phi)
## r = 1 is a straight line from rim to rim, because A would be infinite.
##
## TODO: The phase comes from Old Gloam's Gloam Bell timer. That timer is
## specified in docs PR #66 (docs/rules/core-rules.md section 2.3 and
## docs/art-audio-guide.md section 16.2). Core does not expose it yet, so
## read_phase returns null and the clapper stays hidden.

const MAX_ANGLE: float = 35.0
const STRIKE_SECONDS: float = 0.12
const STRIKE_LEFT: StringName = &"clapper_strike_l"
const STRIKE_RIGHT: StringName = &"clapper_strike_r"
## Boss frames are 512×592. Feet sit at texture y 380, so a texture pixel
## (px, py) is sprite-local (px - 256, py - 380). PIVOT_TEXTURE is the
## fallback mouth, used when a phase has no clapper_hinge in the art table.
const PIVOT_TEXTURE: Vector2 = Vector2(256, 292)
const TEXTURE_FEET: Vector2 = Vector2(256, 380)
const BOSS_CANVAS: Vector2 = Vector2(512, 592)
const ROD_LENGTH: float = 130.0


static func pivot_on_sprite() -> Vector2:
	return PIVOT_TEXTURE - TEXTURE_FEET


## Sprite-local pivot for a boss phase. The art table's clapper_hinge wins.
## With no hinge, the hard-coded mouth stays put.
static func pivot_for_phase(phase_id: StringName) -> Vector2:
	var art: Dictionary = NightArt.phase_art(phase_id)
	var hinge: Variant = art.get("clapper_hinge", null)
	if hinge is Vector2:
		return (hinge as Vector2) - TEXTURE_FEET
	return pivot_on_sprite()


## +1 starts on the negative rim (screen right) and swings to the positive rim (screen left).
static func swing_dir(swing_index: int) -> float:
	return 1.0 if swing_index % 2 == 0 else -1.0


## Degrees from straight down. `phase` is 0 at a ring and 1 at the next.
static func clapper_angle(phase: float, swing_index: int, max_angle: float, rim_speed_ratio: float) -> float:
	var u: float = clampf(phase, 0.0, 1.0)
	var dir: float = swing_dir(swing_index)
	var r: float = clampf(rim_speed_ratio, 0.0, 1.0)
	if r >= 1.0:
		return dir * max_angle * (2.0 * u - 1.0)
	var amp: float = max_angle / sqrt(1.0 - r * r)
	var rim: float = asin(clampf(max_angle / amp, -1.0, 1.0))
	var phi: float = -rim + 2.0 * rim * u
	return dir * amp * sin(phi)


## Where the ball sits relative to the pivot after Godot's clockwise rotation.
## A point that hangs at (0, length) lands at (-length * sin θ, length * cos θ).
## Negative θ is to the right of the pivot; positive θ is to the left.
static func ball_offset(angle_degrees: float, length: float) -> Vector2:
	var t: float = deg_to_rad(angle_degrees)
	return Vector2(-sin(t) * length, cos(t) * length)


## Right flash when the ball's x is past the pivot, left when it is short of it.
static func strike_for_x(ball_x: float, pivot_x: float) -> StringName:
	if ball_x > pivot_x:
		return STRIKE_RIGHT
	if ball_x < pivot_x:
		return STRIKE_LEFT
	return STRIKE_RIGHT


## The strike for this swing's ring. The side is the ball's x at that rim, not the sign of the angle.
static func strike_anim(swing_index: int, max_angle: float, rim_speed_ratio: float) -> StringName:
	var rim: float = clapper_angle(0.0, swing_index, max_angle, rim_speed_ratio)
	var ball: Vector2 = ball_offset(rim, ROD_LENGTH)
	return strike_for_x(ball.x, 0.0)


static func icon_visible(alive: bool, on_screen: bool, has_phase: bool) -> bool:
	return alive and not on_screen and has_phase


## Ticks in one Gloam period. `period_bells` is numerator / denominator from data.
static func period_ticks(period_bells: Vector2i, rules: RulesData, clock: SimClock) -> int:
	if rules == null or period_bells.y == 0 or period_bells.x <= 0:
		return 0
	var seconds: float = float(period_bells.x) / float(period_bells.y) * rules.bell_seconds
	if seconds <= 0.0:
		return 0
	if clock != null:
		return maxi(clock.seconds_to_ticks(seconds), 1)
	return maxi(rules.seconds_to_ticks(seconds), 1)


## `elapsed_ticks` 0 is a ring. The next ring starts the next swing at phase 0.
static func from_elapsed(elapsed_ticks: int, p_period_ticks: int) -> GloamPhase:
	var out: GloamPhase = GloamPhase.new()
	out.period_ticks = p_period_ticks
	if p_period_ticks <= 0:
		return out
	var elapsed: int = maxi(elapsed_ticks, 0)
	out.swing_index = elapsed / p_period_ticks
	out.phase = float(elapsed % p_period_ticks) / float(p_period_ticks)
	return out


## Boss or clapper data wins. Otherwise the UI config.
static func rim_speed_ratio(enemy: EnemyData = null) -> float:
	if enemy != null:
		var direct: Variant = enemy.get(&"rim_speed_ratio")
		if direct is float or direct is int:
			return clampf(float(direct), 0.0, 1.0)
		var extra: Variant = enemy.get(&"extra_bell")
		if extra is Object:
			var from_extra: Variant = (extra as Object).get(&"rim_speed_ratio")
			if from_extra is float or from_extra is int:
				return clampf(float(from_extra), 0.0, 1.0)
	return clampf(GloamClapperConfig.load_default().rim_speed_ratio, 0.0, 1.0)


static func ratio_of(phase: GloamPhase, enemy: EnemyData = null) -> float:
	if phase != null and phase.has_ratio:
		return clampf(phase.rim_speed_ratio, 0.0, 1.0)
	return rim_speed_ratio(enemy)


## The live Gloam phase, or null when the fight has no such timer.
static func read_phase(battle: Battle) -> GloamPhase:
	if battle == null:
		return null
	var found: GloamPhase = _phase_on(battle)
	if found != null:
		return _finish(found, null)
	for u: Unit in battle.units:
		if u.enemy == null or u.enemy.id != &"old_gloam":
			continue
		found = _phase_on(u)
		if found == null:
			found = _phase_on(u.enemy)
		if found != null:
			return _finish(found, u.enemy)
		found = _phase_from_elapsed(u, battle)
		if found != null:
			return _finish(found, u.enemy)
	return null


static func _finish(phase: GloamPhase, enemy: EnemyData) -> GloamPhase:
	if not phase.has_ratio:
		phase.rim_speed_ratio = rim_speed_ratio(enemy)
		phase.has_ratio = true
	return phase


static func _phase_on(obj: Object) -> GloamPhase:
	if obj == null:
		return null
	var timer: Variant = obj.get(&"gloam_timer")
	if not (timer is Object):
		timer = obj.get(&"extra_bell_timer")
	if timer is Object:
		var from_timer: GloamPhase = _phase_from_timer(timer as Object)
		if from_timer != null:
			return from_timer
	var phase_v: Variant = obj.get(&"gloam_phase")
	if not (phase_v is float) and not (phase_v is int):
		return null
	var phase: GloamPhase = GloamPhase.new()
	phase.phase = float(phase_v)
	var swing_v: Variant = obj.get(&"gloam_swing")
	if swing_v is int or swing_v is float:
		phase.swing_index = int(swing_v)
	return phase


static func _phase_from_timer(timer: Object) -> GloamPhase:
	var phase_v: Variant = timer.get(&"phase")
	if not (phase_v is float) and not (phase_v is int):
		return null
	var phase: GloamPhase = GloamPhase.new()
	phase.phase = float(phase_v)
	var swing_v: Variant = timer.get(&"swing_index")
	if swing_v is int or swing_v is float:
		phase.swing_index = int(swing_v)
	var ratio_v: Variant = timer.get(&"rim_speed_ratio")
	if ratio_v is float or ratio_v is int:
		phase.rim_speed_ratio = float(ratio_v)
		phase.has_ratio = true
	return phase


## A timer that stores elapsed ticks, with the period on the enemy's extra bell.
static func _phase_from_elapsed(u: Unit, battle: Battle) -> GloamPhase:
	var elapsed_v: Variant = u.get(&"gloam_elapsed_ticks")
	if not (elapsed_v is int) and not (elapsed_v is float):
		return null
	if battle == null:
		return null
	var period: Vector2i = _period_bells(u.enemy)
	if period.y == 0:
		return null
	var ticks: int = period_ticks(period, battle.rules, battle.clock)
	if ticks <= 0:
		return null
	return from_elapsed(int(elapsed_v), ticks)


static func _period_bells(enemy: EnemyData) -> Vector2i:
	if enemy == null:
		return Vector2i.ZERO
	var extra: Variant = enemy.get(&"extra_bell")
	if extra is Object:
		var ratio: Variant = (extra as Object).get(&"period_bells")
		if ratio is Vector2i:
			return ratio as Vector2i
	var direct: Variant = enemy.get(&"gloam_period_bells")
	if direct is Vector2i:
		return direct as Vector2i
	return Vector2i.ZERO
