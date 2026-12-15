extends GutTest
## Night 1 smoke follow-ups: a Seen class is not an unlock, the smoke
## harness opens locked classes through the campaign save, the bot cycles a
## hand of only utility cards, and a retry deals new dice and draws against
## the same monsters. Also: High Water can be aimed, Carry the Flame is clicked
## on its hex, and Lock Swim never lands on a unit it shouldered.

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


# --- Bug 2: the smoke harness opens a locked class for its run only -------------

func test_smoke_override_opens_a_locked_class_for_class_select() -> void:
	var app: MenuApp = _app_with_save(CampaignSave.new())
	var h: Night1SmokeHarness = Night1SmokeHarness.new()
	add_child_autofree(h)
	h.app = app
	for id: StringName in [&"scrap_shepherd", &"underwriter", &"notary_of_the_deep", &"the_half_drowned"]:
		assert_false(app.codex.class_open(id), "%s locked for players" % id)
		assert_true(h.open_for_run(id), "opened by the override")
		assert_true(app.codex.class_open(id), "through CodexIndex.class_open: %s" % id)
		var screen: MenuScreen = app.push(&"class_select")
		(screen.find_child(String(id), true, false) as Button).pressed.emit()
		assert_false((screen.get(&"confirm_button") as Button).disabled, "%s can be confirmed" % id)
		app.pop()
		h.close_forced()
		assert_false(app.codex.class_open(id), "%s locked again after the run" % id)
	assert_false(h.open_for_run(&"kitchen_witch"), "an open class needs no override")
	h.app = null


func test_smoke_override_leaves_saves_and_players_locked() -> void:
	var save: CampaignSave = CampaignSave.new()
	var app: MenuApp = _app_with_save(save)
	var h: Night1SmokeHarness = Night1SmokeHarness.new()
	add_child_autofree(h)
	h.app = app
	h.open_for_run(&"underwriter")
	assert_false(save.is_class_unlocked(&"underwriter"), "the campaign save gains no unlock")
	h.close_forced()
	var other: MenuApp = _app_with_save(CampaignSave.new())
	assert_false(other.codex.class_open(&"underwriter"), "a real player still sees it locked")
	h.app = null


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


func test_bot_keeps_a_damage_hand_with_a_target_unchanged() -> void:
	var w: Dictionary = _utility_battle()
	var b: Battle = w["b"]
	var u: Unit = w["u"]
	u.hero.hand.slots[0] = BF.strike()
	for i: int in 6:
		var n: Vector2i = u.hex + HexCoord.DIRECTIONS[i]
		if b.board.is_free(u, n):
			b.spawn_monster(BF.enemy(40), n)
			break
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	assert_true(bot._damage_has_target(b, u), "the strike can reach the monster beside her")
	BF.advance_to(b, bot.stall_ticks + 2)
	var chosen: Array = bot._chosen_cards(b, u).map(func(c: BattleCommand) -> StringName: return c.card_id)
	var best: Array = bot._best_cards(b, u).map(func(c: BattleCommand) -> StringName: return c.card_id)
	assert_eq(best, chosen, "no forced cycle play while a damage card has a target")


# --- #164: the Affineur's wheel hand with the wheels out of reach ------------------

## An Affineur at (0, 0) with a Drowned-Citizen-like monster beside her, two
## wheels (the cap) out of reach of Bowl and Grater, and a hand of only wheel
## cards: the seed 2 stall.
func _wheel_battle() -> Dictionary:
	var rules: RulesData = load(RULES_PATH) as RulesData
	var classes: Array[ClassData] = [load("res://data/classes/affineur.tres") as ClassData]
	var b: Battle = BF.make(classes, 1, BF.arena(6), rules)
	var u: Unit = b.heroes()[0]
	var wheel: SummonData = load("res://data/summons/cheese_wheel.tres") as SummonData
	var w1: Unit = b.spawn_summon(u, wheel, Vector2i(-1, -3))
	var w2: Unit = b.spawn_summon(u, wheel, Vector2i(0, 4))
	var m: Unit = b.spawn_monster(BF.enemy(40), Vector2i(1, -1))
	var cards: Array[StringName] = [&"roll_out_a_wheel", &"turn_the_wheels", &"bowl", &"grater", &"bowl"]
	var hand: CardHand = u.hero.hand
	for i: int in hand.slots.size():
		hand.slots[i] = load("res://data/cards/%s.tres" % cards[i % cards.size()]) as CardData
		hand.keepsake_of[i] = null
	return {"b": b, "u": u, "wheels": [w1, w2], "m": m}


func test_turn_the_wheels_is_aimed_by_direction() -> void:
	var w: Dictionary = _wheel_battle()
	var b: Battle = w["b"]
	var u: Unit = w["u"]
	var slot: int = u.hero.hand.find_slot(&"turn_the_wheels")
	var t: CardTargeting = b.card_targeting(u, slot)
	assert_eq(t.pick, CardTargeting.Pick.DIRECTION, "the player picks the way the wheels roll")
	assert_eq(t.valid_hexes.size(), 6)
	var cmd: BattleCommand = b.play_command(u, slot, u.hex + HexCoord.DIRECTIONS[2])
	assert_eq(cmd.direction, 2)
	var wheel: Unit = (w["wheels"] as Array)[0]
	var from: Vector2i = wheel.hex
	BF.act(b, cmd)
	var rolled: bool = false
	for k: int in range(1, 4):
		rolled = rolled or wheel.hex == from + HexCoord.DIRECTIONS[2] * k
	assert_true(rolled, "the wheels roll the picked way: %s -> %s" % [from, wheel.hex])


func test_bot_cycles_a_wheel_hand_whose_wheels_are_out_of_reach() -> void:
	var w: Dictionary = _wheel_battle()
	var b: Battle = w["b"]
	var u: Unit = w["u"]
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	bot.decide(b)
	assert_true(bot._hand_has_damage(u), "Bowl and Grater are damage cards")
	assert_false(bot._damage_has_target(b, u), "but no wheel is in their reach")
	BF.advance_to(b, bot.stall_ticks + 2)
	var cmds: Array[BattleCommand] = bot._best_cards(b, u)
	assert_eq(cmds.size(), 1, "one card is played once the fight stalls")
	if cmds.size() == 1:
		assert_eq(b.check_command(cmds[0]), "", "a legal play")
		assert_eq(cmds[0].card_id, &"turn_the_wheels")
		assert_eq(cmds[0].direction, HexCoord.direction_between(u.hex, (w["m"] as Unit).hex), "the wheels roll towards the monster")
		var hex: Vector2i = FightAutoplay._pick_hex(b, u, cmds[0])
		var slot: int = u.hero.hand.find_slot(&"turn_the_wheels")
		assert_eq(b.play_command(u, slot, hex).direction, cmds[0].direction, "the screen can enter the same direction")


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


# --- Item 6: the Lockkeeper never shares a hex after a swim ------------------------

## Hero in the canal at (0, 0); the canal bends from (1, 0) to (2, -1), so the
## Canal-born unit at (1, 0) is shouldered 1 aside, onto the swim's end hex.
func test_lock_swim_never_lands_on_a_unit_it_shouldered() -> void:
	var c: ClassData = load("res://data/classes/lockkeeper.tres") as ClassData
	var b: Battle = BF.make([c] as Array[ClassData], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	u.hero.tray.clear()
	for h: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, -1)]:
		b.board.set_cell(h, Board.Cell.CANAL)
	var eel: Unit = b.spawn_monster(BF.enemy(30, null, 0, true), Vector2i(1, 0))
	# A unit beyond the end hex stops the second shoulder, as in the
	# Old Gloam fight that soft-locked.
	b.spawn_monster(BF.enemy(30), Vector2i(3, -2))
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(2, -1)))
	assert_eq(eel.hex, Vector2i(2, -1), "the eel was shouldered onto the end hex")
	assert_ne(u.hex, eel.hex, "the hero does not share its hex")
	assert_eq(u.hex, Vector2i(1, 0), "she stops at the last free hex of the swim")
	assert_eq(b.board.unit_at(u.hex), u)
	assert_eq(b.board.unit_at(eel.hex), eel)


# --- Items 6 and 7: High Water and Carry the Flame reach the core -----------------

func _deck_card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


## One test hero at (0, 0) holding `card` in slot 0, a canal column at q = 2.
func _hand_battle(card: CardData) -> Battle:
	var a: ArenaData = BF.arena(6)
	var canal: Array[Vector2i] = []
	for r: int in range(-4, 5):
		canal.append(Vector2i(2, r))
	a.canal = canal
	var held: Array[CardData] = [card]
	var classes: Array[ClassData] = [BF.hero_class(held)]
	var b: Battle = BF.make(classes, 1, a)
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 6))
	BF.advance_to(b, 1)
	return b


func test_high_water_is_aimed_at_a_hex_beside_the_canal() -> void:
	var b: Battle = _hand_battle(_deck_card("high_water"))
	var u: Unit = b.heroes()[0]
	var slot: int = u.hero.hand.find_slot(&"high_water")
	var t: CardTargeting = b.card_targeting(u, slot)
	assert_eq(t.pick, CardTargeting.Pick.HEX, "a hex to click, not a play on her own hex")
	assert_false(t.valid_hexes.is_empty())
	for h: Vector2i in t.valid_hexes:
		assert_false(b.board.flood_hexes(h, 1).is_empty(), "%s is beside the canal" % h)
	assert_false(t.valid_hexes.has(Vector2i(0, 0)), "her own street hex is not beside the canal")
	var p: AimPreview = b.aim_preview(u, slot, Vector2i(1, 0))
	assert_true(p.aimed)
	assert_eq(p.reason, "")
	assert_eq(p.hit_hexes.size(), 3, "the preview shows the 3 hexes that flood")
	BF.act(b, b.play_command(u, slot, Vector2i(1, 0)))
	assert_true(b.board.is_water(Vector2i(1, 0)), "the clicked hex floods")


func test_bot_floods_a_monster_and_the_screen_can_enter_it() -> void:
	var b: Battle = _hand_battle(_deck_card("high_water"))
	var u: Unit = b.heroes()[0]
	b.spawn_monster(BF.enemy(20), Vector2i(1, 1))
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var plan: Array = bot._plan(b, u, _deck_card("high_water"))
	assert_false(plan.is_empty(), "High Water has a plan with a monster beside the canal")
	var cmd: BattleCommand = plan[1]
	var hex: Vector2i = FightAutoplay._pick_hex(b, u, cmd)
	var slot: int = u.hero.hand.find_slot(&"high_water")
	assert_true(b.card_targeting(u, slot).valid_hexes.has(hex), "the bot's hex is one a player can click")
	assert_eq(b.check_command(b.play_command(u, slot, hex)), "")


func test_bot_carries_the_flame_and_clicks_the_hex_not_the_lamp() -> void:
	var card: CardData = _deck_card("carry_the_flame")
	var b: Battle = _hand_battle(card)
	var u: Unit = b.heroes()[0]
	var lamp: Unit = b.spawn_summon(u, load("res://data/summons/lamp.tres") as SummonData, Vector2i(-1, 0))
	b.spawn_monster(BF.enemy(20), Vector2i(-3, 1))
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var plan: Array = bot._plan(b, u, card)
	assert_false(plan.is_empty(), "Carry the Flame has a plan with a monster in reach")
	var cmd: BattleCommand = plan[1]
	assert_eq(cmd.target_id, lamp.id, "the plan names the lamp it lifts")
	var hex: Vector2i = FightAutoplay._pick_hex(b, u, cmd)
	assert_eq(hex, cmd.target_hex, "the screen clicks the landing hex, not the lamp")
	var slot: int = u.hero.hand.find_slot(&"carry_the_flame")
	BF.act(b, b.play_command(u, slot, hex))
	assert_eq(lamp.hex, cmd.target_hex, "the lamp is planted where the bot aimed")


func test_stalled_bot_walks_towards_a_wheel_its_grater_needs() -> void:
	var w: Dictionary = _wheel_battle()
	var b: Battle = w["b"]
	var u: Unit = w["u"]
	var hand: CardHand = u.hero.hand
	for i: int in hand.slots.size():
		hand.slots[i] = load("res://data/cards/%s.tres" % ("grater" if i % 2 == 0 else "roll_out_a_wheel")) as CardData
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	bot.decide(b)
	BF.advance_to(b, bot.stall_ticks + 2)
	assert_eq(bot._best_cards(b, u), [] as Array[BattleCommand], "Grater has no wheel within 3 and the wheel cap is reached")
	var near: int = 1000
	for wheel: Unit in w["wheels"]:
		near = mini(near, HexCoord.distance_v(u.hex, wheel.hex))
	u.hero.group(&"move").reset(b.tick)
	var moves: Array = bot.decide(b).filter(func(c: BattleCommand) -> bool: return c.type == BattleCommand.Type.MOVE)
	assert_eq(moves.size(), 1, "the stalled hero moves")
	if moves.size() == 1:
		var to: Vector2i = (moves[0] as BattleCommand).target_hex
		var after: int = 1000
		for wheel: Unit in w["wheels"]:
			after = mini(after, HexCoord.distance_v(to, wheel.hex))
		assert_lt(after, near, "towards the nearest wheel")
		assert_eq(b.check_command(moves[0]), "")
