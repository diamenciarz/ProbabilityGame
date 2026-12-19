extends GutTest
## Road clear check (docs/architecture.md, Road clear check): every Across
## Town beat the road smoke's bot never clears has a fixed input script in
## tests/fixtures/road_clear/ that clears it inside its fail_bell, or is
## marked impossible with the reason. Rerun after any road, card, monster or
## class data change; tools/road_clear_check.gd --search finds a new script.
## An item ending in :gold is a script that must also earn the beat's Gold.

const BEATS: Array[String] = [
	"kitchen_witch:1", "kitchen_witch:3", "kitchen_witch:4",
	"stoker:1", "stoker:2", "stoker:3", "stoker:4",
	"lamplighter:1", "lamplighter:2", "lamplighter:4",
	"lockkeeper:2", "lockkeeper:3", "lockkeeper:4",
	"bellringer:2", "bellringer:4",
	"affineur:1", "affineur:2", "affineur:3",
	"scrap_shepherd:2", "scrap_shepherd:3", "scrap_shepherd:4",
	"underwriter:1", "underwriter:3",
	"notary_of_the_deep:1", "notary_of_the_deep:2", "notary_of_the_deep:3", "notary_of_the_deep:4",
	"the_half_drowned:1", "the_half_drowned:4",
	"kitchen_witch:5:gold",
]


func test_scripted_play_clears_the_beat(item: String = use_parameters(BEATS)) -> void:
	var parts: PackedStringArray = item.split(":")
	var gold: bool = parts.size() > 2 and parts[2] == "gold"
	var path: String = RoadClearPlay.path_for(StringName(parts[0]), int(parts[1]), gold)
	var p: RoadClearPlay = RoadClearPlay.load_fixture(path)
	assert_not_null(p, "fixture %s" % path)
	if p == null:
		return
	if p.status != "clear":
		pending("%s: no play clears it: %s" % [item, p.reason])
		return
	var r: RoadRunner = p.replay()
	assert_eq(r.outcome, RoadRunner.Outcome.SUCCESS, "%s cleared (failed: %s at Bell %d)" % [item, r.fail_reason, r.battle.bell_index])
	if gold:
		assert_true(r.gold, "%s earned Gold" % item)


func test_kitchen_witch_4_edge_hint_shows_in_its_scripted_play() -> void:
	var p: RoadClearPlay = RoadClearPlay.load_fixture(RoadClearPlay.path_for(&"kitchen_witch", 4))
	var r: RoadRunner = p.replay()
	assert_true(r.hint_shown(), "the Curdled hint shows on the first Curdled monster")


func test_fixture_round_trips() -> void:
	var p: RoadClearPlay = RoadClearPlay.new()
	p.road_id = &"stoker"
	p.beat_index = 1
	var c: BattleCommand = BattleCommand.move(0, 0, Vector2i(2, -1), 7)
	p.commands.append({"at": 12, "cmd": c})
	var back: RoadClearPlay = RoadClearPlay.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())) as Dictionary)
	var bc: BattleCommand = back.commands[0]["cmd"] as BattleCommand
	assert_eq(int(back.commands[0]["at"]), 12)
	assert_eq(bc.type, BattleCommand.Type.MOVE)
	assert_eq(bc.target_hex, Vector2i(2, -1))
	assert_eq(bc.face_uid, 7)
