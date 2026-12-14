extends GutTest
## HP carries over for every hero of a party, not only hero 0: a won fight
## records each hero's end HP (healed by the rules' percent), and the host's
## next shared fight starts each hero at its own carried HP.

const CLASSES: Array[StringName] = [&"stoker", &"kitchen_witch", &"lamplighter"]
const PORT: int = 36380

var _app: MenuApp


func after_each() -> void:
	if is_instance_valid(_app):
		_app.close_net()
	_app = null


func test_three_heroes_carry_their_own_hp() -> void:
	var rules: RulesData = load(FightRunner.RULES_PATH) as RulesData
	var first: Battle = NetFightSetup.build(CLASSES, 11)
	var heroes: Array[Unit] = first.heroes()
	assert_eq(heroes.size(), 3)
	var lost: Array[int] = [3, 7, 10]
	for i: int in heroes.size():
		heroes[i].hp = heroes[i].max_hp - lost[i]
	var hp: RunHp = RunHp.new()
	hp.after_fight(first.result()["heroes"], rules)
	var want: Array[int] = []
	for i: int in heroes.size():
		var max_hp: int = heroes[i].max_hp
		want.append(mini(max_hp, heroes[i].hp + (max_hp * rules.fight_heal_percent + 99) / 100))
		assert_eq(hp.start_hp(heroes[i].hero.player_id), want[i], "hero %d carries its own HP" % i)
	assert_ne(want[0], want[2], "the heroes carry different HP")
	var starts: Array = []
	for i: int in heroes.size():
		starts.append(hp.start_hp(i))
	var next: Battle = NetFightSetup.build(CLASSES, 12, null, -1, starts)
	for u: Unit in next.heroes():
		assert_eq(u.hp, want[u.hero.player_id], "hero %d starts the next fight at its carried HP" % u.hero.player_id)
	var copy: RunHp = RunHp.new()
	copy.from_dict(hp.to_dict())
	for i: int in heroes.size():
		assert_eq(copy.start_hp(i), want[i], "the carried HP crosses the wire to the clients")


func test_host_fight_screen_carries_every_heros_hp() -> void:
	_app = MenuApp.new()
	_app.auto_start = false
	_app.settings_path = "user://test_party_hp_settings.cfg"
	_app.unlocks_path = "user://test_party_hp_unlocks.tres"
	add_child_autofree(_app)
	assert_eq(_app.net.host(PORT), OK)
	_app.lobby.open_as_host()
	_app.lobby.set_local_class(CLASSES[0])
	# Two more seats in the roster (their peers never connect; the host builds the fight for all three).
	for i: int in [2, 3]:
		_app.lobby.state.add_player(i, "P%d" % i)
		_app.lobby.state.set_class(i, CLASSES[i - 1])
	_app.session.run_hp.from_dict({"hp": {0: 30, 1: 17, 2: 9}, "max": {0: 40, 1: 40, 2: 40}})
	_app.net_flow.begin()
	var fight: FightScreen = _app.push(&"fight", {"seed": 3}) as FightScreen
	assert_eq(fight.session.battle, _app.net.battle, "the host plays the shared fight")
	var by_player: Dictionary = {}
	for u: Unit in _app.net.battle.heroes():
		by_player[u.hero.player_id] = u.hp
	assert_eq(by_player, {0: 30, 1: 17, 2: 9}, "every hero starts at its own carried HP")
	_app.close_net()
	for p: String in ["user://test_party_hp_settings.cfg", "user://test_party_hp_unlocks.tres"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
