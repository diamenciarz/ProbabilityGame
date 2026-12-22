class_name CombatJuice
extends RefCounted
## Pure combat-juice helpers (art guide section 43). They never touch the
## simulation: hit-stop weights, combo-pop text and stagger, boss phase
## banners, telegraph urgency and overlap, and status cue families. Tests
## call them with no board and no AssetLookup art.

const HITSTOP_MS: Dictionary[StringName, int] = {
	&"standard": 30,
	&"heavy": 50,
	&"crit": 60,
	&"boss_phase": 80,
	&"friendly_fire": 40,
	&"collision": 50,
}
const COMBO_WINDOW_MS: int = 1400
const POP_STAGGER_BASE: float = -200.0
const POP_STAGGER_STEP: float = 1.2
const URGENCY_WINDOW_S: float = 1.0
const BOSSES: Array[StringName] = [&"old_gloam", &"vat_mother", &"auditor", &"the_unrung", &"unrung", &"precentor"]
## Night 1-5 signature families for hex and unit cues.
const STATUS_FAMILY: Dictionary[StringName, StringName] = {
	&"curdled": &"cheese", &"cheese_slick": &"cheese", &"rind_wrap": &"cheese", &"pungent_rind": &"cheese",
	&"lulled": &"milk",
	&"proving": &"broth", &"high_water": &"broth",
	&"salted": &"brine", &"let_it_in": &"brine", &"pickled": &"brine", &"salt_ground": &"brine",
	&"pressure": &"steam", &"pilot_flame": &"steam", &"banked_coals": &"steam",
	&"slag": &"tallow", &"exposed": &"tallow", &"gas_curfew": &"tallow",
	&"blotted": &"soot", &"iron_gall": &"soot", &"pitted": &"soot", &"corroded": &"soot",
	&"knell": &"bell_resonance", &"change_ringing": &"bell_resonance", &"count_the_changes": &"bell_resonance",
	&"bellwether": &"bell_resonance",
	&"policy": &"indemnity", &"binding_contract": &"indemnity",
	&"brace": &"hold", &"oilskins": &"hold",
}
const FAMILY_COLOUR: Dictionary[StringName, Color] = {
	&"cheese": Color("#F6E329"),
	&"milk": Color("#FAF6E9"),
	&"broth": Color("#677327"),
	&"brine": Color("#5BE99B"),
	&"tallow": Color("#D9B98A"),
	&"steam": Color("#BEC6CB"),
	&"soot": Color("#28309A"),
	&"bell_resonance": Color("#B08D46"),
	&"hold": Color("#42B6CB"),
	&"indemnity": Color("#A861F2"),
	&"detune": Color("#4F8A3A"),
}
const FAMILY_SHAPE: Dictionary[StringName, StringName] = {
	&"cheese": &"wedge",
	&"milk": &"droplet",
	&"broth": &"bubble",
	&"brine": &"crystal",
	&"tallow": &"drip",
	&"steam": &"puff",
	&"soot": &"blot",
	&"bell_resonance": &"ring",
	&"hold": &"pennant",
	&"indemnity": &"seal",
	&"detune": &"fork",
}


## Hit-stop milliseconds for a feel weight. Unknown weights give 0.
static func hitstop_ms_for_weight(weight: StringName) -> int:
	return HITSTOP_MS.get(weight, 0)


## Feel weight of a hit: friendly-fire, enemy-on-enemy collision, crit/boost,
## heavy (5+), else standard. Amount is presentation only.
static func hit_weight(amount: int, friendly_fire: bool, collision: bool, boosted: bool) -> StringName:
	if friendly_fire:
		return &"friendly_fire"
	if collision:
		return &"collision"
	if boosted or amount >= 8:
		return &"crit"
	if amount >= 5:
		return &"heavy"
	return &"standard"


## Knock-bump pixels and squash for a weight. Reduced motion returns zeros.
static func knock_profile(weight: StringName, reduced_motion: bool) -> Dictionary:
	if reduced_motion:
		return {"bump_px": 0.0, "squash": Vector2.ONE, "stretch": Vector2.ONE}
	var bump: float = 6.0
	var squash: Vector2 = Vector2(1.12, 0.88)
	match weight:
		&"heavy":
			bump = 10.0
			squash = Vector2(1.18, 0.82)
		&"crit":
			bump = 14.0
			squash = Vector2(1.24, 0.76)
		&"boss_phase":
			bump = 16.0
			squash = Vector2(1.28, 0.74)
		&"friendly_fire":
			bump = 8.0
			squash = Vector2(1.14, 0.86)
		&"collision":
			bump = 12.0
			squash = Vector2(1.2, 0.8)
	return {"bump_px": bump, "squash": squash, "stretch": Vector2(0.92, 1.1)}


## Readable pop copy for a juice kind.
static func pop_label(kind: StringName, amount: int = 0, detail: String = "") -> String:
	match kind:
		&"combo":
			return "COMBO x%d" % maxi(amount, 2)
		&"misfire":
			return "MISFIRE!"
		&"collision":
			return "COLLISION!"
		&"guard":
			return "GUARD" if amount <= 0 else "GUARD %d" % amount
		&"dice":
			return "DICE HIT" if detail.is_empty() else detail
		&"status":
			return detail if not detail.is_empty() else "STATUS"
		&"phase":
			return detail if not detail.is_empty() else "PHASE"
		_:
			return detail if not detail.is_empty() else String(kind).to_upper()


## Vertical offset of a stacked pop so labels do not overlap.
static func pop_stagger_y(stack: int, font_size: int = 40) -> float:
	return POP_STAGGER_BASE - float(maxi(stack, 0)) * float(maxi(font_size, 1)) * POP_STAGGER_STEP


## Combo count after a hero hit inside the window, else 1.
static func next_combo(previous: int, elapsed_ms: int) -> int:
	if previous <= 0 or elapsed_ms > COMBO_WINDOW_MS:
		return 1
	return previous + 1


## True when a combo pop should show (two or more hits).
static func combo_ready(count: int) -> bool:
	return count >= 2


## Banner payload for a boss phase shift.
static func boss_phase_banner(boss_id: StringName, phase_id: StringName, phase_name: String, boss_name: String) -> Dictionary:
	var title: String = phase_name if not phase_name.is_empty() else String(phase_id).capitalize()
	var who: String = boss_name if not boss_name.is_empty() else String(boss_id).capitalize()
	return {
		"title": title,
		"subtitle": who,
		"icon": String(boss_id),
		"boss_id": boss_id,
		"phase_id": phase_id,
		"known_boss": BOSSES.has(boss_id),
	}


## 0 before the last 1.0 s of a telegraph, rising to 1 at impact.
static func telegraph_urgency(seconds_left: float) -> float:
	if seconds_left > URGENCY_WINDOW_S or URGENCY_WINDOW_S <= 0.0:
		return 0.0
	return clampf(1.0 - seconds_left / URGENCY_WINDOW_S, 0.0, 1.0)


## Pulse alpha for the last-second telegraph fill. Steady at 1 with reduced motion.
static func telegraph_urgency_pulse(seconds_left: float, reduced_motion: bool = false) -> float:
	var u: float = telegraph_urgency(seconds_left)
	if u <= 0.0:
		return 0.0
	if reduced_motion:
		return 1.0
	return 0.55 + 0.45 * absf(sin(u * PI * 4.0))


## Who a telegraph hex overlaps: a hero (danger), another enemy (friendly-fire
## opportunity), or nobody. `occupants` rows are {hero, enemy, owner}.
static func telegraph_overlap_kind(occupants: Array[Dictionary]) -> StringName:
	var hero: bool = false
	var enemy: bool = false
	for row: Dictionary in occupants:
		if bool(row.get("hero", false)):
			hero = true
		elif bool(row.get("enemy", false)) and not bool(row.get("owner", false)):
			enemy = true
	if hero:
		return &"hero"
	if enemy:
		return &"enemy"
	return &"none"


## Outline colour for an overlap kind. None keeps the telegraph's own colour.
static func overlap_outline(kind: StringName, fallback: Color) -> Color:
	if kind == &"hero":
		return FightPalette.HOSTILE
	if kind == &"enemy":
		return FightPalette.LAMP
	return fallback


## Family, colour, shape and label for a status or signature cue.
static func status_cue(status_id: StringName, element: StringName = &"") -> Dictionary:
	var family: StringName = STATUS_FAMILY.get(status_id, &"")
	if family == &"":
		if status_id == &"detune" or status_id == &"shift_bell":
			family = &"detune"
		elif element != &"":
			family = _element_family(element)
		else:
			family = &"hold"
	var colour: Color = FAMILY_COLOUR.get(family, FightPalette.BONE)
	var shape: StringName = FAMILY_SHAPE.get(family, &"ring")
	var label: String = String(status_id).capitalize() if status_id != &"" else String(family).capitalize()
	return {"family": family, "colour": colour, "shape": shape, "label": label}


static func _element_family(element: StringName) -> StringName:
	match element:
		&"cheese":
			return &"cheese"
		&"milk":
			return &"milk"
		&"ferment":
			return &"broth"
		&"brine":
			return &"brine"
		&"steam":
			return &"steam"
		&"gaslight":
			return &"tallow"
		&"ink", &"rust":
			return &"soot"
		_:
			return &"hold"


## Scale-in curve for a pop: 0.55 -> peak -> 1. Reduced motion stays at 1.
static func pop_scale_at(t: float, reduced_motion: bool, peak: float = 1.22) -> float:
	if reduced_motion:
		return 1.0
	if t <= 0.0:
		return 0.55
	if t < 0.12:
		var u: float = t / 0.12
		u = u * u * (3.0 - 2.0 * u)
		return 0.55 + (peak - 0.55) * u
	if t < 0.24:
		var v: float = (t - 0.12) / 0.12
		v = v * v * (3.0 - 2.0 * v)
		return peak + (1.0 - peak) * v
	return 1.0
