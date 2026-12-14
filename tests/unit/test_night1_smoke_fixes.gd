extends GutTest
## Night 1 smoke follow-ups: a Seen class is not an unlock, the smoke
## harness opens locked classes through the campaign save, the bot cycles a
## hand of only utility cards, and a retry deals new dice and draws against
## the same monsters.

const BF: GDScript = preload("res://tests/helpers/battle_fixture.gd")
const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const RULES_PATH: String = "res://data/rules/core_rules.tres"


func after_each() -> void:
	Fixture.clean()


func _app_with_save(save: CampaignSave) -> MenuApp:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	app.session.save = save
	app.refresh_codex_campaigns()
	return app


# --- Bug 1: a Seen entry is not a class unlock -----------------------------------

func test_night_1_win_unlocks_only_the_scrap_shepherd() -> void:
	var save: CampaignSave = CampaignSave.new()
	var app: MenuApp = _app_with_save(save)
	var h: Night1SmokeHarness = Night1SmokeHarness.new()
	add_child_autofree(h)
	h.app = app
	var before: Array = h._locked_classes()
	save.record_clear(1)
	var after: Array = h._locked_classes()
	var gained: Array = []
	for id: String in before:
		if not after.has(id):
			gained.append(id)
	assert_eq(gained, ["scrap_shepherd"], "the Half-Drowned is only Seen after Night 1")
	assert_true(after.has("the_half_drowned"))
	assert_eq(app.codex.state_of("class/the_half_drowned"), UnlockState.State.SEEN, "named in the Codex")
	assert_false(save.is_class_unlocked(&"the_half_drowned"))
	for n: int in [2, 3, 4]:
		save.record_clear(n)
	assert_false(h._locked_classes().has("the_half_drowned"), "Night 4 opens them")
	h.app = null


# --- Bug 2: the smoke harness opens a locked class through the save --------------

func test_smoke_override_opens_a_locked_class_for_class_select() -> void:
	var app: MenuApp = _app_with_save(CampaignSave.new())
	for id: StringName in [&"scrap_shepherd", &"underwriter", &"notary_of_the_deep", &"the_half_drowned"]:
		assert_false(app.codex.class_open(id), "%s locked for players" % id)
		Night1SmokeHarness.force_class_open(app, id)
		assert_true(app.codex.class_open(id), String(id))
		assert_true(app.session.save.is_class_unlocked(id), "through the save's unlocks")
		var screen: MenuScreen = app.push(&"class_select")
		(screen.find_child(String(id), true, false) as Button).pressed.emit()
		assert_false((screen.get(&"confirm_button") as Button).disabled, "%s can be confirmed" % id)
		app.pop()


func test_smoke_override_leaves_other_saves_locked() -> void:
	var app: MenuApp = _app_with_save(CampaignSave.new())
	Night1SmokeHarness.force_class_open(app, &"underwriter")
	var other: MenuApp = _app_with_save(CampaignSave.new())
	assert_false(other.codex.class_open(&"underwriter"), "a real player's campaign is untouched")


# --- Bug 3: the bot cycles a hand of only utility cards ---------------------------

func _utility_battle() -> Dictionary:
	var rules: RulesData = load(RULES_PATH) as RulesData
	var lockkeeper: ClassData = load("res://data/classes/lockkeeper.tres") as ClassData
	var classes: Array[ClassData] = [lockkeeper]
	var b: Battle = BF.make(classes, 1, BF.arena(5), rules)
	var u: Unit = b.heroes()[0]
	var far: Vector2i = Vector2i.ZERO
	for hx: Vector2i in b.board.hexes():
		if b.board.cell(hx) == Board.Cell.STREET and b.board.unit_at(hx) == null and HexCoord.distance_v(u.hex, hx) > HexCoord.distance_v(u.hex, far):
			far = hx
	b.spawn_monster(BF.enemy(40), far)
	var utility: Array[StringName] = [&"high_water", &"high_water", &"open_the_sluice", &"rusted_lock_gate", &"rusted_lock_gate"]
	var hand: CardHand = u.hero.hand
	for i: int in hand.slots.size():
		hand.slots[i] = load("res://data/cards/%s.tres" % utility[i % utility.size()]) as CardData
		hand.keepsake_of[i] = null
	return {"b": b, "u": u, "utility": utility}


func test_bot_plays_a_utility_card_when_the_hand_has_no_damage() -> void:
	var w: Dictionary = _utility_battle()
	var b: Battle = w["b"]
	var u: Unit = w["u"]
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	assert_false(bot._hand_has_damage(u), "the soft-lock hand: no Jab or Lunge")
	bot.decide(b)
	BF.advance_to(b, bot.stall_ticks + 2)
	var cmds: Array[BattleCommand] = bot._best_cards(b, u)
	assert_eq(cmds.size(), 1, "one utility card is played once the fight stalls")
	if cmds.size() == 1:
		assert_true((w["utility"] as Array).has(cmds[0].card_id), String(cmds[0].card_id))
		assert_eq(b.check_command(cmds[0]), "", "a legal play")
		var slots_before: int = u.hero.hand.locked_count()
		BF.act(b, cmds[0])
		assert_gt(u.hero.hand.locked_count(), slots_before, "the slot goes on cooldown, so it draws again")


func test_bot_keeps_a_damage_hand_unchanged() -> void:
	var w: Dictionary = _utility_battle()
	var b: Battle = w["b"]
	var u: Unit = w["u"]
	u.hero.hand.slots[0] = load("res://data/cards/jab.tres") as CardData if ResourceLoader.exists("res://data/cards/jab.tres") else BF.strike()
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	assert_true(bot._hand_has_damage(u))
	BF.advance_to(b, bot.stall_ticks + 2)
	for c: BattleCommand in bot._best_cards(b, u):
		assert_false((w["utility"] as Array).has(c.card_id), "no forced utility play while a damage card is in hand")


# --- Item 5: a retry keeps the monsters and deals new dice and draws --------------

func _lineup(b: Battle) -> Array:
	var out: Array = []
	for m: Unit in b.monsters():
		out.append("%s@%s" % [m.enemy.id, m.hex])
	for e: EnemyData in b.pending_spawns():
		out.append(String(e.id))
	return out


func _first_hand(b: Battle) -> Array:
	var out: Array = []
	for c: CardData in b.heroes()[0].hero.hand.slots:
		out.append(String(c.id) if c != null else "")
	return out


func test_retry_keeps_the_lineup_but_draws_differently() -> void:
	var run: CampaignRun = CampaignRun.start(NightContent.load_night(), SimRng.new(7))
	run.finish_intro()
	run.begin_from_map()
	var kw: ClassData = load("res://data/classes/kitchen_witch.tres") as ClassData
	var rules: RulesData = load(RULES_PATH) as RulesData
	var fight_seed: int = 4242
	var first: FightSession = FightSession.create(kw, fight_seed, 0, [], run.current_encounter(), rules, -1, CampaignRun.hero_seed(fight_seed, run.retries))
	run.on_tide_lost()
	run.restart_night()
	assert_eq(run.retries, 1)
	run.begin_from_map()
	var again: FightSession = FightSession.create(kw, fight_seed, 0, [], run.current_encounter(), rules, -1, CampaignRun.hero_seed(fight_seed, run.retries))
	assert_eq(again.battle.setup.encounter.id, first.battle.setup.encounter.id, "same fight")
	assert_eq(again.battle.board.arena, first.battle.board.arena, "same map")
	assert_eq(_lineup(again.battle), _lineup(first.battle), "same monsters in the same places and order")
	assert_ne(_first_hand(again.battle), _first_hand(first.battle), "a new first draw")
	var replay: FightSession = FightSession.create(kw, fight_seed, 0, [], run.current_encounter(), rules, -1, CampaignRun.hero_seed(fight_seed, 1))
	assert_eq(_first_hand(replay.battle), _first_hand(again.battle), "the same retry draws the same, so tests reproduce")


func test_hero_seed_is_fixed_and_differs_per_retry() -> void:
	assert_eq(CampaignRun.hero_seed(11, 2), CampaignRun.hero_seed(11, 2))
	assert_ne(CampaignRun.hero_seed(11, 0), CampaignRun.hero_seed(11, 1))
	assert_ne(CampaignRun.hero_seed(11, 1), CampaignRun.hero_seed(12, 1))


func test_no_hero_seed_keeps_one_stream() -> void:
	var b: Battle = BF.make([BF.hero_class()] as Array[ClassData])
	assert_same(b.hero_rng, b.rng, "fights outside the campaign are unchanged")


# --- Bug 4: Witness (LOAD_DIE) shows a cue on play --------------------------------

func test_loading_a_die_flashes_it_gold_with_a_ring() -> void:
	var notary: ClassData = load("res://data/classes/notary_of_the_deep.tres") as ClassData
	var classes: Array[ClassData] = [notary]
	var b: Battle = BF.make(classes, 1, null, load(RULES_PATH) as RulesData)
	var host: Control = Control.new()
	host.size = Vector2(1920, 1080)
	add_child_autofree(host)
	var hud: FightHud = FightHud.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(hud)
	hud.build(b, b.heroes()[0], CodexIndex.new())
	var ring: TextureRect = hud.mark_loaded(&"class_dice", "class dice")
	assert_not_null(ring, "a ring over the loaded die")
	if ring != null:
		assert_eq(ring.texture, AssetLookup.loaded_die_ring(), "the status pip flare, no new art")
		assert_not_null(ring.texture)
		var die: DieView = ring.get_parent() as DieView
		assert_not_null(die, "on the first die of the class dice tray")
		assert_eq(die.modulate, FightHud.LOADED_GOLD, "the die flashes gold")
	assert_not_null(AssetLookup.sfx(AssetLookup.LOADED_DIE_SFX), "the pocket-watch tick exists")
	assert_null(hud.mark_loaded(&"no_such_group", "nothing"))


func test_witness_loads_a_die() -> void:
	var witness: CardData = load("res://data/cards/witness.tres") as CardData
	var loads: bool = false
	for fx: EffectData in witness.effects:
		loads = loads or fx.kind == EffectData.Kind.LOAD_DIE
	assert_true(loads, "the cue is keyed on LOAD_DIE")
