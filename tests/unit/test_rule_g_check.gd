extends GutTest
## Rule G checker (tools/balance/rule_g_check.gd, core rules 5.11). The overview's hand-checked
## verdicts are reproduced from socket specs written as the overview describes each card, with
## the real class Moves for Step. The tool is also run over the real class data.

const RuleG: GDScript = preload("res://tools/balance/rule_g_model.gd")
const Check: GDScript = preload("res://tools/balance/rule_g_check.gd")
const BUTTER_GLIDE: String = "res://data/moves/butter_glide.tres"
const STEAM_DASH: String = "res://data/moves/steam_dash.tres"


## A socket in the symbol schema, as the dice migration writes it.
class SymbolSocket extends Resource:
	enum Kind { FORCE, MOTION, WARD, SPRING, ANY, RARE }
	var kind: int = Kind.FORCE
	var min_force: int = 0
	var damage_per_force: int = 0
	var ward_per_ward: int = -1
	var spring_seconds: float = 2.0
	var bonus_push: int = 0
	var open: bool = false
	var effects: Array = []


class SymbolCard extends Resource:
	enum Target { SELF, UNIT, ALLY_OR_SELF, LINE, RADIUS, ADJACENT, EMPTY_HEX, HEX }
	var id: StringName = &"symbol_card"
	var display_name: String = "Symbol Card"
	var target: int = Target.UNIT
	var cooldown_seconds: float = 5.0
	var effects: Array = []
	var sockets: Array = []


var m: RefCounted


func before_each() -> void:
	m = RuleG.new()


func _ctx(id: String, damage: int, area: bool, move_path: String, cooldown: float = 5.0) -> Dictionary:
	return {"id": id, "name": id, "units_hit": float(m.get("model")["area_units_hit"]) if area else 1.0,
		"cooldown": cooldown, "main_key": "damage" if damage > 0 else "", "first_damage": damage,
		"move": load(move_path)}


func _spec(symbol: String, label: String, per_count: Dictionary = {}, flat: Dictionary = {}) -> Dictionary:
	var sp: Dictionary = RuleG.new_spec(symbol, label)
	sp["per_count"] = per_count
	sp["flat"] = flat
	return sp


func _verdict(spec: Dictionary, ctx: Dictionary) -> String:
	return String(m.call("check", spec, ctx)["verdict"])


# --- The overview table (classes overview, "A die on a card beats the die alone") ----------------

func test_ladle_lob_force_passes() -> void:
	var ctx: Dictionary = _ctx("ladle_lob", 2, false, BUTTER_GLIDE, 3.0)
	assert_eq(_verdict(_spec("force", "[F]", {"damage": 2}), ctx), "pass")


func test_ladle_lob_motion_fails() -> void:
	# [M]: range 3 to 5, against Step's free Butter Glide.
	var ctx: Dictionary = _ctx("ladle_lob", 2, false, BUTTER_GLIDE, 3.0)
	var row: Dictionary = m.call("check", _spec("motion", "[M]", {}, {"range_hex": 2}), ctx)
	assert_true(RuleG.is_failing(String(row["verdict"])), "Ladle Lob [M] fails: %s" % row)


func test_shovel_force_passes() -> void:
	var ctx: Dictionary = _ctx("shovel", 2, false, STEAM_DASH)
	assert_eq(_verdict(_spec("force", "[F]", {"damage": 2}), ctx), "pass")


func test_shovel_motion_fails() -> void:
	var ctx: Dictionary = _ctx("shovel", 2, false, STEAM_DASH)
	var row: Dictionary = m.call("check", _spec("motion", "[M]", {"push": 1}), ctx)
	assert_true(RuleG.is_failing(String(row["verdict"])), "Shovel [M] fails: %s" % row)


func test_hot_coal_force_threshold_fails() -> void:
	# Open [F] 2+: +2 damage to every unit within 1, against Charge on the same card.
	var ctx: Dictionary = _ctx("hot_coal_in_the_pocket", 2, true, STEAM_DASH, 6.0)
	var sp: Dictionary = _spec("force", "[F] 2+", {"damage": 2})
	sp["min_force"] = 2
	sp["open"] = true
	var row: Dictionary = m.call("check", sp, ctx)
	assert_eq(String(row["verdict"]), "fail")
	assert_false((row["faces"] as Dictionary).has("x1"), "a 2+ threshold is not checked on x1")
	assert_almost_eq(float(row["faces"]["x2"]["margin"]), 0.0, 0.001, "x2 is equal")
	assert_lt(float(row["faces"]["x3"]["margin"]), 0.0, "x3 is worse than Charge")


func test_banked_coals_ward_fails_with_no_hero_within_1() -> void:
	var ctx: Dictionary = _ctx("banked_coals", 0, false, STEAM_DASH, 10.0)
	var sp: Dictionary = _spec("ward", "[W]", {"ward": 2})
	sp["self_keys"] = ["ward"]
	sp["ward_allies"] = 1
	var row: Dictionary = m.call("check", sp, ctx)
	assert_eq(String(row["verdict"]), "equal")
	assert_true(RuleG.is_failing(String(row["verdict"])))
	(m.get("model") as Dictionary)["allies_within_1"] = 1
	assert_eq(_verdict(sp, ctx), "pass", "passes with one hero within 1")


func test_rare_slot_riders_tie_their_basic_uses() -> void:
	var ctx: Dictionary = _ctx("shovel", 2, false, STEAM_DASH)
	for r: String in ["hook", "fork", "poppet", "key"]:
		assert_eq(_verdict(RuleG.rare_spec(r, {}), ctx), "equal", r)


# --- Verdict rules ------------------------------------------------------------------------------

func test_borderline_when_one_rate_flips_it() -> void:
	var mv: MoveData = MoveData.new()
	mv.range_hexes = 1
	var ctx: Dictionary = {"id": "c", "name": "c", "units_hit": 1.0, "cooldown": 5.0, "main_key": "damage",
		"first_damage": 2, "move": mv}
	# 2 range per Motion (0.8) against a 1-hex Move (0.75): passes, but not at range_hex x0.75.
	var row: Dictionary = m.call("check", _spec("motion", "[M]", {"range_hex": 2}), ctx)
	assert_eq(String(row["verdict"]), "borderline")
	assert_eq(String(row["base_verdict"]), "pass")
	assert_has(row["flips_on"], "range_hex")


func test_unvalued_parts_make_a_failing_socket_manual() -> void:
	var ctx: Dictionary = _ctx("c", 2, false, STEAM_DASH)
	var sp: Dictionary = _spec("motion", "[M]", {"push": 1})
	sp["manual"] = ["bonus_area 1"]
	assert_eq(_verdict(sp, ctx), "manual")
	var sp2: Dictionary = _spec("force", "[F]", {"damage": 2})
	sp2["manual"] = ["bonus_area 1"]
	assert_eq(_verdict(sp2, ctx), "pass", "a pass stays a pass: the unvalued part only adds")
	ctx["move"] = null
	assert_eq(_verdict(_spec("motion", "[M]", {"push": 1}), ctx), "manual", "no Move to value Step")


func test_expected_margin_over_class_faces() -> void:
	var ctx: Dictionary = _ctx("shovel", 2, false, STEAM_DASH)
	var faces: Array = [{"force": 1}, {"force": 2}, {"ward": 1}, {"motion": 1}]
	var row: Dictionary = m.call("check", _spec("force", "[F]", {"damage": 2}), ctx, faces)
	assert_almost_eq(float(row["expected_margin"]), 1.5, 0.001, "(+1 + +2) / 2")
	assert_almost_eq(float(row["p_fit"]), 0.5, 0.001)


# --- Reading resources --------------------------------------------------------------------------

func test_reads_the_symbol_socket_schema() -> void:
	var card: SymbolCard = SymbolCard.new()
	card.target = SymbolCard.Target.ADJACENT
	var dmg: EffectData = EffectData.new()
	dmg.amount = 2
	card.effects = [dmg]
	var f: SymbolSocket = SymbolSocket.new()
	f.damage_per_force = 2
	var t: SymbolSocket = SymbolSocket.new()
	t.min_force = 2
	t.damage_per_force = 2
	var w: SymbolSocket = SymbolSocket.new()
	w.kind = SymbolSocket.Kind.WARD
	card.sockets = [f, t, w]
	var sp: Dictionary = m.call("socket_specs", card)
	var ctx: Dictionary = m.call("card_context", card, load(STEAM_DASH))
	var by_label: Dictionary = {}
	for spec: Dictionary in sp["specs"]:
		by_label[spec["label"]] = m.call("check", spec, ctx)
	assert_eq(String(by_label["[F]"]["verdict"]), "pass")
	assert_eq(String(by_label["[F] 2+"]["verdict"]), "fail")
	assert_eq(String(by_label["[W]"]["verdict"]), "equal", "default Ward per Ward equals Cover")
	assert_true(by_label.has("rare: Hook"), "every socketed card gets its rare slot rows")


func test_reads_current_cards_and_skips_removed_socket_kinds() -> void:
	var shovel: Resource = load("res://data/cards/shovel.tres")
	var sp: Dictionary = m.call("socket_specs", shovel)
	var labels: Array = (sp["specs"] as Array).map(func(s: Dictionary) -> String: return String(s["label"]))
	if "[F] (Pips)" in labels:
		# Pre-symbol data: the face's value added to damage is +1 per Force, the same as Charge.
		var ctx: Dictionary = m.call("card_context", shovel, load(STEAM_DASH))
		var spec: Dictionary = (sp["specs"] as Array)[labels.find("[F] (Pips)")]
		assert_eq(_verdict(spec, ctx), "equal")
	for sk: Dictionary in sp["skipped"]:
		assert_eq(String(sk["reason"]), "socket kind removed from the dice rules")


func test_tool_lists_every_class_card_with_sockets() -> void:
	var report: Dictionary = Check.call("run", m, "")
	var listed: Dictionary = {}
	for row: Dictionary in report["rows"]:
		listed[String(row["card"])] = true
	for sk: Dictionary in report["skipped"]:
		listed[String(sk["card"])] = true
	for f: String in DirAccess.get_files_at("res://data/classes/"):
		if not f.ends_with(".tres"):
			continue
		var cd: Resource = load("res://data/classes/" + f)
		if not ("deck" in cd):
			continue
		var cards: Array = []
		cards.append_array(cd.get("keepsakes"))
		cards.append_array(cd.get("deck"))
		for card: Resource in cards:
			if not (card.get("sockets") as Array).is_empty():
				assert_true(listed.has(String(card.get("id"))), "%s lists %s" % [f, card.get("id")])
	assert_gt(int(report["sockets"]), 0)
	var c: Dictionary = report["counts"]
	assert_eq(int(c["pass"]) + int(c["equal"]) + int(c["fail"]) + int(c["borderline"]) + int(c["manual"]), int(report["sockets"]))
	assert_true(String(Check.call("markdown", report)).begins_with("# Rule G check"))
