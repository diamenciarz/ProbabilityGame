extends SceneTree
## Rule G checker (core rules 5.11): for every class card with sockets, the damage-equivalent of
## a face spent on the card against that face's best basic use (dice 1.1). Read only.
##   godot --headless --path . -s tools/balance/rule_g_check.gd -- [--class X] [--config f.cfg] --out f.json
## Writes f.json and a markdown table next to it (f.md). Rates: tools/balance/rule_g_rates.cfg.

const RuleG: GDScript = preload("res://tools/balance/rule_g_model.gd")
const CLASS_DIR: String = "res://data/classes/"


func _init() -> void:
	var a: Dictionary = {"class": "", "out": "rule_g.json", "config": RuleG.DEFAULT_CONFIG}
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = 0
	while i + 1 < args.size():
		a[args[i].trim_prefix("--")] = args[i + 1]
		i += 2
	var m: RefCounted = RuleG.new(String(a["config"]))
	var report: Dictionary = run(m, String(a["class"]))
	var out_path: String = String(a["out"])
	var fa: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if fa == null:
		push_error("cannot write %s" % out_path)
		quit(2)
		return
	fa.store_string(JSON.stringify(report, "\t"))
	fa.close()
	var md_path: String = out_path.get_basename() + ".md"
	var md: String = markdown(report)
	var fm: FileAccess = FileAccess.open(md_path, FileAccess.WRITE)
	fm.store_string(md)
	fm.close()
	print(summary_line(report))
	print("Wrote %s and %s" % [out_path, md_path])
	quit(0)


## Checks one class, or every class when `class_id` is "".
static func run(m: RefCounted, class_id: String) -> Dictionary:
	var classes: Array[Dictionary] = []
	var rows: Array = []
	var skipped: Array = []
	var files: PackedStringArray = DirAccess.get_files_at(CLASS_DIR)
	files.sort()
	for f: String in files:
		if not f.ends_with(".tres"):
			continue
		var cd: Resource = load(CLASS_DIR + f)
		if cd == null or not ("deck" in cd):
			continue
		if class_id != "" and String(cd.get("id")) != class_id:
			continue
		var res: Dictionary = m.call("check_class", cd)
		classes.append({"class": res["class"], "dice_source": res["dice_source"], "counts": RuleG.counts(res["rows"])})
		rows.append_array(res["rows"])
		skipped.append_array(res["skipped"])
	var worst: Array = rows.filter(func(r: Dictionary) -> bool: return RuleG.is_failing(String(r.get("base_verdict", r["verdict"]))) and r.has("worst_margin"))
	worst.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["worst_margin"]) < float(y["worst_margin"]))
	return {"rates": m.get("rates"), "model": m.get("model"), "classes": classes, "sockets": rows.size(),
		"counts": RuleG.counts(rows),
		"counts_card_sockets": RuleG.counts(rows.filter(func(r: Dictionary) -> bool: return not String(r["socket"]).begins_with("rare: "))),
		"counts_rare_slot": RuleG.counts(rows.filter(func(r: Dictionary) -> bool: return String(r["socket"]).begins_with("rare: "))),
		"worst": worst.slice(0, 5), "rows": rows, "skipped": skipped}


static func _counts_text(c: Dictionary) -> String:
	return "%d pass, %d equal, %d fail, %d borderline, %d manual" % [
		int(c["pass"]), int(c["equal"]), int(c["fail"]), int(c["borderline"]), int(c["manual"])]


static func summary_line(report: Dictionary) -> String:
	return "Rule G: %d sockets: %s (card sockets: %s; rare slot: %s); %d removed-kind sockets skipped" % [
		int(report["sockets"]), _counts_text(report["counts"]), _counts_text(report["counts_card_sockets"]),
		_counts_text(report["counts_rare_slot"]), (report["skipped"] as Array).size()]


static func _faces_text(row: Dictionary) -> String:
	var parts: PackedStringArray = []
	var faces: Dictionary = row.get("faces", {})
	for k: String in faces:
		parts.append("%s %+.2f" % [k, float(faces[k]["margin"])])
	return ", ".join(parts)


static func markdown(report: Dictionary) -> String:
	var lines: PackedStringArray = ["# Rule G check", "", summary_line(report), "",
		"| Class | Card | Socket | Margin per face | Expected margin | Verdict | Notes |", "|---|---|---|---|---|---|---|"]
	for row: Dictionary in report["rows"]:
		var exp: String = ""
		if row.get("expected_margin", null) != null:
			exp = "%+.2f (fits %d%%)" % [float(row["expected_margin"]), roundi(float(row["p_fit"]) * 100.0)]
		var verdict: String = String(row["verdict"])
		if row.has("base_verdict"):
			verdict += " (%s; %s)" % [row["base_verdict"], ", ".join(PackedStringArray(row["flips_on"]))]
		lines.append("| %s | %s | %s | %s | %s | %s | %s |" % [row["class"], row["card_name"], row["socket"],
			_faces_text(row), exp, verdict, "; ".join(PackedStringArray(row["notes"]))])
	if not (report["skipped"] as Array).is_empty():
		lines.append("")
		lines.append("Skipped (socket kinds no longer in the dice rules): %d." % (report["skipped"] as Array).size())
	return "\n".join(lines) + "\n"
