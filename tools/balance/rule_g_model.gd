extends RefCounted
## Rule G (core rules 5.11): a face spent on a card must beat that face's best basic use
## (dice 1.1). Values a card socket and the basic use in one unit, damage-equivalent,
## with the rates in rule_g_rates.cfg. Tools only: reads card, move and dice resources
## and never changes them.
##
## Resources are read by property and enum names, not by type, so the model reads the
## pre-symbol schema (PIPS, ESSENCE, STAR, CRACK sockets) and the symbol schema (FORCE,
## MOTION, WARD, SPRING, ANY, RARE with damage_per_force, min_force, ward_per_ward,
## spring_seconds) alike, and skips fields that are missing.
##
## A socket spec is a Dictionary:
##   label: String            "[F]", "[F] 2+", "[Any] Ward", "rare: Hook"
##   symbol: String           force, motion, ward, spring, hook, fork, poppet, key
##   min_force: int           threshold for "[F] 2+" (its bonus counts once)
##   open: bool               Fuse open socket
##   per_count: Dictionary    rate key -> amount per count of the symbol
##   flat: Dictionary         rate key -> amount once the socket is filled
##   self_keys: Array         rate keys in per_count/flat that land on the caster, not on each unit hit
##   spring_seconds: float    seconds off the card's slot per Spring (capped at half its cooldown)
##   ward_allies: int         1 when the Ward also goes to each hero within 1 ([model] allies_within_1)
##   per_force: Dictionary    rate key -> amount per Force, counted per Force even past a threshold
##   step: bool               a Motion face here also makes the class Move as Step (dice 1.1)
##   manual: Array[String]    parts the model cannot value
##   regift: bool             the card hands the socketed face on one symbol bigger (Second Helping)
## A card context is a Dictionary:
##   id, name, units_hit: float, cooldown: float, main_key: String ("damage", "heal", "ward" or ""),
##   first_damage: int, move: Resource (the class Move, or null)

const DEFAULT_CONFIG: String = "res://tools/balance/rule_g_rates.cfg"
const RULES_PATH: String = "res://data/rules/core_rules.tres"
const COMMONS: Array[String] = ["force", "motion", "ward", "spring"]
const RARES: Array[String] = ["hook", "fork", "poppet", "key"]
const SYMBOL_TAGS: Dictionary = {"force": "[F]", "motion": "[M]", "ward": "[W]", "spring": "[S]"}
## Rate keys that land on every unit a card hits, so they scale with units_hit.
const PER_UNIT_KEYS: Array[String] = ["damage", "status", "push", "pull"]
## Socket kinds that no longer exist (dice 1.1: no element, Star or Crack on dice).
const REMOVED_KINDS: Array[String] = ["ESSENCE", "STAR", "CRACK"]
const AREA_TARGETS: Array[String] = ["RADIUS", "ADJACENT", "LINE", "SUMMON_LINE"]
const EPS: float = 0.000001
const BORDERLINE_STEP: float = 0.25

const DICE_DIR: String = "res://data/dice/"
var rates: Dictionary = {}
## Symbol -> most of it on one die face (max_count). Filled on first use.
var _max_counts: Dictionary = {}
var model: Dictionary = {}
var move_extra: Dictionary = {}
var fallback_dice: Dictionary = {}
var fallback_groups: Dictionary = {}
var legacy_faces: Dictionary = {}
## Force per Pips value, index = pips (RulesData.pips_force), for pre-symbol dice and sockets.
var pips_force: Array = [0, 1, 1, 1, 2, 2, 3]


func _init(config_path: String = DEFAULT_CONFIG) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(config_path)
	assert(err == OK, "rule G config %s did not load" % config_path)
	for section: String in ["rates", "model", "move_extra", "fallback_dice", "fallback_groups", "legacy_faces"]:
		var d: Dictionary = {}
		if cfg.has_section(section):
			for key: String in cfg.get_section_keys(section):
				d[key] = cfg.get_value(section, key)
		match section:
			"rates":
				rates = d
			"model":
				model = d
			"move_extra":
				move_extra = d
			"fallback_dice":
				fallback_dice = d
			"fallback_groups":
				fallback_groups = d
			"legacy_faces":
				legacy_faces = d
	var rules: Resource = load(RULES_PATH) if ResourceLoader.exists(RULES_PATH) else null
	var table: Variant = prop(rules, "pips_force", null)
	if table != null and (table as PackedInt32Array).size() > 0:
		pips_force = Array(table as PackedInt32Array)


## Force a Pips value counts as (RulesData.pips_force).
func force_of_pips(pips: int) -> int:
	if pips <= 0 or pips_force.is_empty():
		return 0
	return int(pips_force[mini(pips, pips_force.size() - 1)])


# --- Reading resources by name -------------------------------------------------------------

static func prop(res: Object, name: String, default: Variant) -> Variant:
	if res == null or not (name in res):
		return default
	var v: Variant = res.get(name)
	return default if v == null else v


## The name of enum value `value` of `enum_name` declared in `res`'s script, or "".
static func enum_name(res: Object, enum_name_: String, value: int) -> String:
	if res == null or res.get_script() == null:
		return ""
	var consts: Dictionary = (res.get_script() as Script).get_script_constant_map()
	if not consts.has(enum_name_):
		return ""
	var e: Dictionary = consts[enum_name_]
	for k: String in e:
		if int(e[k]) == value:
			return k
	return ""


static func kind_name(res: Object) -> String:
	return enum_name(res, "Kind", int(prop(res, "kind", 0)))


# --- Card context ----------------------------------------------------------------------------

func card_context(card: Object, move: Object) -> Dictionary:
	var ctx: Dictionary = {
		"id": String(prop(card, "id", &"")),
		"name": String(prop(card, "display_name", "")),
		"units_hit": 1.0,
		"cooldown": float(prop(card, "cooldown_seconds", 0.0)),
		"main_key": "",
		"first_damage": 0,
		"status_stacks": 0,
		"move": move,
	}
	var target: String = enum_name(card, "Target", int(prop(card, "target", 0)))
	if target in AREA_TARGETS or int(prop(card, "fuse_area_radius", 0)) > 0 or int(prop(card, "area_around_target", 0)) > 0:
		ctx["units_hit"] = float(model.get("area_units_hit", 1.5))
	for e: Object in prop(card, "effects", []):
		var k: String = kind_name(e)
		var amount: int = int(prop(e, "amount", 0))
		if k == "DAMAGE_FROM_GAUGE":
			amount = int(prop(card, "gauge_min", 0))
		if k in ["DAMAGE", "DAMAGE_FROM_GAUGE"]:
			if ctx["main_key"] == "":
				ctx["main_key"] = "damage"
			if int(ctx["first_damage"]) == 0:
				ctx["first_damage"] = amount
		elif k in ["APPLY_ELEMENT", "APPLY_STATUS"]:
			ctx["status_stacks"] = int(ctx["status_stacks"]) + maxi(amount, 1)
		elif k == "HEAL" and ctx["main_key"] == "":
			ctx["main_key"] = "heal"
		elif k == "WARD" and ctx["main_key"] == "":
			ctx["main_key"] = "ward"
	return ctx


# --- Socket specs from resources -------------------------------------------------------------

## One spec per symbol a socket reads ([Any] gives one per common symbol), plus one rare-slot
## spec per rare when the config asks for it. Sockets of removed kinds come back in `skipped`.
func socket_specs(card: Object) -> Dictionary:
	var specs: Array[Dictionary] = []
	var skipped: Array[Dictionary] = []
	var has_rare_socket: bool = false
	var drawback_hp: int = 0
	for d: Object in prop(card, "drawbacks", []):
		if enum_name(d, "Kind", int(prop(d, "kind", 0))) == "RECOIL":
			drawback_hp += int(prop(d, "amount", 0))
	for s: Object in prop(card, "sockets", []):
		var k: String = kind_name(s)
		if k in REMOVED_KINDS:
			skipped.append({"socket": k.capitalize(),
				"reason": "socket kind removed from the dice rules"})
			continue
		match k:
			"PIPS":
				specs.append(_waive(_legacy_pips_spec(s), s, card, drawback_hp))
			"FORCE":
				var fsp: Dictionary = _waive(_symbol_spec(s, "force"), s, card, drawback_hp)
				if bool(prop(s, "charge", false)):
					# A charge socket is the spark: the card's hit lands only with it in.
					var fl: Dictionary = fsp["flat"]
					fl["damage"] = float(fl.get("damage", 0.0)) + float(_first_damage(card))
				specs.append(fsp)
			"MOTION":
				specs.append(_waive(_symbol_spec(s, "motion"), s, card, drawback_hp))
			"WARD":
				specs.append(_waive(_symbol_spec(s, "ward"), s, card, drawback_hp))
			"SPRING":
				specs.append(_waive(_symbol_spec(s, "spring"), s, card, drawback_hp))
			"ANY":
				for sym: String in COMMONS:
					var sp: Dictionary = _waive(_symbol_spec(s, sym), s, card, drawback_hp)
					sp["label"] = "[Any] " + sym.capitalize()
					sp["regift"] = _gives_socketed_face(card)
					specs.append(sp)
			"RARE":
				has_rare_socket = true
				for r: String in RARES:
					specs.append(rare_spec(r, _effects_spec(s)))
			_:
				skipped.append({"socket": k if k != "" else "unknown", "reason": "unknown socket kind"})
	if bool(model.get("check_rare_slot", true)) and not has_rare_socket and (not specs.is_empty() or not skipped.is_empty()):
		for r: String in RARES:
			specs.append(rare_spec(r, {}))
	var seen: Dictionary = {}
	for sp: Dictionary in specs:
		var n: int = int(seen.get(sp["label"], 0)) + 1
		seen[sp["label"]] = n
		if n > 1:
			sp["label"] = "%s #%d" % [sp["label"], n]
	return {"specs": specs, "skipped": skipped}


## A socket that waives the card's drawbacks when filled: the Recoil it saves is valued as
## HP not paid; any other drawback it waives is left to a person.
func _waive(sp: Dictionary, s: Object, card: Object, drawback_hp: int) -> Dictionary:
	if not bool(prop(s, "waives_drawbacks", false)):
		return sp
	var fl: Dictionary = sp["flat"]
	if drawback_hp > 0:
		fl["hp_cost"] = float(fl.get("hp_cost", 0.0)) + drawback_hp
		if not "hp_cost" in sp["self_keys"]:
			(sp["self_keys"] as Array).append("hp_cost")
	for d: Object in prop(card, "drawbacks", []):
		var dk: String = enum_name(d, "Kind", int(prop(d, "kind", 0)))
		if dk != "RECOIL":
			(sp["manual"] as Array).append("waives %s" % dk.capitalize())
	return sp


## The amount of the card's first DAMAGE effect, or 0.
func _first_damage(card: Object) -> int:
	for e: Object in prop(card, "effects", []):
		if kind_name(e) == "DAMAGE":
			return int(prop(e, "amount", 0))
	return 0


## True when `card` hands its socketed face on (GIVE_SOCKETED_FACE): the face is not spent.
func _gives_socketed_face(card: Object) -> bool:
	for e: Object in prop(card, "effects", []):
		if kind_name(e) == "GIVE_SOCKETED_FACE":
			return true
	return false


## A blank spec for `symbol` with `label`.
static func new_spec(symbol: String, label: String) -> Dictionary:
	return {"label": label, "symbol": symbol, "min_force": 0, "open": false, "per_count": {}, "per_force": {},
		"flat": {}, "self_keys": [], "spring_seconds": 0.0, "step": false, "manual": []}


## The rare slot's rider for `rare` (dice 1.1). `extra` adds a RARE socket's own effects.
static func rare_spec(rare: String, extra: Dictionary) -> Dictionary:
	var sp: Dictionary = new_spec(rare, "rare: " + rare.capitalize())
	if not extra.is_empty():
		sp["flat"] = extra.get("flat", {}).duplicate()
		sp["self_keys"] = extra.get("self_keys", []).duplicate()
		sp["manual"] = extra.get("manual", []).duplicate()
	return sp


func _symbol_spec(s: Object, symbol: String) -> Dictionary:
	var min_force: int = int(prop(s, "min_force", 0))
	var label: String = SYMBOL_TAGS[symbol]
	if symbol == "force" and min_force > 0:
		label += " %d+" % min_force
	var sp: Dictionary = new_spec(symbol, label)
	sp["open"] = bool(prop(s, "open", false))
	# A charge socket (core rules 5.9): without it the Fuse gutters, so the
	# face buys the card's whole hit.
	sp["charge"] = bool(prop(s, "charge", false))
	if symbol == "force":
		sp["min_force"] = min_force
	var pc: Dictionary = sp["per_count"]
	match symbol:
		"force":
			var dpf: int = int(prop(s, "damage_per_force", 0))
			if dpf > 0:
				(sp["per_force"] as Dictionary)["damage"] = dpf
		"motion":
			sp["step"] = bool(prop(s, "grants_step", false))
		"ward":
			var wpw: int = int(prop(s, "ward_per_ward", -1))
			if wpw < 0:
				wpw = int(model.get("socket_ward_default", 2))
			if wpw > 0:
				pc["ward"] = wpw
				(sp["self_keys"] as Array).append("ward")
		"spring":
			if int(prop(s, "bonus_bells", 0)) <= 0:
				sp["spring_seconds"] = float(prop(s, "spring_seconds", float(model.get("socket_spring_default", 2.0))))
	_add_bonuses(s, sp)
	var fx: Dictionary = _effects_spec(s)
	_merge_flat(sp, fx["flat"], bool(prop(s, "effects_per_count", false)))
	for k: String in fx["self_keys"]:
		(sp["self_keys"] as Array).append(k)
	(sp["manual"] as Array).append_array(fx["manual"])
	return sp


## Pre-symbol PIPS socket. Adding the face's value to damage reads as +1 damage per Force;
## `damage_per_force` is read as it stands. A Pips threshold is the Force of that Pips value
## (pips 4+ is "[F] 2+"); the threshold's own bonus counts once.
func _legacy_pips_spec(s: Object) -> Dictionary:
	var min_pips: int = int(prop(s, "min_pips", 0))
	var min_force: int = force_of_pips(min_pips)
	var label: String = "[F] (Pips)"
	if min_pips > 0:
		label = "[F] %d+ (Pips %d+)" % [min_force, min_pips]
	var sp: Dictionary = new_spec("force", label)
	sp["open"] = bool(prop(s, "open", false))
	sp["min_force"] = min_force
	var pf: Dictionary = sp["per_force"]
	if bool(prop(s, "add_pips_to_damage", false)):
		pf["damage"] = 1
	var dpf: int = int(prop(s, "damage_per_force", 0))
	if dpf > 0:
		pf["damage"] = int(pf.get("damage", 0)) + dpf
	_add_bonuses(s, sp)
	var fx: Dictionary = _effects_spec(s)
	_merge_flat(sp, fx["flat"], bool(prop(s, "effects_per_count", false)))
	sp["self_keys"] = fx["self_keys"]
	(sp["manual"] as Array).append_array(fx["manual"])
	return sp


## Per-count bonuses every socket schema shares. Those with no rate go to manual.
func _add_bonuses(s: Object, sp: Dictionary) -> void:
	var pc: Dictionary = sp["per_count"]
	if int(prop(s, "bonus_push", 0)) > 0:
		pc["push"] = int(prop(s, "bonus_push", 0))
	if int(prop(s, "bonus_range", 0)) > 0:
		pc["range_hex"] = int(prop(s, "bonus_range", 0))
	if int(prop(s, "bonus_muzzle", 0)) > 0:
		# A shot that starts further along its line reaches its target sooner, like range.
		pc["range_hex"] = int(pc.get("range_hex", 0)) + int(prop(s, "bonus_muzzle", 0))
	if int(prop(s, "bonus_summon_hp", 0)) > 0:
		pc["summon_hp"] = int(prop(s, "bonus_summon_hp", 0))
		(sp["self_keys"] as Array).append("summon_hp")
	var area: int = int(prop(s, "bonus_area", 0))
	if area > 0:
		pc["area_hex"] = area
	var bells: int = int(prop(s, "bonus_bells", 0))
	if bells > 0:
		pc["bell"] = bells
	var bumps: int = int(prop(s, "bonus_bump_stacks", 0))
	if bumps > 0:
		pc["bump_stack"] = bumps
	var shared: int = int(prop(s, "bonus_shared_damage", 0))
	if shared > 0:
		pc["shared_damage"] = shared
	var flat: Dictionary = sp["flat"]
	var rot: int = int(prop(s, "rotation_up_to", 0))
	if rot > 0:
		flat["rotation_step"] = float(rot)
	var tosses: int = int(prop(s, "bonus_tosses", 0))
	if tosses > 0:
		flat["extra_toss"] = float(tosses)
	if bool(prop(s, "launch_after_step", false)):
		flat["range_hex"] = float(model.get("launch_after_step_range", 1))
	if bool(prop(s, "spare_allies", false)):
		flat["ally_spared"] = float(model.get("allies_in_area", 1))
	if prop(s, "rite_status_override", null) != null:
		flat["rite_upgrade"] = 1.0
	# A summon that bursts when killed: damage to each adjacent unit, a status on each
	# adjacent monster (rated on the area's units hit).
	var burst: int = int(prop(s, "summon_death_burst", 0))
	if burst > 0:
		flat["damage"] = float(flat.get("damage", 0.0)) + burst
		if String(prop(s, "summon_death_status", &"")) != "":
			flat["status"] = float(flat.get("status", 0.0)) + 1.0
	# A summon whose nibble applies more stacks: the extra stacks on each nibble it makes.
	var nibble: int = int(prop(s, "summon_nibble_stacks", 0))
	if nibble > 1:
		flat["status"] = float(flat.get("status", 0.0)) + (nibble - 1) * float(model.get("summon_nibbles", 4))
	var manual: Array = sp["manual"]
	if bool(prop(s, "waives_move_cost", false)):
		manual.append("waives_move_cost")


## Adds a socket's effect values to its spec; `per_count` makes them scale with the face's count.
func _merge_flat(sp: Dictionary, flat: Dictionary, per_count: bool) -> void:
	var dst: Dictionary = sp["per_count"] if per_count else sp["flat"]
	for k: String in flat:
		dst[k] = float(dst.get(k, 0.0)) + float(flat[k])


## Socket effects, valued once per fill.
func _effects_spec(s: Object) -> Dictionary:
	var flat: Dictionary = {}
	var self_keys: Array = []
	var manual: Array = []
	for e: Object in prop(s, "effects", []):
		var k: String = kind_name(e)
		var amount: int = maxi(int(prop(e, "amount", 0)), 0)
		var key: String = ""
		match k:
			"DAMAGE":
				key = "damage"
			"HEAL":
				key = "heal"
			"WARD":
				key = "ward"
			"PUSH":
				key = "push"
			"PULL":
				key = "pull"
			"APPLY_STATUS", "APPLY_ELEMENT":
				key = "status"
				amount = maxi(amount, 1)
			"GAUGE_ADD":
				key = "gauge"
			"RIND":
				key = "rind"
			"HERO_WARD_AREA":
				# Ward on every hero in an area, the caster included: solo, Ward on the caster.
				key = "ward"
			"GAIN_HP":
				key = "summon_hp"
			"TEND_SUMMONS":
				# HP on every summon in the area: rated on the area's units hit.
				key = "summon_hp"
				flat[key] = float(flat.get(key, 0.0)) + amount * float(model.get("area_units_hit", 1.5))
				if not key in self_keys:
					self_keys.append(key)
				continue
			"COLLECT":
				key = "damage"
			"WARD_TO_COVERED":
				key = "ward"
			"ADD_FORCE_FACE":
				key = "face_symbol"
				amount = maxi(amount, 1) * maxi(int(prop(e, "value", 1)), 1)
			"COLLATERAL", "FLIP_FACE", "SET_FACE", "GIFT_FACE":
				# One symbol gained on a face. A card's options apply one at a
				# time, so only the first option's effect is counted.
				key = "face_symbol"
				amount = maxi(amount, 1)
				if int(prop(e, "option", -1)) > 0:
					continue
		if key == "" or amount == 0:
			manual.append("effect %s" % (k if k != "" else "unknown"))
			continue
		flat[key] = float(flat.get(key, 0.0)) + amount
		if bool(prop(e, "on_self", false)) or key in ["heal", "ward", "gauge", "rind", "summon_hp"]:
			if not key in self_keys:
				self_keys.append(key)
	return {"flat": flat, "self_keys": self_keys, "manual": manual}


# --- Values ----------------------------------------------------------------------------------

func _rate(r: Dictionary, key: String) -> float:
	return float(r.get(key, 0.0))


## Damage-equivalent of filling `spec` with a face carrying `count` of its symbol.
func card_value(spec: Dictionary, count: int, ctx: Dictionary, r: Dictionary) -> float:
	var symbol: String = spec["symbol"]
	var units: float = float(ctx["units_hit"])
	var self_keys: Array = spec.get("self_keys", [])
	var steps: int = count
	if int(spec.get("min_force", 0)) > 0:
		steps = 1
	var v: float = 0.0
	var pc: Dictionary = spec.get("per_count", {})
	for key: String in pc:
		var mult: float = units if (key in PER_UNIT_KEYS and not key in self_keys) else 1.0
		if key == "ward" and "ward" in self_keys:
			mult = 1.0 + float(model.get("allies_within_1", 0)) * float(spec.get("ward_allies", 0))
		v += float(pc[key]) * steps * _rate(r, key) * mult
	var pf: Dictionary = spec.get("per_force", {})
	for key: String in pf:
		var mult3: float = units if (key in PER_UNIT_KEYS and not key in self_keys) else 1.0
		v += float(pf[key]) * count * _rate(r, key) * mult3
	if bool(spec.get("charge", false)):
		v += (float(ctx.get("first_damage", 0)) * _rate(r, "damage") + float(ctx.get("status_stacks", 0)) * _rate(r, "status")) * units
	if symbol == "motion" and bool(spec.get("step", false)):
		v += maxf(step_value(ctx.get("move", null), count, r), 0.0)
	var fl: Dictionary = spec.get("flat", {})
	for key: String in fl:
		var mult2: float = units if (key in PER_UNIT_KEYS and not key in self_keys) else 1.0
		v += float(fl[key]) * _rate(r, key) * mult2
	var spring_s: float = float(spec.get("spring_seconds", 0.0))
	if symbol == "spring" and spring_s > 0.0:
		var cd: float = float(ctx["cooldown"])
		var saved: float = spring_s * count
		if cd > 0.0:
			saved = minf(saved, cd * 0.5)
		v += saved * _rate(r, "cooldown_second")
	match symbol:
		"hook":
			v += 1.0 * _rate(r, "pull")
		"fork":
			v += maxf(ceilf(float(ctx["first_damage"]) / 2.0), float(model.get("fork_min_damage", 0))) * _rate(r, "damage")
		"poppet":
			v += float(model.get("stand_in_ward", 3)) * _rate(r, "ward")
		"key":
			v += units * _rate(r, "guard_strip")
	if symbol in RARES and symbol in Array(model.get("rare_slot_basic_use", [])):
		v += basic_value(symbol, count, ctx, r)
	if bool(spec.get("regift", false)):
		# The face comes back one symbol bigger, for a hero to use as they like. Its Force
		# is valued as Charge on a damage card, whatever this card's main number is.
		var given: Dictionary = ctx.duplicate()
		given["main_key"] = "damage"
		given["units_hit"] = 1.0
		v += basic_value(symbol, count + 1, given, r)
	return v


## Damage-equivalent of the best basic use of a face with `count` of `symbol` (dice 1.1).
## Returns -1.0 when it cannot be valued (Step with no class Move).
func basic_value(symbol: String, count: int, ctx: Dictionary, r: Dictionary) -> float:
	match symbol:
		"force":
			var main: String = ctx["main_key"]
			if main == "":
				return 0.0
			var mult: float = float(ctx["units_hit"]) if main == "damage" else 1.0
			return float(mini(count, 3)) * _rate(r, main) * mult
		"motion":
			return step_value(ctx.get("move", null), count, r)
		"ward":
			return float(model.get("cover_ward", 2)) * count * _rate(r, "ward")
		"spring":
			return float(model.get("wind_seconds", 1.0)) * count * _rate(r, "cooldown_second")
		"hook":
			return float(model.get("haul_pull", 1)) * _rate(r, "pull")
		"fork":
			return float(model.get("spark_damage", 1)) * _rate(r, "damage")
		"poppet":
			return float(model.get("stand_in_ward", 3)) * _rate(r, "ward")
		"key":
			return _rate(r, "guard_strip")
	return 0.0


## Step: the class Move at once, free of cost and cooldown, with the face in its [M] socket.
## Valued as hexes moved, path damage and status, and the cost it skips. The skipped cooldown
## is not counted: Step's tempo is the Move happening now, which the hexes already price.
func step_value(move: Object, count: int, r: Dictionary) -> float:
	if move == null:
		return -1.0
	var per_motion: int = 0
	for s: Object in prop(move, "sockets", []):
		if kind_name(s) == "MOTION":
			per_motion = maxi(int(prop(s, "bonus_area", 0)), int(prop(s, "bonus_range", 0)))
	var hexes: float = float(int(prop(move, "range_hexes", 0)) + per_motion * count)
	var passed: float = float(model.get("move_units_passed", 1.0))
	var v: float = hexes * _rate(r, "move_hex")
	v += float(int(prop(move, "path_damage", 0))) * passed * _rate(r, "damage")
	if String(prop(move, "path_status", &"")) != "":
		v += float(int(prop(move, "path_status_stacks", 1))) * passed * _rate(r, "status")
	v += float(int(prop(move, "strike_damage", 0))) * _rate(r, "damage")
	v += float(int(prop(move, "gauge_cost", 0))) * _rate(r, "gauge")
	v += float(int(prop(move, "anchor_hp_cost", 0))) * _rate(r, "hp_cost")
	for d: Object in prop(move, "fallback_drawbacks", []):
		v += float(int(prop(d, "amount", 0))) * _rate(r, "hp_cost")
	v += float(move_extra.get(String(prop(move, "id", &"")), 0.0))
	return v


# --- Verdicts --------------------------------------------------------------------------------

func face_counts(spec: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if spec["symbol"] in RARES:
		out.append(1)
		return out
	var lo: int = maxi(int(spec.get("min_force", 0)), 1)
	var hi: int = max_count(String(spec["symbol"]))
	for c: Variant in model.get("face_counts", [1, 2, 3]):
		if int(c) >= lo and int(c) <= hi:
			out.append(int(c))
	if out.is_empty():
		out.append(lo)
	return out


## With [model] face_counts_from_dice: the most of `symbol` one face of any die in
## res://data/dice/ carries (no die rolls a Spring x2), else no limit.
func max_count(symbol: String) -> int:
	if not bool(model.get("face_counts_from_dice", false)):
		return 1000000
	if _max_counts.is_empty():
		for f: String in DirAccess.get_files_at(DICE_DIR):
			if not f.ends_with(".tres"):
				continue
			var die: Resource = load(DICE_DIR + f)
			for face: Variant in prop(die, "faces", []):
				if face is Dictionary:
					for k: Variant in (face as Dictionary):
						_max_counts[String(k)] = maxi(int(_max_counts.get(String(k), 0)), int((face as Dictionary)[k]))
	return int(_max_counts.get(symbol, 1000000))


func _worst_margin(spec: Dictionary, ctx: Dictionary, r: Dictionary) -> float:
	var worst: float = INF
	for c: int in face_counts(spec):
		worst = minf(worst, card_value(spec, c, ctx, r) - basic_value(spec["symbol"], c, ctx, r))
	return worst


static func verdict_of(margin: float) -> String:
	if margin > EPS:
		return "pass"
	if margin >= -EPS:
		return "equal"
	return "fail"


## Checks one socket spec on a card. `dice_faces` is the class group's face pool for the
## expected margin (Array of Dictionary symbol -> count, Blanks left out); may be empty.
func check(spec: Dictionary, ctx: Dictionary, dice_faces: Array = []) -> Dictionary:
	var symbol: String = spec["symbol"]
	var row: Dictionary = {"card": ctx["id"], "card_name": ctx["name"], "socket": spec["label"], "symbol": symbol,
		"open": spec.get("open", false), "faces": {}, "notes": (spec.get("manual", []) as Array).duplicate()}
	if symbol == "motion" and ctx.get("move", null) == null:
		row["verdict"] = "manual"
		(row["notes"] as Array).append("no class Move to value Step")
		return row
	var faces: Dictionary = {}
	for c: int in face_counts(spec):
		var cv: float = card_value(spec, c, ctx, rates)
		var bv: float = basic_value(symbol, c, ctx, rates)
		faces["x%d" % c] = {"card": snappedf(cv, 0.01), "basic": snappedf(bv, 0.01), "margin": snappedf(cv - bv, 0.01)}
	row["faces"] = faces
	var worst: float = _worst_margin(spec, ctx, rates)
	row["worst_margin"] = snappedf(worst, 0.01)
	var base: String = verdict_of(worst)
	var manual_parts: bool = not (spec.get("manual", []) as Array).is_empty()
	if manual_parts and base != "pass":
		row["verdict"] = "manual"
		return row
	row["verdict"] = base
	var flips: Array[String] = []
	for key: String in rates:
		for f: float in [1.0 - BORDERLINE_STEP, 1.0 + BORDERLINE_STEP]:
			var r2: Dictionary = rates.duplicate()
			r2[key] = float(rates[key]) * f
			if (verdict_of(_worst_margin(spec, ctx, r2)) == "pass") != (base == "pass"):
				if not key in flips:
					flips.append(key)
	if not flips.is_empty():
		row["verdict"] = "borderline"
		row["base_verdict"] = base
		row["flips_on"] = flips
	var exp: Dictionary = expected_margin(spec, ctx, dice_faces)
	if not exp.is_empty():
		row["expected_margin"] = exp["margin"]
		row["p_fit"] = exp["p_fit"]
	return row


## Expected margin over the faces of a class group that fit this socket.
func expected_margin(spec: Dictionary, ctx: Dictionary, dice_faces: Array) -> Dictionary:
	if dice_faces.is_empty():
		return {}
	var symbol: String = spec["symbol"]
	var lo: int = maxi(int(spec.get("min_force", 0)), 1)
	var fit: int = 0
	var total: float = 0.0
	for f: Dictionary in dice_faces:
		var c: int = int(f.get(symbol, 0))
		if c < lo:
			continue
		if symbol in RARES:
			c = 1
		fit += 1
		total += card_value(spec, c, ctx, rates) - basic_value(symbol, c, ctx, rates)
	if fit == 0:
		return {"margin": null, "p_fit": 0.0}
	return {"margin": snappedf(total / fit, 0.01), "p_fit": snappedf(float(fit) / dice_faces.size(), 0.001)}


# --- Dice ------------------------------------------------------------------------------------

## Parses "force x2, hook x1" or "blank" into {"force": 2, "hook": 1} ({} for a Blank).
## "none" is a face that lands and fits no socket ({"none": 1}).
## Returns null for a face that is not a symbol face (pre-symbol numbers, "star", "crack").
static func parse_face(face: Variant) -> Variant:
	if face is Dictionary:
		var d: Dictionary = {}
		for k: Variant in face:
			if String(k) != "blank":
				d[String(k)] = int(face[k])
		return d
	var s: String = String(face).strip_edges()
	if s == "blank":
		return {}
	if s == "none":
		return {"none": 1}
	var out: Dictionary = {}
	for part: String in s.split(","):
		var bits: PackedStringArray = part.strip_edges().split(" x")
		if bits.size() != 2 or not bits[1].is_valid_int():
			return null
		var sym: String = bits[0].strip_edges()
		if not (sym in COMMONS or sym in RARES):
			return null
		out[sym] = int(bits[1])
	return out


## One die face as symbol counts: a symbol face as it stands, or a pre-symbol token read
## through [legacy_faces] and pips_force (a Pips value is that much Force). Null if unknown.
func face_symbols(raw: Variant) -> Variant:
	var f: Variant = parse_face(raw)
	if f != null:
		return f
	var token: String = String(raw).strip_edges()
	if token.is_valid_int():
		var force: int = force_of_pips(token.to_int())
		return {"force": force} if force > 0 else {}
	if legacy_faces.has(token):
		return parse_face(legacy_faces[token])
	return null


## The non-Blank faces of a class's dice group, read from its DiceGroupData and DiceData:
## each face once per its weight. Falls back to [fallback_groups] only when the class has
## no dice group or a die holds a face that cannot be read. Returns {"faces", "source"}.
func class_faces(class_data: Object) -> Dictionary:
	var faces: Array = []
	var group: Object = prop(class_data, "class_dice", null)
	var ok: bool = group != null
	if group != null:
		for die: Object in prop(group, "dice", []):
			var raw_faces: Array = Array(prop(die, "faces", []))
			var weights: Array = Array(prop(die, "face_weights", PackedInt32Array()))
			for i: int in raw_faces.size():
				var f: Variant = face_symbols(raw_faces[i])
				if f == null:
					ok = false
					break
				if (f as Dictionary).is_empty():
					continue
				var w: int = int(weights[i]) if i < weights.size() else 1
				for _n: int in maxi(w, 1):
					faces.append(f)
			if not ok:
				break
	if ok and not faces.is_empty():
		return {"faces": faces, "source": "data"}
	faces = []
	var cid: String = String(prop(class_data, "id", &""))
	for die_id: Variant in fallback_groups.get(cid, []):
		for raw: Variant in fallback_dice.get(String(die_id), []):
			var f2: Variant = parse_face(raw)
			if f2 != null and not (f2 as Dictionary).is_empty():
				faces.append(f2)
	return {"faces": faces, "source": "fallback" if not faces.is_empty() else "none"}


# --- Whole classes ---------------------------------------------------------------------------

## Checks every card with sockets in a class's deck and keepsakes, once per card.
func check_class(class_data: Object) -> Dictionary:
	var cid: String = String(prop(class_data, "id", &""))
	var move: Object = prop(class_data, "move", null)
	var dice: Dictionary = class_faces(class_data)
	var rows: Array[Dictionary] = []
	var skipped: Array[Dictionary] = []
	var seen: Dictionary = {}
	var cards: Array = []
	cards.append_array(prop(class_data, "keepsakes", []))
	cards.append_array(prop(class_data, "deck", []))
	for card: Object in cards:
		if card == null:
			continue
		var id: String = String(prop(card, "id", &""))
		if seen.has(id):
			continue
		seen[id] = true
		var sp: Dictionary = socket_specs(card)
		var ctx: Dictionary = card_context(card, move)
		for spec: Dictionary in sp["specs"]:
			var row: Dictionary = check(spec, ctx, dice["faces"])
			row["class"] = cid
			rows.append(row)
		for sk: Dictionary in sp["skipped"]:
			sk["class"] = cid
			sk["card"] = id
			skipped.append(sk)
	return {"class": cid, "dice_source": dice["source"], "rows": rows, "skipped": skipped}


static func counts(rows: Array) -> Dictionary:
	var c: Dictionary = {"pass": 0, "equal": 0, "fail": 0, "borderline": 0, "manual": 0}
	for row: Dictionary in rows:
		c[row["verdict"]] = int(c[row["verdict"]]) + 1
	return c


## A failing verdict: rule G is broken (equal counts as a fail).
static func is_failing(verdict: String) -> bool:
	return verdict == "fail" or verdict == "equal"
