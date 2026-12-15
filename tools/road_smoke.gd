extends SceneTree
## Road at Dusk smoke run (docs/architecture.md, Road smoke). Usage:
##   godot --headless --path . -s tools/road_smoke.gd -- [--classes a,b] [--seeds 1,2,3] [--out f.json]
## Walks every phase-1 road (Out the Door and Across Town, for each hero) on
## a fresh profile per hero and seed with the batch bot, plus one campaign
## run per hero (the road from the story intro to the map), then prints a
## Markdown report (and writes JSON and .md next to --out). Clears and losses
## are reported only. Exit 0 with no soft-lock and no error, 1 otherwise.

var _classes: Array[StringName] = []
var _seeds: PackedInt32Array = PackedInt32Array([1, 2, 3])
var _out: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = 0
	while i < args.size():
		var v: String = args[i + 1] if i + 1 < args.size() else ""
		match args[i]:
			"--classes":
				for c: String in v.split(",", false):
					_classes.append(StringName(c))
				i += 1
			"--seeds":
				_seeds = PackedInt32Array()
				for s: String in v.split(",", false):
					_seeds.append(int(s))
				i += 1
			"--out":
				_out = v
				i += 1
		i += 1
	if _classes.is_empty():
		_classes = RoadSmokeHarness.CLASS_IDS.duplicate()
	_go.call_deferred()


func _go() -> void:
	var h: RoadSmokeHarness = RoadSmokeHarness.new()
	root.add_child(h)
	var runs: Array = []
	for c: StringName in _classes:
		for s: int in _seeds:
			var r: Dictionary = await h.run_road(c, s)
			print("road_smoke: %s seed %d: %s, attempts %d, soft-locks %d, errors %d (%.1f s)" % [c, s, r["result"], (r["beats"] as Array).size(), (r["softlocks"] as Array).size(), r["errors"], r["seconds"]])
			runs.append(r)
		var at: RoadData = RoadBook.load_default().across_town(c)
		if at != null and at.meeting_night > 1:
			# The campaign check walks the road from the First Night's intro;
			# a later hero's road comes before a later night.
			continue
		var camp: Dictionary = await h.run_campaign(c, _seeds[0])
		print("road_smoke: campaign %s: %s, soft-locks %d, errors %d" % [c, camp["result"], (camp["softlocks"] as Array).size(), camp["errors"]])
		runs.append(camp)
	var s: Dictionary = RoadSmokeHarness.summary(runs)
	var md: String = RoadSmokeHarness.markdown(runs, s)
	print(md)
	if not _out.is_empty():
		var f: FileAccess = FileAccess.open(_out, FileAccess.WRITE)
		f.store_string(JSON.stringify({"summary": s, "runs": runs}, "  "))
		f.close()
		var m: FileAccess = FileAccess.open(_out.get_basename() + ".md", FileAccess.WRITE)
		m.store_string(md)
		m.close()
	h.queue_free()
	quit(0 if int(s["softlocks"]) == 0 and int(s["errors"]) == 0 else 1)
