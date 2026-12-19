class_name RoadClearPlay
extends RefCounted
## A fixed input script for one Road at Dusk beat (docs/architecture.md, Road
## clear check): the beat's own scripted deck order and loaded rolls, one
## monster seed, and the exact commands a player sends, each on its tick.
## Replaying it on RoadRunner shows whether the beat clears inside its
## fail_bell as the data stands. Fixtures live in tests/fixtures/road_clear/,
## one JSON file per beat:
##
## (`road` is the hero's class id: only Across Town beats are checked.)
##
##   {"road": "stoker", "beat": 1, "seed": 1, "status": "clear",
##    "commands": [{"at": 45, "type": "MOVE", "target_hex": [2, 0]}, ...]}
##
## `status` is "clear" (the script must clear the beat) or "impossible" (no
## play found; `reason` and `fix` say why and what data change would do).
## `"gold": true` marks a script that must also earn the beat's Gold; its file
## is <hero>_<beat>_gold.json.

const FIXTURE_DIR: String = "res://tests/fixtures/road_clear"

var road_id: StringName = &""
var beat_index: int = 0
var seed: int = 1
var status: String = "clear"
var reason: String = ""
var fix: String = ""
## The script must earn Gold as well as clear the beat.
var gold: bool = false
## Each command and the tick it is sent on: {"at": int, "cmd": BattleCommand}.
var commands: Array[Dictionary] = []


## The beat's runner with the script played to the end of the beat (or past
## its fail_bell, whichever comes first).
func replay() -> RoadRunner:
	var r: RoadRunner = start_runner(road_id, beat_index, seed)
	var b: Battle = r.battle
	var cap: int = limit_ticks(r)
	var next: int = 0
	while r.running() and b.tick <= cap:
		while next < commands.size() and int(commands[next]["at"]) <= b.tick:
			var c: BattleCommand = (commands[next]["cmd"] as BattleCommand)
			b.submit(copy_command(c, b.tick, r.hero_id))
			next += 1
		b.step()
		r.update()
	return r


## A fresh runner for Across Town beat `p_beat` of hero `hero_id`. The road,
## class and rules are reloaded from disk into the cached resources, so data
## that something else in the process changed in memory (a test) cannot
## change the replay.
static func start_runner(hero_id: StringName, p_beat: int, p_seed: int) -> RoadRunner:
	var road: RoadData = _reload("res://data/roads/%s.tres" % hero_id) as RoadData
	var hero: ClassData = _reload("res://data/classes/%s.tres" % hero_id) as ClassData
	var rules: RulesData = _reload(RoadRunner.RULES_PATH) as RulesData
	return RoadRunner.start(road, p_beat, hero, p_seed, 0, rules)


static func _reload(path: String) -> Resource:
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE_DEEP)


## Ticks after which a beat that has not ended counts as lost.
static func limit_ticks(r: RoadRunner) -> int:
	var per_bell: int = int(r.battle.rules.bell_seconds * r.battle.rules.tick_rate)
	return (maxi(r.beat.fail_bell, 1) + 1) * per_bell


static func copy_command(c: BattleCommand, tick: int, actor: int) -> BattleCommand:
	var out: BattleCommand = BattleCommand.new()
	out.type = c.type
	out.tick = tick
	out.actor_id = actor
	out.group = c.group
	out.card_id = c.card_id
	out.slot = c.slot
	out.target_id = c.target_id
	out.target_ids = c.target_ids.duplicate()
	out.target_hex = c.target_hex
	out.direction = c.direction
	out.face_uids = c.face_uids.duplicate()
	out.face_uid = c.face_uid
	out.option = c.option
	return out


# --- JSON --------------------------------------------------------------------

static func path_for(p_road: StringName, p_beat: int, p_gold: bool = false) -> String:
	return "%s/%s_%d%s.json" % [FIXTURE_DIR, p_road, p_beat, "_gold" if p_gold else ""]


## Whether replay runner `r` met what this script promises: the beat cleared,
## and Gold earned for a Gold script.
func met(r: RoadRunner) -> bool:
	return r.outcome == RoadRunner.Outcome.SUCCESS and (not gold or r.gold)


static func load_fixture(path: String) -> RoadClearPlay:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var d: Variant = JSON.parse_string(f.get_as_text())
	if not d is Dictionary:
		return null
	return from_dict(d as Dictionary)


## Every fixture, sorted by file name.
static func load_all() -> Array[RoadClearPlay]:
	var out: Array[RoadClearPlay] = []
	var names: PackedStringArray = DirAccess.get_files_at(FIXTURE_DIR)
	names.sort()
	for n: String in names:
		if n.ends_with(".json"):
			var p: RoadClearPlay = load_fixture("%s/%s" % [FIXTURE_DIR, n])
			if p != null:
				out.append(p)
	return out


static func from_dict(d: Dictionary) -> RoadClearPlay:
	var p: RoadClearPlay = RoadClearPlay.new()
	p.road_id = StringName(str(d.get("road", "")))
	p.beat_index = int(d.get("beat", 0))
	p.seed = int(d.get("seed", 1))
	p.status = str(d.get("status", "clear"))
	p.reason = str(d.get("reason", ""))
	p.fix = str(d.get("fix", ""))
	p.gold = bool(d.get("gold", false))
	for row: Variant in d.get("commands", []) as Array:
		var r: Dictionary = row as Dictionary
		var c: BattleCommand = BattleCommand.new()
		c.type = BattleCommand.Type.get(str(r["type"])) as BattleCommand.Type
		c.group = StringName(str(r.get("group", "")))
		c.card_id = StringName(str(r.get("card", "")))
		c.slot = int(r.get("slot", -1))
		c.target_id = int(r.get("target_id", -1))
		c.target_hex = _vec(r.get("target_hex", [0, 0]))
		c.direction = int(r.get("direction", 0))
		c.face_uid = int(r.get("face_uid", -1))
		c.option = int(r.get("option", 0))
		for v: Variant in r.get("target_ids", []) as Array:
			c.target_ids.append(int(v))
		for v: Variant in r.get("face_uids", []) as Array:
			c.face_uids.append(int(v))
		p.commands.append({"at": int(r["at"]), "cmd": c})
	return p


func to_dict() -> Dictionary:
	var rows: Array = []
	for e: Dictionary in commands:
		var c: BattleCommand = e["cmd"] as BattleCommand
		var r: Dictionary = {"at": int(e["at"]), "type": BattleCommand.Type.keys()[c.type]}
		if c.group != &"":
			r["group"] = String(c.group)
		if c.card_id != &"":
			r["card"] = String(c.card_id)
		if c.slot >= 0:
			r["slot"] = c.slot
		if c.target_id >= 0:
			r["target_id"] = c.target_id
		if c.target_hex != Vector2i.ZERO:
			r["target_hex"] = [c.target_hex.x, c.target_hex.y]
		if c.direction != 0:
			r["direction"] = c.direction
		if c.face_uid >= 0:
			r["face_uid"] = c.face_uid
		if c.option != 0:
			r["option"] = c.option
		if not c.target_ids.is_empty():
			r["target_ids"] = Array(c.target_ids)
		if not c.face_uids.is_empty():
			r["face_uids"] = Array(c.face_uids)
		rows.append(r)
	var d: Dictionary = {"road": String(road_id), "beat": beat_index, "seed": seed, "status": status}
	if not reason.is_empty():
		d["reason"] = reason
	if not fix.is_empty():
		d["fix"] = fix
	if gold:
		d["gold"] = true
	d["commands"] = rows
	return d


func save(path: String = "") -> void:
	var f: FileAccess = FileAccess.open(path if not path.is_empty() else path_for(road_id, beat_index, gold), FileAccess.WRITE)
	f.store_string(_compact(to_dict()))
	f.close()


## One command per line, so a fixture diffs well.
static func _compact(d: Dictionary) -> String:
	var head: Dictionary = d.duplicate()
	var rows: Array = head["commands"]
	head.erase("commands")
	var lines: PackedStringArray = PackedStringArray()
	for r: Variant in rows:
		lines.append("    " + JSON.stringify(r))
	var top: String = JSON.stringify(head)
	return top.substr(0, top.length() - 1) + ",\n  \"commands\": [\n" + ",\n".join(lines) + "\n  ]\n}\n"


static func _vec(v: Variant) -> Vector2i:
	var a: Array = v as Array
	return Vector2i(int(a[0]), int(a[1])) if a.size() >= 2 else Vector2i.ZERO
