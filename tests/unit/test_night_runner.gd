extends GutTest
## Whole-Night runner (tools/night_sim.gd): fight order and HP carry.


func test_fight_nodes_end_on_the_boss() -> void:
	var content: NightContent = NightContent.load_night()
	var nodes: Array[int] = NightRunner.fight_nodes(content)
	assert_eq(nodes.size(), 4, "three fights and Old Gloam")
	var map_nodes: Array[MapNodeData] = content.night.map.nodes
	assert_eq(map_nodes[nodes[nodes.size() - 1]].kind, MapNodeData.Kind.BOSS)


func test_a_night_carries_hp_between_fights() -> void:
	var rules: RulesData = load(FightRunner.RULES_PATH) as RulesData
	var row: Dictionary = NightRunner.run_night(NightContent.load_night(), rules, SimRng.new(7), {"classes": ["stoker"]})
	var fights: Array = row["fights"]
	assert_gt(fights.size(), 0)
	var first: Dictionary = fights[0]
	assert_eq(first["start_hp"], first["max_hp"], "the night starts at full HP")
	for i: int in range(1, fights.size()):
		var prev: Dictionary = fights[i - 1]
		var cur: Dictionary = fights[i]
		var mx: int = int(prev["max_hp"][0])
		var want: int = mini(mx, int(prev["end_hp"][0]) + (mx * rules.fight_heal_percent + 99) / 100)
		assert_eq(int(cur["start_hp"][0]), want, "fight %d starts from the carried HP" % i)
	assert_eq(int(row["fights_won"]) + (0 if bool(row["win"]) else 1), fights.size())
	assert_eq(bool(row["win"]), String(row["lost_at"]).is_empty())


func test_same_seed_same_night() -> void:
	var rules: RulesData = load(FightRunner.RULES_PATH) as RulesData
	var a: Dictionary = NightRunner.run_batch(1, 3, {"classes": ["kitchen_witch"]})
	var b: Dictionary = NightRunner.run_batch(1, 3, {"classes": ["kitchen_witch"]})
	assert_eq(JSON.stringify(a), JSON.stringify(b))
	assert_eq(int(a["fight_heal_percent"]), rules.fight_heal_percent)
