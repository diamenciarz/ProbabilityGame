extends GutTest
## Drawback keywords (core rules 5.8): every drawback in the docs is card
## data, each keyword does what the rules say, and Battle.aim_preview()
## reports what each would cost without changing the fight.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const RULES_DOC: String = "res://docs/rules/core-rules.md"

const KINDS: Dictionary[String, DrawbackData.Kind] = {
	"Spoil": DrawbackData.Kind.SPOIL, "Jam": DrawbackData.Kind.JAM, "Enrage": DrawbackData.Kind.ENRAGE,
	"Recoil": DrawbackData.Kind.RECOIL, "Exhaust": DrawbackData.Kind.EXHAUST,
	"Corruption": DrawbackData.Kind.CORRUPTION, "Kick": DrawbackData.Kind.KICK,
}

## Exhaust cards: the die core rules 16.4 names. DrawbackData picks it by its
## index in the class group, so the test reads the die id there.
const EXHAUST_DIE: Dictionary = {
	"High Water": "copper",
	"Change-Ringing": "clockwork",
	"Aged Rind": "copper",
	"Policy": "moon",
}


func _drawback(kind: DrawbackData.Kind, amount: int = 1, die_index: int = 0) -> DrawbackData:
	var d: DrawbackData = DrawbackData.new()
	d.kind = kind
	d.amount = amount
	d.die_index = die_index
	return d


## The class whose deck or keepsakes hold `card`.
func _class_of(card: CardData) -> ClassData:
	for f: String in DirAccess.get_files_at("res://data/classes"):
		if not f.ends_with(".tres"):
			continue
		var c: ClassData = load("res://data/classes/" + f) as ClassData
		for k: CardData in c.deck + c.keepsakes:
			if k != null and k.id == card.id:
				return c
	return null


func _with(card: CardData, list: Array[DrawbackData]) -> CardData:
	card.drawbacks = list
	return card


## A line card: 1 damage to every unit in a line of 3.
func _line(id: StringName, list: Array[DrawbackData]) -> CardData:
	var c: CardData = BF.card(id, CardData.Group.ARTS, 4.0, CardData.Target.LINE, 0, [BF.effect(EffectData.Kind.DAMAGE, 1)])
	c.area = 3
	return _with(c, list)


## One hero at (0, 0) holding `cards` as keepsakes, at tick 1.
func _battle(cards: Array[CardData], allies: int = 0) -> Battle:
	var classes: Array[ClassData] = [BF.hero_class(cards)]
	for i: int in allies:
		classes.append(BF.hero_class())
	var b: Battle = BF.make(classes, 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func _dir(d: int) -> Vector2i:
	return HexCoord.DIRECTIONS[d]


# --- Docs and data -------------------------------------------------------------

## Card name -> drawback text, from the signature card table (core rules 16.3).
func _doc_drawbacks() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	var in_table: bool = false
	for line: String in FileAccess.get_file_as_string(RULES_DOC).split("\n"):
		if line.begins_with("| Class | Card |") and line.contains("| Drawback |"):
			in_table = true
			continue
		if not in_table:
			continue
		if not line.begins_with("|"):
			break
		var cols: PackedStringArray = line.split("|")
		if cols.size() < 9 or cols[2].strip_edges().begins_with("---"):
			continue
		out[cols[2].strip_edges()] = cols[8].strip_edges()
	return out


func _card_named(display_name: String) -> CardData:
	for f: String in DirAccess.get_files_at("res://data/cards"):
		if not f.ends_with(".tres"):
			continue
		var c: CardData = load("res://data/cards/" + f) as CardData
		if c != null and c.display_name == display_name:
			return c
	return null


func test_every_drawback_in_the_docs_is_card_data() -> void:
	var docs: Dictionary[String, String] = _doc_drawbacks()
	assert_gt(docs.size(), 25, "signature card table found")
	var checked: int = 0
	for card_name: String in docs:
		var text: String = docs[card_name]
		var c: CardData = _card_named(card_name)
		assert_not_null(c, card_name)
		if c == null:
			continue
		if text == "none":
			assert_eq(c.drawbacks.size(), 0, "%s has no drawback" % card_name)
			continue
		if text.begins_with("tails:"):
			# Double or Nothing: Recoil only on tails, part of its coin effect.
			assert_eq(c.effects[0].kind, EffectData.Kind.DOUBLE_OR_NOTHING, card_name)
			assert_eq(c.effects[0].value, int(text.get_slice(" ", 2)), "%s tails Recoil" % card_name)
			continue
		var word: String = text.get_slice(" ", 0)
		assert_true(KINDS.has(word), "%s: known keyword %s" % [card_name, word])
		assert_eq(c.drawbacks.size(), 1, "%s: one drawback" % card_name)
		if c.drawbacks.is_empty() or not KINDS.has(word):
			continue
		var d: DrawbackData = c.drawbacks[0]
		assert_eq(d.kind, KINDS[word], "%s: %s" % [card_name, word])
		var amount: String = text.get_slice(" ", 1).trim_prefix("+")
		if amount.is_valid_int():
			assert_eq(d.amount, int(amount), "%s: amount" % card_name)
		elif word == "Enrage":
			assert_eq(d.amount, 3, "%s: Enrage is +3 (core rules 16.1)" % card_name)
		if word == "Exhaust":
			var die: String = text.get_slice("(", 1).trim_prefix("a ").trim_prefix("the ").get_slice(" ", 0).to_lower()
			assert_true(EXHAUST_DIE.has(card_name), "%s: Exhaust card listed" % card_name)
			if EXHAUST_DIE.has(card_name):
				assert_eq(die, EXHAUST_DIE[card_name], "%s: Exhaust die named in the doc" % card_name)
				var owner: ClassData = _class_of(c)
				assert_not_null(owner, "%s: owned by a class" % card_name)
				if owner != null:
					var dice: Array[DiceData] = owner.class_dice.dice
					assert_lt(d.die_index, dice.size(), "%s: Exhaust die index" % card_name)
					if d.die_index < dice.size():
						assert_eq(String(dice[d.die_index].id), die, "%s: Exhaust die in the data" % card_name)
		assert_string_contains(c.description, word, "%s: drawback in the card text" % card_name)
		checked += 1
	assert_gt(checked, 15, "drawback cards checked")


# --- Keywords ------------------------------------------------------------------

func test_kick_pushes_the_player_away_after_the_card_resolves() -> void:
	var card: CardData = _line(&"sluice", [_drawback(DrawbackData.Kind.KICK, 1)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), _dir(0) * 2)
	BF.act(b, BattleCommand.play(0, u.id, &"sluice", -1, Vector2i.ZERO, 0))
	assert_eq(m.hp, 29, "the card resolved")
	assert_eq(u.hex, _dir(3), "kicked 1 hex straight back from the line")
	assert_not_null(BF.last_of(b, BattleEvent.Type.KICKED))


func test_kick_into_a_unit_bumps() -> void:
	var card: CardData = _with(BF.strike(&"shove", 2, 3.0, 1), [_drawback(DrawbackData.Kind.KICK, 1)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), _dir(0))
	var behind: Unit = b.spawn_monster(BF.enemy(30), _dir(3))
	var p: AimPreview = b.aim_preview(u, 0, m.hex)
	var kick: AimPreview.DrawbackCost = p.cost_of(DrawbackData.Kind.KICK)
	assert_true(kick.kick_danger, "the preview warns of the Bump")
	assert_false(kick.free)
	BF.act(b, BattleCommand.play(0, u.id, &"shove", m.id))
	assert_eq(u.hex, Vector2i.ZERO, "blocked")
	assert_eq(u.hp, u.max_hp - b.rules.bump_damage_per_hex, "Bump damage")
	assert_eq(behind.hp, 30 - b.rules.bump_damage_per_hex)


func test_recoil_lands_after_the_card_so_its_ward_absorbs_it() -> void:
	var card: CardData = BF.card(&"brace_up", CardData.Group.ARTS, 3.0, CardData.Target.SELF, 0, [BF.effect(EffectData.Kind.WARD, 2)])
	card.effects[0].on_self = true
	_with(card, [_drawback(DrawbackData.Kind.RECOIL, 2)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"brace_up"))
	assert_eq(u.hp, u.max_hp, "Ward from the card takes the Recoil")
	assert_eq(u.ward, 0)


func test_enrage_adds_to_the_next_intent() -> void:
	var card: CardData = _with(BF.strike(&"poke", 1, 3.0, 1), [_drawback(DrawbackData.Kind.ENRAGE, 3)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), _dir(0))
	BF.act(b, BattleCommand.play(0, u.id, &"poke", m.id))
	assert_eq(m.enrage, 3)


# --- Preview -------------------------------------------------------------------

func test_preview_enrage_knows_if_the_target_survives() -> void:
	var card: CardData = _with(BF.strike(&"poke", 2, 3.0, 1), [_drawback(DrawbackData.Kind.ENRAGE, 3)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var weak: Unit = b.spawn_monster(BF.enemy(2), _dir(0))
	var tough: Unit = b.spawn_monster(BF.enemy(30), _dir(1))
	var dies: AimPreview.DrawbackCost = b.aim_preview(u, 0, weak.hex).cost_of(DrawbackData.Kind.ENRAGE)
	assert_true(dies.free, "the target dies: costs nothing")
	var lives: AimPreview.DrawbackCost = b.aim_preview(u, 0, tough.hex).cost_of(DrawbackData.Kind.ENRAGE)
	assert_false(lives.free)
	assert_eq(lives.enraged_survivors, [tough.hex] as Array[Vector2i])
	assert_string_contains(lives.text, "+3")


func test_preview_jam_names_the_slot_and_is_free_if_already_locked() -> void:
	var card: CardData = _with(BF.strike(&"poke", 1), [_drawback(DrawbackData.Kind.JAM, 2)])
	var b: Battle = _battle([card, BF.strike(&"other")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), _dir(0))
	var jam: AimPreview.DrawbackCost = b.aim_preview(u, 0, m.hex).cost_of(DrawbackData.Kind.JAM)
	assert_eq(jam.jam_slot, 1)
	assert_eq(jam.jam_seconds, 2.0)
	assert_false(jam.free, "slot 2 is ready, so the Jam costs it 2 s")
	u.hero.hand.clocks[1].start(b.rules.seconds_to_ticks(3.0), b.tick)
	assert_true(b.aim_preview(u, 0, m.hex).cost_of(DrawbackData.Kind.JAM).free, "slot 2 is locked longer anyway")


func test_preview_spoil_lists_the_oldest_faces_left_after_sockets() -> void:
	var card: CardData = _with(BF.strike(&"poke", 1), [_drawback(DrawbackData.Kind.SPOIL, 1)])
	var force: SocketData = SocketData.new()
	force.kind = SocketData.Kind.FORCE
	force.damage_per_force = 2
	card.sockets = [force]
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), _dir(0))
	assert_true(b.aim_preview(u, 0, m.hex).cost_of(DrawbackData.Kind.SPOIL).free, "empty Tray: nothing to lose")
	var ward: Face = BF.face(b, u, "ward_1")
	var three: Face = BF.face(b, u, "force_3")
	var sp: AimPreview.DrawbackCost = b.aim_preview(u, 0, m.hex).cost_of(DrawbackData.Kind.SPOIL)
	assert_eq(sp.spoil_faces, [ward.uid] as Array[int], "the socket takes the 3, Spoil the oldest left")
	assert_false(sp.free)
	ward.expires_tick = b.tick + 10
	assert_true(b.aim_preview(u, 0, m.hex).cost_of(DrawbackData.Kind.SPOIL).free, "about to expire anyway")
	BF.act(b, BattleCommand.play(0, u.id, &"poke", m.id))
	assert_null(u.hero.find_face(ward.uid), "the previewed face was the one spoiled")
	assert_null(u.hero.find_face(three.uid), "socketed")


func test_preview_recoil_exhaust_and_corruption() -> void:
	var card: CardData = BF.card(&"selfish", CardData.Group.RITES, 5.0, CardData.Target.SELF, 0, [])
	_with(card, [_drawback(DrawbackData.Kind.RECOIL, 2), _drawback(DrawbackData.Kind.EXHAUST, 1, 0)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var p: AimPreview = b.aim_preview(u, 0, u.hex)
	assert_true(p.aimed, "a self card needs no aim")
	assert_false(p.cost_of(DrawbackData.Kind.RECOIL).free)
	assert_false(p.cost_of(DrawbackData.Kind.EXHAUST).free, "Exhaust always costs")
	assert_string_contains(p.cost_of(DrawbackData.Kind.EXHAUST).text, "sits out the next class roll")
	u.ward = 2
	assert_true(b.aim_preview(u, 0, u.hex).cost_of(DrawbackData.Kind.RECOIL).free, "Ward up takes it")
	var hd: ClassData = load(FightRunner.CLASS_DIR.path_join("the_half_drowned.tres")) as ClassData
	var c2: CardData = BF.card(&"sink", CardData.Group.RITES, 5.0, CardData.Target.SELF, 0, [])
	_with(c2, [_drawback(DrawbackData.Kind.CORRUPTION, 2)])
	var cls: ClassData = BF.hero_class([c2])
	cls.gauge = hd.gauge
	var b2: Battle = BF.make([cls], 1, BF.arena(6))
	b2.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b2, 1)
	var h: Unit = b2.heroes()[0]
	assert_true(b2.aim_preview(h, 0, h.hex).cost_of(DrawbackData.Kind.CORRUPTION).free, "a low gauge absorbs it")
	h.hero.gauge = hd.gauge.max_value - 2
	assert_false(b2.aim_preview(h, 0, h.hex).cost_of(DrawbackData.Kind.CORRUPTION).free, "it would fill the gauge")


func test_preview_kick_path_and_telegraph() -> void:
	var card: CardData = _line(&"sluice", [_drawback(DrawbackData.Kind.KICK, 1)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), _dir(0) * 2)
	var none: AimPreview = b.aim_preview(u, 0, u.hex)
	assert_false(none.aimed, "no direction picked yet")
	assert_eq(none.cost_of(DrawbackData.Kind.KICK).kick_path.size(), 0)
	var p: AimPreview = b.aim_preview(u, 0, _dir(0))
	assert_eq(p.hit_hexes, [_dir(0), _dir(0) * 2, _dir(0) * 3] as Array[Vector2i])
	var kick: AimPreview.DrawbackCost = p.cost_of(DrawbackData.Kind.KICK)
	assert_eq(kick.kick_path, [_dir(3)] as Array[Vector2i])
	assert_true(kick.free, "clear behind")
	var marked: IntentData = BF.intent([], 4, IntentData.Speed.SLOW, IntentData.Anchor.MARKED)
	b._declare(m, marked, 0, [_dir(3)] as Array[Vector2i], false)
	kick = b.aim_preview(u, 0, _dir(0)).cost_of(DrawbackData.Kind.KICK)
	assert_true(kick.kick_danger, "the landing hex is in a telegraph")
	assert_false(kick.free)


func test_preview_marks_allies_the_card_would_hurt() -> void:
	var b: Battle = _battle([_line(&"wick", [])], 1)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, _dir(0))
	var p: AimPreview = b.aim_preview(u, 0, _dir(0))
	assert_eq(p.friendly_hexes, [_dir(0)] as Array[Vector2i], "the line hits the ally")
	assert_eq(b.aim_preview(u, 0, _dir(2)).friendly_hexes.size(), 0, "another direction misses")
	var safe: CardData = _line(&"safe", [])
	safe.effects[0].monsters_only = true
	var b2: Battle = _battle([safe], 1)
	b2.board.place(b2.heroes()[1], _dir(0))
	assert_eq(b2.aim_preview(b2.heroes()[0], 0, _dir(0)).friendly_hexes.size(), 0, "monsters-only damage spares allies")


func test_preview_reason_matches_check_command() -> void:
	var card: CardData = _with(BF.strike(&"poke", 1, 3.0, 1), [_drawback(DrawbackData.Kind.JAM, 2)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), _dir(0) * 3)
	var p: AimPreview = b.aim_preview(u, 0, m.hex)
	assert_eq(p.reason, b.check_command(b.play_command(u, 0, m.hex)))
	assert_eq(p.reason, "out of range")
	assert_false(p.aimed)
	assert_eq(p.drawbacks.size(), 1, "the drawback is still described")


func test_preview_changes_nothing() -> void:
	var cards: Array[CardData] = [
		_line(&"sluice", [_drawback(DrawbackData.Kind.KICK, 1), _drawback(DrawbackData.Kind.SPOIL, 2)]),
		_with(BF.strike(&"poke", 2, 3.0, 2), [_drawback(DrawbackData.Kind.ENRAGE, 3), _drawback(DrawbackData.Kind.JAM, 2)]),
	]
	var a: Battle = BF.make([BF.hero_class(cards)], 5, BF.arena(6))
	var c: Battle = BF.make([BF.hero_class(cards)], 5, BF.arena(6))
	for b: Battle in [a, c]:
		b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 2), 1), Vector2i(2, 0))
	for t: int in 300:
		var u: Unit = a.heroes()[0]
		for slot: int in 2:
			for h: Vector2i in a.board.hexes():
				if HexCoord.distance_v(u.hex, h) <= 2:
					a.aim_preview(u, slot, h)
		a.step()
		c.step()
	assert_eq(JSON.stringify(a.event_log()), JSON.stringify(c.event_log()), "same fight with or without previews")


func test_codex_card_entries_explain_their_drawbacks() -> void:
	var index: CodexIndex = CodexIndex.build(UnlockState.new())
	var e: CodexEntry = index.get_entry("card/open_the_sluice")
	assert_not_null(e)
	var found: bool = false
	for line: String in e.rules:
		if line.begins_with("Drawback: Kick 1."):
			found = true
	assert_true(found, "Kick line in the Codex")
	for kind: int in DrawbackData.Kind.size():
		assert_ne(CodexIndex.drawback_text(_drawback(kind as DrawbackData.Kind, 2, 0)), "", "text for every keyword")


func test_preview_shows_damage_guards_would_reflect() -> void:
	var b: Battle = _battle([BF.strike(&"poke", 2, 3.0, 2), BF.strike(&"smash", 5, 3.0, 2)])
	var u: Unit = b.heroes()[0]
	var parrier: Unit = b.spawn_monster(BF.enemy(30), _dir(0))
	var shelled: Unit = b.spawn_monster(BF.enemy(30), _dir(1))
	var riposte: GuardData = load("res://data/guards/riposte_unreached.tres") as GuardData
	b._raise_riposte(parrier, riposte)
	var barnacle: GuardData = load("res://data/guards/barnacle_3.tres") as GuardData
	shelled.shell_guard = barnacle
	shelled.shell = 3
	var p: AimPreview = b.aim_preview(u, 0, parrier.hex)
	assert_eq(p.guard_hexes, [parrier.hex] as Array[Vector2i], "Riposte parries the hit")
	assert_eq(p.reflected_damage, riposte.parry_damage)
	p = b.aim_preview(u, 0, shelled.hex)
	assert_eq(p.reflected_damage, barnacle.reflect_damage, "the shell absorbs 2 and reflects")
	assert_eq(b.aim_preview(u, 1, shelled.hex).reflected_damage, 0, "a 5 breaks the shell")
	var hp: int = u.hp
	BF.act(b, BattleCommand.play(0, u.id, &"poke", parrier.id))
	assert_eq(u.hp, hp - riposte.parry_damage, "the preview matched the parry")


## High Water (Target.HEX) is not listed in card_targeting, so its area is
## empty. The preview must still be an AimPreview with nothing in it, and
## the batch bot must not read drawbacks off nil.
func test_aim_preview_on_an_empty_area_is_an_empty_preview() -> void:
	var card: CardData = load("res://data/cards/high_water.tres") as CardData
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	assert_eq(b.card_targeting(u, 0).area.size(), 0, "the area is empty")
	var p: AimPreview = b.aim_preview(u, 0, Vector2i(1, 0))
	assert_not_null(p, "an empty area still returns a preview")
	assert_eq(p.hit_hexes.size(), 0, "no hits")
	assert_eq(p.friendly_hexes.size(), 0, "no allies hurt")
	assert_eq(p.guard_hexes.size(), 0, "no guards")
	assert_eq(p.drawbacks.size(), 0, "no drawbacks")
	var missing: AimPreview = b.aim_preview(u, -1, Vector2i.ZERO)
	assert_not_null(missing, "an invalid slot still returns a preview")
	assert_null(missing.card)
	assert_eq(missing.hit_hexes.size(), 0)
	assert_eq(missing.drawbacks.size(), 0)
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var cmd: BattleCommand = BattleCommand.play(b.tick, u.id, card.id, -1, Vector2i(1, 0))
	assert_false(bot._drawback_ok(b, u, card, cmd), "an empty preview is not a free drawback")
