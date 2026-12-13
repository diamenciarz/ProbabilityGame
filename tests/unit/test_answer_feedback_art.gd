extends GutTest
## Answer feedback (art guide, "Answer feedback"): the brass +1 pop, the bell
## chime and the eligible-card glow resolve through AssetLookup, fall back to
## shapes when a file is missing, and follow ANSWER_TRIGGERED and
## Battle.answer_eligible without touching the simulation.

const BF: GDScript = preload("res://tests/helpers/battle_fixture.gd")
const FLOWER: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]

var feel: GameFeel
var layer: Node2D


func before_each() -> void:
	feel = GameFeel.new()
	feel.muted = true
	feel.clock_ms = 10000
	feel.hero_id = 0
	add_child_autofree(feel)
	layer = Node2D.new()
	add_child_autofree(layer)
	feel._world_layer = layer


func after_each() -> void:
	AssetLookup.enabled = true


func _answer_event(actor: int = 0, hex: Vector2i = Vector2i(2, -1)) -> BattleEvent:
	var e: BattleEvent = BattleEvent.new()
	e.type = BattleEvent.Type.ANSWER_TRIGGERED
	e.actor = actor
	e.hex = hex
	e.amount = 1
	e.key = &"strike"
	return e


# --- Paths and files -----------------------------------------------------------

func test_paths_are_the_agreed_names() -> void:
	assert_eq(AssetLookup.ANSWER_PLUS_ONE, "res://assets/vfx/feel/answer_plus_one.png")
	assert_eq(AssetLookup.ANSWER_GLOW, "res://assets/ui/hud/answer_glow_edge.png")
	assert_eq(AssetLookup.ANSWER_CHIME, "feel/answer_chime")
	assert_eq(AssetLookup.SFX % AssetLookup.ANSWER_CHIME, "res://assets/sfx/feel/answer_chime.wav")


func test_every_answer_file_resolves() -> void:
	for path: String in [AssetLookup.ANSWER_PLUS_ONE, AssetLookup.ANSWER_GLOW, AssetLookup.SFX % AssetLookup.ANSWER_CHIME]:
		assert_true(ResourceLoader.exists(path), "%s exists" % path)
	assert_not_null(AssetLookup.answer_plus_one())
	assert_not_null(AssetLookup.answer_glow())
	assert_not_null(AssetLookup.sfx(AssetLookup.ANSWER_CHIME))


func test_images_are_2x_pngs_with_alpha() -> void:
	var pop: Texture2D = AssetLookup.answer_plus_one()
	assert_eq(pop.get_size(), Vector2(320, 224), "the pop is 2x: 160 x 112 on screen at 0.5")
	var glow: Texture2D = AssetLookup.answer_glow()
	assert_eq(glow.get_size(), Vector2(300, 400), "the glow is 2x of a 150 x 200 card")
	var img: Image = glow.get_image()
	assert_eq(img.get_pixel(150, 200).a, 0.0, "the card's middle stays clear")
	assert_gt(img.get_pixel(150, 4).a, 0.5, "the edge is lit")
	var p: Image = pop.get_image()
	assert_eq(p.get_pixel(0, 0).a, 0.0, "the pop corner is transparent")


func test_chime_is_short_and_not_the_toll_or_a_dice_sound() -> void:
	var chime: AudioStreamWAV = AssetLookup.sfx(AssetLookup.ANSWER_CHIME) as AudioStreamWAV
	assert_not_null(chime)
	assert_lt(chime.get_length(), 0.4, "under 0.4 s")
	assert_gt(chime.get_length(), 0.15, "long enough to ring")
	for other: String in ["bell_toll", "dice_tumble", "dice_land", "dice_roll", "dice/brass_land_1", "volley_x2", "feel/answer_stamp"]:
		var s: AudioStreamWAV = AssetLookup.sfx(other) as AudioStreamWAV
		assert_not_null(s, other)
		assert_ne(s.data, chime.data, "%s is a different sound" % other)
		assert_ne(AssetLookup.SFX % other, AssetLookup.SFX % AssetLookup.ANSWER_CHIME)


func test_missing_files_give_null() -> void:
	AssetLookup.enabled = false
	assert_null(AssetLookup.answer_plus_one())
	assert_null(AssetLookup.answer_glow())
	assert_null(AssetLookup.sfx(AssetLookup.ANSWER_CHIME))


# --- The +1 pop ----------------------------------------------------------------

func test_answer_triggered_pops_on_the_hit_hex_and_rings_the_chime() -> void:
	feel.on_event(_answer_event())
	assert_eq(layer.get_child_count(), 1)
	var pop: Node2D = layer.get_child(0) as Node2D
	assert_eq(pop.name, &"AnswerPlusOne")
	var want: Vector2 = HexCoord.from_vector(Vector2i(2, -1)).to_pixel() + GameFeel.PLUS_ONE_OFFSET
	assert_eq(pop.position, want, "on the hit hex")
	var sprite: Sprite2D = pop.get_node("Sprite") as Sprite2D
	assert_eq(sprite.texture, AssetLookup.answer_plus_one())
	assert_eq(sprite.scale, Vector2(0.5, 0.5), "2x art drawn at 0.5")
	assert_eq(pop.scale, Vector2(0.4, 0.4), "starts small, then punches up")
	var played: Array[String] = []
	for s: Dictionary in feel.sounds:
		played.append(s["file"])
	assert_eq(played, ["feel/answer_chime"], "one chime")


func test_pop_lives_about_half_a_second_and_frees_itself() -> void:
	feel.answer_plus_one(Vector2i.ZERO)
	var pop: Node2D = layer.get_child(0) as Node2D
	await wait_seconds(0.3)
	assert_true(is_instance_valid(pop), "still showing at 0.3 s")
	assert_gt(pop.scale.x, 0.9, "punched up by now")
	await wait_seconds(0.4)
	assert_false(is_instance_valid(pop), "gone after about 0.5 s")
	assert_eq(GameFeel.PLUS_ONE_LIFE_S, 0.5)


func test_other_players_pop_is_smaller_and_softer() -> void:
	feel.on_event(_answer_event(1))
	var pop: Node2D = layer.get_child(0) as Node2D
	assert_almost_eq(pop.scale.x, 0.4 * feel.tuning.others_scale, 0.001)
	assert_almost_eq((pop.get_node("Sprite") as Sprite2D).modulate.a, feel.tuning.others_opacity, 0.001)
	assert_eq(feel.sounds[0]["layer"], 4, "their chime plays on the Party layer")


func test_reduced_motion_holds_the_size_still() -> void:
	feel.reduced_motion = true
	var pop: Node2D = feel.answer_plus_one(Vector2i.ZERO)
	assert_eq(pop.scale, Vector2.ONE, "no punch")


func test_pop_falls_back_to_a_label() -> void:
	AssetLookup.enabled = false
	feel.on_event(_answer_event())
	var pop: Node2D = layer.get_child(0) as Node2D
	assert_null(pop.get_node_or_null("Sprite"))
	var l: Label = pop.get_node("Fallback") as Label
	assert_eq(l.text, "+1")
	assert_eq(l.label_settings.outline_color, FightPalette.INK, "keyline stays on any telegraph colour")
	assert_eq(feel.sounds.size(), 1, "the chime request still goes through; a missing file is silent")


func test_without_a_board_the_event_only_plays_the_sound() -> void:
	feel._world_layer = null
	feel.on_event(_answer_event())
	assert_eq(layer.get_child_count(), 0)
	assert_eq(feel.sounds.size(), 1)


# --- The eligible-card glow ----------------------------------------------------

func _dread() -> IntentData:
	var i: IntentData = BF.intent(FLOWER, 1, IntentData.Speed.SLOW, IntentData.Anchor.MARKED, 3)
	i.id = &"test_dread"
	i.dread = true
	i.centre_on_hero = true
	return i


## A hud over a fight whose hero holds a strike and whose Dread flower covers
## hex (1, 0), where a monster stands.
func _hud() -> Array:
	var card: CardData = BF.strike(&"strike", 4, 3.0, 3)
	var rules: RulesData = BF.rules()
	rules.answer_main_bonus = 1
	var keeps: Array[CardData] = [card]
	var classes: Array[ClassData] = [BF.hero_class(keeps)]
	var b: Battle = BF.make(classes, 1, BF.arena(6), rules)
	b.spawn_monster(BF.enemy(40, _dread()), Vector2i(0, 2))
	b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	BF.advance_to(b, 1)
	var host: Control = Control.new()
	host.size = Vector2(1920, 1080)
	add_child_autofree(host)
	var hud: FightHud = FightHud.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(hud)
	hud.build(b, b.heroes()[0], CodexIndex.new())
	var session: FightSession = FightSession.new()
	session.battle = b
	session.hero_id = b.heroes()[0].id
	return [hud, b, session, card]


func _slot_of(hud: FightHud, card: CardData) -> SlotView:
	for sv: SlotView in hud.slots:
		if sv.card != null and sv.card.id == card.id:
			return sv
	return null


func test_glow_follows_answer_eligible_cooldown_and_telegraph() -> void:
	UiInput.setup()
	var built: Array = _hud()
	var hud: FightHud = built[0]
	var b: Battle = built[1]
	var session: FightSession = built[2]
	var card: CardData = built[3]
	hud.update_from(session, -1, false, -1, 0.0)
	var sv: SlotView = _slot_of(hud, card)
	assert_not_null(sv, "the strike is in hand")
	assert_true(b.answer_eligible(b.heroes()[0], card), "the query says yes")
	assert_true(sv.answer_glow, "a ready, eligible card glows")
	assert_true(sv.is_processing(), "and pulses")
	# The card goes on cooldown: the query still says yes, the glow stops.
	var slot: int = hud.slots.find(sv)
	b.heroes()[0].hero.hand.clocks[slot].remaining = 5 * GroupState.SCALE
	hud.update_from(session, -1, false, -1, 0.0)
	assert_true(b.answer_eligible(b.heroes()[0], card), "cooldown does not change the query")
	assert_false(sv.answer_glow, "locked cards do not glow")
	assert_false(sv.is_processing(), "and stop pulsing")
	b.heroes()[0].hero.hand.clocks[slot].remaining = 0
	hud.update_from(session, -1, false, -1, 0.0)
	assert_true(sv.answer_glow, "ready again")
	# The telegraph ends.
	b.intents.clear()
	hud.update_from(session, -1, false, -1, 0.0)
	assert_false(sv.answer_glow, "no telegraph, no glow")


func test_updating_the_hud_does_not_change_the_fight() -> void:
	UiInput.setup()
	var built: Array = _hud()
	var b: Battle = built[1]
	var before: String = BattleStateHash.of(b)
	var events: int = b.events.size()
	var hud: FightHud = built[0]
	hud.update_from(built[2], -1, false, -1, 0.0)
	assert_eq(BattleStateHash.of(b), before)
	assert_eq(b.events.size(), events)


func test_glow_alpha_is_faint_and_pulses() -> void:
	var sv: SlotView = SlotView.new()
	add_child_autofree(sv)
	sv.set_answer_glow(true)
	assert_almost_eq(sv.glow_alpha(), SlotView.GLOW_ALPHA_MIN, 0.001, "starts at the dim end")
	sv._glow_t = SlotView.GLOW_PERIOD_S / 2.0
	assert_almost_eq(sv.glow_alpha(), SlotView.GLOW_ALPHA_MAX, 0.001, "half a period later it is at the bright end")
	assert_lt(SlotView.GLOW_ALPHA_MAX, 0.7, "faint")
	sv.set_glow_pulse(false)
	assert_false(sv.is_processing(), "reduced motion: no pulse")
	assert_almost_eq(sv.glow_alpha(), (SlotView.GLOW_ALPHA_MIN + SlotView.GLOW_ALPHA_MAX) / 2.0, 0.001)
	sv.set_answer_glow(false)
	assert_false(sv.answer_glow)


func test_reduced_motion_setting_reaches_the_hud() -> void:
	var host: Control = Control.new()
	add_child_autofree(host)
	var hud: FightHud = FightHud.new()
	host.add_child(hud)
	feel.hud = hud
	var settings: GameSettings = GameSettings.new()
	settings.set_value("accessibility", "reduced_motion", true)
	feel.configure(settings)
	assert_false(hud.glow_pulse)


func test_glow_draws_with_and_without_its_art() -> void:
	var sv: SlotView = SlotView.new()
	sv.size = Vector2(150, 200)
	add_child_autofree(sv)
	sv.card = BF.strike()
	sv.set_answer_glow(true)
	await get_tree().process_frame
	AssetLookup.enabled = false
	sv.queue_redraw()
	await get_tree().process_frame
	assert_true(sv.answer_glow, "the brass outline fallback drew without errors")
