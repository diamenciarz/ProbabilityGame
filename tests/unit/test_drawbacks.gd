extends GutTest
## Drawback keywords (core rules 5.8): every drawback in the docs is card
## data, each keyword does what the rules say, and Battle.aim_preview()
## reports what each would cost without changing the fight.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const RULES_DOC: String = "res://docs/rules/core-rules.md"

const KINDS: Dictionary[String, DrawbackData.Kind] = {
	"Enrage": DrawbackData.Kind.ENRAGE, "Recoil": DrawbackData.Kind.RECOIL,
	"Corruption": DrawbackData.Kind.CORRUPTION, "Backfire": DrawbackData.Kind.BACKFIRE,
}

func _drawback(kind: DrawbackData.Kind, amount: int = 1) -> DrawbackData:
	var d: DrawbackData = DrawbackData.new()
	d.kind = kind
	d.amount = amount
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
		assert_string_contains(c.description, word, "%s: drawback in the card text" % card_name)
		checked += 1
	assert_gte(checked, 4, "drawback cards checked")


# --- Keywords ------------------------------------------------------------------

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


func test_preview_recoil_and_corruption() -> void:
	var card: CardData = BF.card(&"selfish", CardData.Group.RITES, 5.0, CardData.Target.SELF, 0, [])
	_with(card, [_drawback(DrawbackData.Kind.RECOIL, 2)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var p: AimPreview = b.aim_preview(u, 0, u.hex)
	assert_true(p.aimed, "a self card needs no aim")
	assert_false(p.cost_of(DrawbackData.Kind.RECOIL).free)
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
	var card: CardData = _with(BF.strike(&"poke", 1, 3.0, 1), [_drawback(DrawbackData.Kind.ENRAGE, 2)])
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
		_line(&"sluice", [_drawback(DrawbackData.Kind.RECOIL, 1), _drawback(DrawbackData.Kind.CORRUPTION, 2)]),
		_with(BF.strike(&"poke", 2, 3.0, 2), [_drawback(DrawbackData.Kind.ENRAGE, 3), _drawback(DrawbackData.Kind.RECOIL, 2)]),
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
	var e: CodexEntry = index.get_entry("card/binding_contract")
	assert_not_null(e)
	var found: bool = false
	for line: String in e.rules:
		if line.begins_with("Drawback: Recoil 2."):
			found = true
	assert_true(found, "Recoil line in the Codex")
	for kind: int in DrawbackData.Kind.size():
		assert_ne(CodexIndex.drawback_text(_drawback(kind as DrawbackData.Kind, 2)), "", "text for every keyword")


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


## A Target.HEX card that neither marks a patch nor floods (High Water
## without its flood) is not listed in card_targeting, so its area is
## empty. The preview must still be an AimPreview with nothing in it, and
## the batch bot must not read drawbacks off nil.
func test_aim_preview_on_an_empty_area_is_an_empty_preview() -> void:
	var card: CardData = (load("res://data/cards/high_water.tres") as CardData).duplicate() as CardData
	card.effects = [] as Array[EffectData]
	card.drawbacks = [_drawback(DrawbackData.Kind.RECOIL, 1)] as Array[DrawbackData]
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
