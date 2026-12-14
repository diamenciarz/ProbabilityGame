extends GutTest
## Rule G checker (tools/balance/rule_g_check.gd, core rules 5.11). Hand-checked verdicts are
## reproduced from socket specs, with the real class Moves for Step. The tool is also run over
## the real class data, which must have no failing card socket and no failing Fork.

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


func test_hook_poppet_and_key_add_their_basic_use_to_the_rider() -> void:
	var ctx: Dictionary = _ctx("shovel", 2, false, STEAM_DASH)
	var expect: Dictionary = {"hook": 0.75, "poppet": 1.8, "key": 2.0}
	for r: String in expect:
		var row: Dictionary = m.call("check", RuleG.rare_spec(r, {}), ctx)
		assert_eq(String(row["verdict"]), "pass", r)
		assert_almost_eq(float(row["worst_margin"]), float(expect[r]), 0.001, "%s: the rider on top of the basic use" % r)
	(m.get("model") as Dictionary)["rare_slot_basic_use"] = []
	for r: String in ["hook", "poppet", "key"]:
		assert_eq(_verdict(RuleG.rare_spec(r, {}), ctx), "equal", "%s rider alone ties its basic use" % r)


func test_fork_rider_beats_spark_on_every_card() -> void:
	# Half the first damage rounded up, at least 2, against Spark's 1.
	for dmg: int in [0, 1, 2, 3, 6]:
		var ctx: Dictionary = _ctx("c", dmg, false, STEAM_DASH)
		var row: Dictionary = m.call("check", RuleG.rare_spec("fork", {}), ctx)
		assert_eq(String(row["verdict"]), "pass", "first damage %d" % dmg)
		assert_gte(float(row["worst_margin"]), 1.0, "first damage %d" % dmg)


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
	assert_eq(String(by_label["[F] 2+"]["verdict"]), "pass", "damage_per_force counts per Force past the threshold")
	assert_eq(String(by_label["[W]"]["verdict"]), "equal", "default Ward per Ward equals Cover")
	assert_true(by_label.has("rare: Hook"), "every socketed card gets its rare slot rows")


func test_reads_current_cards_and_skips_removed_socket_kinds() -> void:
	var shovel: Resource = load("res://data/cards/shovel.tres")
	var sp: Dictionary = m.call("socket_specs", shovel)
	var labels: Array = (sp["specs"] as Array).map(func(s: Dictionary) -> String: return String(s["label"]))
	assert_has(labels, "[F]")
	# +2 damage per Force against Charge's +1.
	var ctx: Dictionary = m.call("card_context", shovel, load(STEAM_DASH))
	var row: Dictionary = m.call("check", (sp["specs"] as Array)[labels.find("[F]")], ctx)
	assert_eq(String(row["verdict"]), "pass")
	assert_almost_eq(float(row["faces"]["x1"]["margin"]), 1.0, 0.001)
	for sk: Dictionary in sp["skipped"]:
		assert_eq(String(sk["reason"]), "socket kind removed from the dice rules")


func _row(report: Dictionary, card: String, socket: String) -> Dictionary:
	for row: Dictionary in report["rows"]:
		if String(row["card"]) == card and String(row["socket"]) == socket:
			return row
	return {}


func test_pips_threshold_reads_as_force_threshold() -> void:
	# Toll's "[P] 4+" is "[F] 2+": checked on x2 and x3 only, its bonus once, +1 damage per Force.
	var toll: Resource = load("res://data/cards/toll.tres")
	var specs: Array = m.call("socket_specs", toll)["specs"]
	var spec: Dictionary = {}
	for s: Dictionary in specs:
		if String(s["label"]) == "[F] 2+":
			spec = s
	assert_false(spec.is_empty(), "Toll's threshold socket is read as [F] 2+")
	assert_eq(int(spec["min_force"]), 2)
	var cd: Resource = load("res://data/classes/bellringer.tres")
	var row: Dictionary = m.call("check", spec, m.call("card_context", toll, cd.get("move")))
	assert_false((row["faces"] as Dictionary).has("x1"))
	assert_eq(String(row["verdict"]), "pass")
	assert_gte(float(row["worst_margin"]), 1.0)


func test_step_rider_and_waived_recoil_are_valued() -> void:
	var report: Dictionary = Check.call("run", m, "")
	for socket: String in ["[M]", "[M] #2"]:
		var r1: Dictionary = _row(report, "open_the_sluice", socket)
		assert_eq(String(r1["verdict"]), "pass", "Open the Sluice %s" % socket)
		assert_gte(float(r1["worst_margin"]), 1.0)
	var bc: Dictionary = _row(report, "binding_contract", "[M]")
	assert_eq(String(bc["verdict"]), "pass")
	assert_gte(float(bc["worst_margin"]), 2.0, "the face pays Recoil 2 on top of the Step")
	assert_gte(float(_row(report, "whistle", "[M]")["worst_margin"]), 1.0)


func test_reads_the_real_dice_groups() -> void:
	var report: Dictionary = Check.call("run", m, "")
	for c: Dictionary in report["classes"]:
		assert_eq(String(c["dice_source"]), "data", String(c["class"]))
	# A pre-symbol die: Pips through pips_force, weights repeat a face, Essence fits nothing.
	assert_eq(m.call("face_symbols", "5"), {"force": 2})
	assert_eq(m.call("face_symbols", "6"), {"force": 3})
	assert_eq(m.call("face_symbols", "ward"), {"ward": 1})
	assert_eq(m.call("face_symbols", "X"), {"none": 1})
	assert_eq(m.call("face_symbols", "blank"), {})
	var die: DiceData = DiceData.new()
	var faces: Array[Dictionary] = [{"force": 1}, {"force": 1}, {"force": 2}, {"blank": 1}]
	die.faces = faces
	var group: DiceGroupData = DiceGroupData.new()
	group.dice = [die]
	var cls: ClassData = ClassData.new()
	cls.class_dice = group
	var got: Dictionary = m.call("class_faces", cls)
	assert_eq(String(got["source"]), "data")
	assert_eq(got["faces"], [{"force": 1}, {"force": 1}, {"force": 2}])


## Sockets that miss rule G as their class page writes them, with the verdict
## the page records (docs/classes/affineur.md and scrap-shepherd.md, "Rule G
## check"). Waiting on a design decision; a fix removes the line here.
const KNOWN_MISSES: Dictionary = {
	"bowl [M]": "fail",
	"washed_rind_parcel [F] 2+": "fail",
	"overwound [M]": "borderline",
}


func test_real_data_has_no_failing_card_socket_or_rare_slot() -> void:
	var report: Dictionary = Check.call("run", m, "")
	var missed: int = 0
	for row: Dictionary in report["rows"]:
		var key: String = "%s %s" % [row["card"], row["socket"]]
		if KNOWN_MISSES.has(key):
			assert_eq(String(row["verdict"]), KNOWN_MISSES[key], "%s: as its page records" % key)
			missed += 1
			continue
		assert_eq(String(row["verdict"]), "pass", key)
	assert_eq(missed, KNOWN_MISSES.size(), "every known miss is still in the data")
	var counts: Dictionary = report["counts_card_sockets"]
	assert_eq(int(counts["fail"]), 2, "no failing card socket but the known misses")
	assert_eq(int(counts["equal"]), 0, "no tied card socket")
	assert_eq(int(counts["manual"]), 0, "every card socket is valued")
	assert_gt(int(counts["pass"]), 70, "every card socket is counted")
	var all: Dictionary = report["counts"]
	for k: String in ["equal", "manual"]:
		assert_eq(int(all[k]), 0, "no socket (rare slots included) is %s" % k)
	assert_eq(int(all["fail"]), 2, "only the known misses fail")
	assert_eq(int(all["borderline"]), 1, "only the known miss is borderline")
	assert_eq(int(all["pass"]) + KNOWN_MISSES.size(), (report["rows"] as Array).size(), "every other row passes")
	assert_true((report["skipped"] as Array).is_empty(), "no socket is skipped as unscorable")


## Only a card that hands its socketed face on (Second Helping) takes [Any].
func test_no_card_or_move_has_an_any_or_element_socket() -> void:
	for dir: String in ["res://data/cards/", "res://data/moves/"]:
		for f: String in DirAccess.get_files_at(dir):
			if not f.ends_with(".tres"):
				continue
			var r: Resource = load(dir + f)
			var hands_on: bool = false
			if r is CardData:
				for e: EffectData in (r as CardData).effects:
					hands_on = hands_on or e.kind == EffectData.Kind.GIVE_SOCKETED_FACE
			for s: SocketData in r.get("sockets"):
				if not hands_on:
					assert_ne(s.kind, SocketData.Kind.ANY, "%s has no [Any] socket" % f)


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
