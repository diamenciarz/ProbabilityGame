class_name BagGenerator
extends RefCounted
## The bag generator (docs/rules/dice.md section 8): a hidden score is rolled,
## becomes a value target, and a bag is built that lands on it. This is the
## GDScript port of `tools/balance/dice/bag_gen.py`; every number is in
## `BagGenData` (`data/rules/bag_gen.tres`). All randomness comes from the
## `SimRng` it is given, so one seed always gives the same bags. The host
## generates; clients only read the bags it sends.

## A bag under construction: dice are Arrays of six faces, a face is
## `{symbol id (String): count}` and a Blank is `{}`.
class GenBag extends RefCounted:
	var dice: Array[Array] = []
	var cooldown: float = 4.0
	var themes: Array[String] = []

	func copy() -> GenBag:
		var b: GenBag = GenBag.new()
		for d: Array in dice:
			var faces: Array = []
			for f: Variant in d:
				faces.append((f as Dictionary).duplicate())
			b.dice.append(faces)
		b.cooldown = cooldown
		b.themes = themes.duplicate()
		return b


var cfg: BagGenData
var rng: SimRng
var _v1000: float = 1.0
var _weights: Dictionary[String, float] = {}


func _init(p_cfg: BagGenData, p_rng: SimRng) -> void:
	cfg = p_cfg
	rng = p_rng
	var force_price: float = cfg.symbol_prices[&"force"]
	for s: StringName in cfg.symbol_prices:
		_weights[String(s)] = cfg.symbol_prices[s] / force_price
	var anchor: GenBag = _from_bag(cfg.starter_bag)
	_v1000 = value(anchor) / pow(1.0 + cfg.value_per_point, (float(cfg.starter_score) - 1000.0) / cfg.score_per_point)


# --- Public ---------------------------------------------------------------------

## A bag for a campaign Night (1 to 5) at a Fathom level.
func for_night(night: int, fathom: int, index: int = 0) -> BagData:
	return generate(roll_score(cfg.night_centre(night, fathom)), "n%d" % night, index)


## A bag for a Long Night wave at a Fathom level.
func for_long_night(wave: int, fathom: int, index: int = 0) -> BagData:
	return generate(roll_score(cfg.long_night_centre(wave, fathom)), "w%d" % wave, index)


## Normal around `centre`; a roll under `score_min` is reflected above it, a
## roll over `score_max` is clamped (dice 8.1).
func roll_score(centre: float) -> int:
	var s: float = centre + _gauss() * cfg.score_sd
	if s < float(cfg.score_min):
		s = float(cfg.score_min) + (float(cfg.score_min) - s)
	return int(roundf(minf(s, float(cfg.score_max))))


## The value target of a score, in Force per second.
func target(score: float) -> float:
	return _v1000 * pow(1.0 + cfg.value_per_point, (score - 1000.0) / cfg.score_per_point)


## Builds the bag for `score` (dice 8.3). `source` and `index` only seed the
## bag's name.
func generate(score: int, source: String = "", index: int = 0) -> BagData:
	var goal: float = target(float(score))
	var n: int = _pick_weighted(cfg.dice_weights) + 1
	var themes: Array[String] = []
	if rng.next_float() < cfg.mono_theme:
		var one: String = String(cfg.commons[_pick_weighted(cfg.theme_weights)])
		for i: int in n:
			themes.append(one)
	else:
		for i: int in n:
			themes.append(String(cfg.commons[_pick_weighted(cfg.theme_weights)]))

	# 1. Class shape: Blanks per die and cooldown follow the score's class curves.
	var m: float = _curve_at(cfg.blank_curve, float(score))
	var blanks: Array[int] = []
	for i: int in n:
		blanks.append(0 if m <= 0.0 else mini(cfg.blank_max, maxi(0, roundi(m + _gauss() * cfg.blank_jitter))))
	var c0: float = _curve_at(cfg.cooldown_curve, float(score)) * exp(_gauss() * cfg.cooldown_jitter)
	c0 = clampf(_round1(c0), cfg.cooldown_min, cfg.cooldown_max)
	var bag: GenBag = GenBag.new()
	bag.cooldown = c0
	for i: int in n:
		bag.dice.append(_base_die(themes[i], blanks[i]))
		bag.themes.append(themes[i])
	# A bag only gets as many dice as its score can pay for.
	while bag.dice.size() > 1 and value(bag) > goal:
		bag.dice.pop_back()
		bag.themes.pop_back()
	n = bag.dice.size()

	# 2. Faces: buy levers until the goal is reached, die chosen by focus share.
	var focus: Array[float] = []
	for i: int in n:
		focus.append(_gamma(cfg.die_focus_alpha))
	var t: float = clampf((float(score) - cfg.rare_weight_from_score) / (cfg.rare_weight_to_score - cfg.rare_weight_from_score), 0.0, 1.0)
	var rare_w: float = cfg.rare_weight_low + (cfg.rare_weight_high - cfg.rare_weight_low) * t
	var fails: int = 0
	while value(bag) < goal * (1.0 - cfg.tolerance) and fails < 12:
		var i: int = _pick_weighted_f(focus)
		var opts: Array[Array] = _lever_options(bag, i, rare_w)
		if opts.is_empty():
			focus[i] = 0.0
			var any_focus: bool = false
			for f: float in focus:
				if f > 0.0:
					any_focus = true
			if not any_focus:
				if bag.dice.size() >= 3:
					break
				# Every face is full: the bag takes another die (no Blanks this high).
				var th: String = String(cfg.commons[_pick_weighted(cfg.theme_weights)])
				bag.dice.append(_base_die(th, 0))
				bag.themes.append(th)
				focus.append(1.0)
			continue
		var lw: Array[float] = []
		for o: Array in opts:
			lw.append(o[0] as float)
		var lever: String = (opts[_pick_weighted_f(lw)] as Array)[1] as String
		var trial: GenBag = bag.copy()
		_apply_lever(trial, i, lever)
		if value(trial) <= goal * (1.0 + cfg.tolerance):
			bag = trial
			fails = 0
		else:
			fails += 1

	# 3. Close the gap (dice 8.3 step 5).
	var lo: float = c0 * (1.0 - cfg.cooldown_fit)
	var hi: float = c0 * (1.0 + cfg.cooldown_fit)
	_tune_cooldown(bag, goal, lo, hi)
	for _step: int in 150:
		var v: float = value(bag)
		if absf(log(v / goal)) <= cfg.tolerance:
			break
		var trial: GenBag = bag.copy()
		if v < goal:
			if not _promote(trial):
				break
		else:
			var i: int = rng.pick_index(trial.dice.size())
			var strongest: Dictionary = _strongest(trial.dice[i])
			if _face_symbols(strongest) <= 1:
				var all_flat: bool = true
				for d: Array in trial.dice:
					if _face_symbols(_strongest(d)) > 1:
						all_flat = false
				if all_flat:
					break
				continue
			_apply_lever(trial, i, "weaken")
		_tune_cooldown(trial, goal, lo, hi)
		if absf(log(value(trial) / goal)) < absf(log(v / goal)):
			bag = trial
	if absf(log(value(bag) / goal)) > cfg.tolerance:
		_tune_cooldown(bag, goal, -1.0, -1.0)
	for d: Array in bag.dice:
		d.sort_custom(_stronger_first)
	return _to_bag_data(bag, score, source, index)


## Every rule a bag breaks (dice 8.4); empty when it is legal.
func legal_problems(bag: BagData) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray(bag.problems())
	for die: DiceData in bag.dice:
		if die.symbol_faces.size() != 6:
			out.append("not a d6")
			continue
		var blanks: int = 0
		var rare_faces: int = 0
		for f: Dictionary in die.symbol_faces:
			if f.is_empty():
				blanks += 1
			if _face_total(f) > cfg.face_count_max:
				out.append("face count")
			if _has_rare(f):
				rare_faces += 1
				if _face_total(f) == 0:
					out.append("rare alone")
		if blanks > cfg.blank_max:
			out.append("blanks")
		if blanks == 6:
			out.append("all blank")
		if rare_faces > cfg.rare_faces_max:
			out.append("rare faces")
	return out


## Reference value of a stored bag, in Force per second.
func value_of(bag: BagData) -> float:
	return value(_from_bag(bag))


## `score` of the value, the inverse of `target`.
func score_of_value(v: float) -> float:
	return 1000.0 + cfg.score_per_point * log(v / _v1000) / log(1.0 + cfg.value_per_point)


## Lowers a symbol face onto the pip tokens the fight engine rolls today:
## Force is that many pips, Motion and Ward their token, any rare a star, a
## Blank "blank", Spring a one-pip face. Lossy on purpose: the symbol face is
## what a die is, the token only keeps today's engine from meeting an empty die.
static func lower_face(face: Dictionary) -> String:
	if face.is_empty():
		return "blank"
	for s: Variant in face:
		if not ["force", "motion", "ward", "spring"].has(str(s)):
			return "star"
	if face.has("force"):
		return str(clampi(int(face["force"]), 1, 6))
	if face.has("motion"):
		return "motion"
	if face.has("ward"):
		return "ward"
	return "1"


# --- Value model ----------------------------------------------------------------

func value(bag: GenBag) -> float:
	var n: int = bag.dice.size()
	var tau: float = cfg.reference_seconds_per_face
	var q: float = 0.0
	var shares: Array[float] = []
	for d: Array in bag.dice:
		var live: int = 0
		var sum: float = 0.0
		for f: Variant in d:
			if not (f as Dictionary).is_empty():
				live += 1
				sum += _worth(f as Dictionary)
		q += sum / float(maxi(live, 1))
		shares.append(float(6 - live) / 6.0)
	var usable: float = minf(float(n), cfg.face_lifetime_seconds / tau + 0.5)
	var kept: float = usable / float(n)
	var handling: float = usable * tau
	var odds: Vector2 = _weld_odds(bag.dice)
	var rounds: float = _expected_rounds(shares)
	var t: float = bag.cooldown + handling + rounds * cfg.blank_round_seconds - odds.x * tau - odds.y * bag.cooldown
	return q * kept / t


func _worth(face: Dictionary) -> float:
	var w: float = 0.0
	for s: Variant in face:
		w += _weights[str(s)] * float(face[s])
	return w


func _is_bright(face: Dictionary) -> bool:
	for s: Variant in face:
		if _is_rare(str(s)) or int(face[s]) >= cfg.bright_count_min:
			return true
	return false


func _is_rare(s: String) -> bool:
	return cfg.rares.has(StringName(s))


func _has_rare(face: Dictionary) -> bool:
	for s: Variant in face:
		if _is_rare(str(s)):
			return true
	return false


func _face_total(face: Dictionary) -> int:
	var n: int = 0
	for s: Variant in face:
		if not _is_rare(str(s)):
			n += int(face[s])
	return n


func _face_symbols(face: Dictionary) -> int:
	var n: int = 0
	for s: Variant in face:
		n += int(face[s])
	return n


func _key(face: Dictionary) -> String:
	var keys: Array = face.keys()
	keys.sort()
	var parts: PackedStringArray = PackedStringArray()
	for k: Variant in keys:
		parts.append("%s:%d" % [str(k), int(face[k])])
	return ",".join(parts)


## E[max_i G_i], G_i the Blank landings of die i before a face.
func _expected_rounds(shares: Array[float]) -> float:
	var total: float = 0.0
	for r: int in range(1, 60):
		var term: float = 1.0
		for p: float in shares:
			term *= 1.0 - pow(p, float(r))
		total += 1.0 - term
		if 1.0 - term < 1e-7:
			break
	return total


## x: P(at least one Doubles); y: P(Jackpot), on the first landing.
func _weld_odds(dice: Array[Array]) -> Vector2:
	var n: int = dice.size()
	if n < 2:
		return Vector2.ZERO
	var probs: Array[Dictionary] = []
	for d: Array in dice:
		var p: Dictionary = {}
		for f: Variant in d:
			var face: Dictionary = f
			if not face.is_empty() and _is_bright(face):
				p[_key(face)] = float(p.get(_key(face), 0.0)) + 1.0 / 6.0
		probs.append(p)
	var p_double: float = 1.0
	for i: int in n:
		for j: int in range(i + 1, n):
			var x: float = 0.0
			for k: Variant in probs[i]:
				x += float(probs[i][k]) * float(probs[j].get(k, 0.0))
			p_double *= 1.0 - x
	p_double = 1.0 - p_double
	var p_jack: float = 0.0
	if n == 3:
		for k: Variant in probs[0]:
			p_jack += float(probs[0][k]) * float(probs[1].get(k, 0.0)) * float(probs[2].get(k, 0.0))
	return Vector2(p_double, p_jack)


# --- Building -------------------------------------------------------------------

func _base_die(theme: String, blanks: int) -> Array:
	var others: Array[String] = []
	for c: StringName in cfg.commons:
		if String(c) != theme:
			others.append(String(c))
	_shuffle(others)
	var faces: Array = [{theme: 1}, {theme: 1}, {others[0]: 1}, {others[1]: 1}, {theme: 1}, {others[2]: 1}]
	for k: int in blanks:
		faces[5 - k] = {}
	return faces


func _die_has_rare(d: Array) -> bool:
	for f: Variant in d:
		if _has_rare(f as Dictionary):
			return true
	return false


## Levers on die `i`: `[weight, name]` pairs.
func _lever_options(bag: GenBag, i: int, rare_w: float) -> Array[Array]:
	var d: Array = bag.dice[i]
	var out: Array[Array] = []
	var room: bool = false
	var any_live: bool = false
	for f: Variant in d:
		var face: Dictionary = f
		if not face.is_empty():
			any_live = true
			if _face_total(face) < cfg.face_count_max:
				room = true
	if room:
		out.append([cfg.lever_weights[0], "bump"])
		out.append([cfg.lever_weights[1], "add"])
	if not _die_has_rare(d) and any_live:
		out.append([rare_w, "rare"])
	return out


func _apply_lever(bag: GenBag, i: int, lever: String) -> void:
	var d: Array = bag.dice[i]
	var theme: String = bag.themes[i]
	match lever:
		"bump":
			var cands: Array[int] = _room_faces(d)
			var theme_c: Array[int] = _faces_with(d, cands, theme)
			var pool: Array[int] = cands
			if not theme_c.is_empty() and rng.next_float() < 0.7:
				pool = theme_c
			var f: Dictionary = d[pool[rng.pick_index(pool.size())]]
			var sym: String = theme
			if not f.has(theme):
				var best: String = ""
				for s: Variant in f:
					if not _is_rare(str(s)) and (best == "" or int(f[s]) > int(f[best])):
						best = str(s)
				sym = best if best != "" else theme
			f[sym] = int(f.get(sym, 0)) + 1
		"add":
			var cands: Array[int] = _room_faces(d)
			var f: Dictionary = d[cands[rng.pick_index(cands.size())]]
			var missing: Array[String] = []
			for c: StringName in cfg.commons:
				if not f.has(String(c)):
					missing.append(String(c))
			if missing.is_empty():
				for c: StringName in cfg.commons:
					missing.append(String(c))
			var sym: String = ""
			if missing.has(theme) and rng.next_float() < 0.5:
				sym = theme
			else:
				sym = missing[rng.pick_index(missing.size())]
			f[sym] = int(f.get(sym, 0)) + 1
		"rare":
			var cands: Array[int] = []
			for k: int in d.size():
				if not (d[k] as Dictionary).is_empty():
					cands.append(k)
			var theme_c: Array[int] = _faces_with(d, cands, theme)
			var pool: Array[int] = theme_c if not theme_c.is_empty() else cands
			var k: int = pool[rng.pick_index(pool.size())]
			(d[k] as Dictionary)[String(cfg.rares[rng.pick_index(cfg.rares.size())])] = 1
		"weaken":
			var k: int = -1
			for j: int in d.size():
				if not (d[j] as Dictionary).is_empty() and (k < 0 or _worth(d[j]) > _worth(d[k])):
					k = j
			var f: Dictionary = d[k]
			var sym: String = ""
			for s: Variant in f:
				if _is_rare(str(s)):
					sym = str(s)
			if sym == "":
				for s: Variant in f:
					if sym == "" or _weights[str(s)] > _weights[sym]:
						sym = str(s)
			f[sym] = int(f[sym]) - 1
			if int(f[sym]) == 0:
				f.erase(sym)
			if not f.is_empty() and _face_total(f) == 0:
				f.clear()


func _room_faces(d: Array) -> Array[int]:
	var out: Array[int] = []
	for k: int in d.size():
		var f: Dictionary = d[k]
		if not f.is_empty() and _face_total(f) < cfg.face_count_max:
			out.append(k)
	return out


func _faces_with(d: Array, among: Array[int], symbol: String) -> Array[int]:
	var out: Array[int] = []
	for k: int in among:
		if (d[k] as Dictionary).has(symbol):
			out.append(k)
	return out


func _strongest(d: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_w: float = -1.0
	for f: Variant in d:
		var face: Dictionary = f
		if not face.is_empty() and _worth(face) > best_w:
			best = face
			best_w = _worth(face)
	return best


## Swaps one count of the weakest common symbol on a random face for Force.
func _promote(bag: GenBag) -> bool:
	var cands: Array[Array] = []
	var low: float = INF
	for d: Array in bag.dice:
		for f: Variant in d:
			for s: Variant in (f as Dictionary):
				var name: String = str(s)
				if name != "force" and not _is_rare(name):
					cands.append([_weights[name], f, name])
					low = minf(low, _weights[name])
	if cands.is_empty():
		return false
	var lows: Array[Array] = []
	for c: Array in cands:
		if is_equal_approx(c[0] as float, low):
			lows.append(c)
	var pick: Array = lows[rng.pick_index(lows.size())]
	var face: Dictionary = pick[1]
	var sym: String = pick[2]
	face[sym] = int(face[sym]) - 1
	if int(face[sym]) == 0:
		face.erase(sym)
	face["force"] = int(face.get("force", 0)) + 1
	return true


func _set_cooldown(bag: GenBag, c: float) -> void:
	bag.cooldown = _round1(clampf(c, cfg.cooldown_min, cfg.cooldown_max))


## Moves the cooldown in steps (within lo to hi, or its whole range when lo is
## negative) to bring the reference value nearest `goal`. The value falls as the
## cooldown rises, so a bisection on the step grid finds it.
func _tune_cooldown(bag: GenBag, goal: float, lo: float, hi: float) -> void:
	var low: float = cfg.cooldown_min if lo < 0.0 else maxf(cfg.cooldown_min, _round1(lo))
	var high: float = cfg.cooldown_max if hi < 0.0 else minf(cfg.cooldown_max, _round1(hi))
	var steps: int = roundi((high - low) / cfg.cooldown_step)
	var a: int = 0
	var b: int = steps
	while b - a > 1:
		var m: int = (a + b) / 2
		_set_cooldown(bag, low + float(m) * cfg.cooldown_step)
		if value(bag) >= goal:
			a = m
		else:
			b = m
	var best: int = a
	_set_cooldown(bag, low + float(a) * cfg.cooldown_step)
	var best_err: float = absf(log(value(bag) / goal))
	_set_cooldown(bag, low + float(b) * cfg.cooldown_step)
	if absf(log(value(bag) / goal)) < best_err:
		best = b
	_set_cooldown(bag, low + float(best) * cfg.cooldown_step)


func _stronger_first(a: Dictionary, b: Dictionary) -> bool:
	var wa: float = _worth(a)
	var wb: float = _worth(b)
	if not is_equal_approx(wa, wb):
		return wa > wb
	return _key(a) < _key(b)


# --- Conversion -----------------------------------------------------------------

func _to_bag_data(bag: GenBag, score: int, source: String, index: int) -> BagData:
	var out: BagData = BagData.new()
	out.dice = []
	for d: Array in bag.dice:
		var die: DiceData = DiceData.new()
		var faces: Array[Dictionary] = []
		var tokens: PackedStringArray = PackedStringArray()
		for f: Variant in d:
			faces.append((f as Dictionary).duplicate())
			tokens.append(lower_face(f as Dictionary))
		die.symbol_faces = faces
		die.faces = tokens
		die.id = &"gen_d6"
		die.display_name = "Tuned d6"
		out.dice.append(die)
	out.cooldown_seconds = bag.cooldown
	out.score = score
	out.rarity = cfg.rarity_for_score(score).id
	out.id = out.content_id()
	var look: int = absi(String(out.id).hash())
	out.colour = BagData.COLOURS[look % BagData.COLOURS.size()]
	out.pattern = BagData.PATTERNS[(look / BagData.COLOURS.size()) % BagData.PATTERNS.size()]
	out.name = _name_for(out.id, source, index)
	return out


## A name from the bag's content id, so equal bags carry one name.
func _name_for(id: StringName, _source: String, _index: int) -> String:
	var first: PackedStringArray = PackedStringArray(["Gaffer's", "Lamplit", "Brine", "Tallow", "Wet", "Old", "Quiet", "Cellar", "Rope", "Lantern", "Thimble", "Hedge"])
	var second: PackedStringArray = PackedStringArray(["Pocket", "Pouch", "Purse", "Sack", "Satchel", "Bundle", "Kit", "Bag"])
	var h: int = absi(String(id).hash())
	return "%s %s" % [first[h % first.size()], second[(h / first.size()) % second.size()]]


func _from_bag(bag: BagData) -> GenBag:
	var out: GenBag = GenBag.new()
	out.cooldown = bag.cooldown_seconds
	for die: DiceData in bag.dice:
		var faces: Array = []
		for f: Dictionary in die.symbol_faces:
			faces.append(f.duplicate())
		out.dice.append(faces)
		out.themes.append("force")
	return out


# --- Random helpers -------------------------------------------------------------

## Standard normal (Box-Muller).
func _gauss() -> float:
	var u1: float = maxf(rng.next_float(), 1e-12)
	var u2: float = rng.next_float()
	return sqrt(-2.0 * log(u1)) * cos(TAU * u2)


## Gamma(alpha, 1), Marsaglia and Tsang.
func _gamma(alpha: float) -> float:
	if alpha < 1.0:
		return _gamma(alpha + 1.0) * pow(maxf(rng.next_float(), 1e-12), 1.0 / alpha)
	var d: float = alpha - 1.0 / 3.0
	var c: float = 1.0 / sqrt(9.0 * d)
	while true:
		var x: float = _gauss()
		var v: float = 1.0 + c * x
		if v <= 0.0:
			continue
		v = v * v * v
		var u: float = maxf(rng.next_float(), 1e-12)
		if log(u) < 0.5 * x * x + d - d * v + d * log(v):
			return d * v
	return d


func _pick_weighted(weights: PackedFloat32Array) -> int:
	var w: Array[float] = []
	for x: float in weights:
		w.append(x)
	return _pick_weighted_f(w)


func _pick_weighted_f(weights: Array[float]) -> int:
	var total: float = 0.0
	for w: float in weights:
		total += w
	var roll: float = rng.next_float() * total
	for i: int in weights.size():
		roll -= weights[i]
		if roll < 0.0 and weights[i] > 0.0:
			return i
	for i: int in range(weights.size() - 1, -1, -1):
		if weights[i] > 0.0:
			return i
	return 0


func _shuffle(items: Array[String]) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.range_int(0, i)
		var tmp: String = items[i]
		items[i] = items[j]
		items[j] = tmp


func _curve_at(points: Array[Vector2], score: float) -> float:
	if score <= points[0].x:
		return points[0].y
	for i: int in range(1, points.size()):
		if score <= points[i].x:
			var a: Vector2 = points[i - 1]
			var b: Vector2 = points[i]
			return a.y + (b.y - a.y) * (score - a.x) / (b.x - a.x)
	return points[points.size() - 1].y


func _round1(x: float) -> float:
	# Whole steps over a whole divisor, so 3.4 is the same double the JSON parser reads.
	return roundf(x / cfg.cooldown_step) / roundf(1.0 / cfg.cooldown_step)
