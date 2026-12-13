extends GutTest
## The bag reveal and the 2 x 3 die grids (docs/ui/menus.md, art guide 24.7),
## the award and pool screens, and the fallback when the rarity art accessors
## return null or do not exist.

const BagFixture := preload("res://tests/helpers/bag_fixture.gd")
const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const PATH: String = "user://campaign_slot_2.json"


## Art accessors that find nothing.
class NullArt extends RefCounted:
	func rarity_tag(_rarity: StringName) -> Texture2D:
		return null

	func rarity_drawstring(_rarity: StringName) -> Texture2D:
		return null

	func bag_reveal_vfx(_rarity: StringName) -> PackedScene:
		return null

	func bag_reveal_sting(_rarity: StringName) -> AudioStream:
		return null


## Art accessors that find files.
class FullArt extends RefCounted:
	func rarity_tag(_rarity: StringName) -> Texture2D:
		return PlaceholderTexture2D.new()

	func rarity_drawstring(_rarity: StringName) -> Texture2D:
		return PlaceholderTexture2D.new()

	func bag_reveal_vfx(_rarity: StringName) -> PackedScene:
		var scene: PackedScene = PackedScene.new()
		var n: Node2D = Node2D.new()
		n.name = "Flash"
		scene.pack(n)
		n.free()
		return scene

	func bag_reveal_sting(_rarity: StringName) -> AudioStream:
		return AudioStreamWAV.new()


var _cfg: BagGenData
var _app: MenuApp


func before_each() -> void:
	_cfg = BagGenData.load_default()
	BagRevealArt.source = null
	_clean()


func after_each() -> void:
	BagRevealArt.source = null
	_clean()
	Fixture.clean()


func _clean() -> void:
	for p: String in [PATH, PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _bag(score: int) -> BagData:
	return BagGenerator.new(_cfg, SimRng.new(score)).generate(score)


func _reveal(score: int, reduced: bool) -> BagReveal:
	var bag: BagData = _bag(score)
	var r: BagReveal = BagReveal.create(bag, _cfg.rarity(bag.rarity), reduced)
	add_child_autofree(r)
	return r


# --- Grids ----------------------------------------------------------------------

func test_a_die_is_a_two_by_three_grid() -> void:
	for score: int in [1250, 1900, 2600]:
		for die: DiceData in _bag(score).dice:
			var g: GridContainer = BagDiceGrid.die_grid(die)
			autofree(g)
			assert_eq(g.columns, 3, "three columns")
			assert_eq(g.get_child_count(), 6, "six faces make two rows")
	var starter: GridContainer = BagDiceGrid.die_grid(_cfg.starter_bag.dice[0])
	autofree(starter)
	assert_eq(starter.get_child_count(), 6)


func test_face_text_and_file_names() -> void:
	assert_eq(BagDiceGrid.face_text({}), "blank")
	assert_eq(BagDiceGrid.face_text({"hook": 1, "force": 2}), "force x2, hook x1")
	assert_eq(AssetLookup.symbol_face_file({"hook": 1, "force": 1}), "force_1+hook_1")
	assert_eq(AssetLookup.symbol_face_file({}), "blank")


# --- Reveal ---------------------------------------------------------------------

## A source with none of the accessors.
class NoAccessors extends RefCounted:
	pass


func test_the_reveal_plays_to_the_end_with_the_art_accessors_missing() -> void:
	# No accessor at all: the has_method check gives null, plain visuals, silence.
	BagRevealArt.source = NoAccessors.new()
	for score: int in [1250, 2600]:
		var r: BagReveal = _reveal(score, false)
		assert_false(r.done)
		assert_true(r.tag_back.visible, "closed: tag face down")
		assert_false(r.tag_face.visible)
		r.play()
		await wait_seconds(0.2)
		r.skip()
		assert_true(r.done)
		assert_true(r.tag_face.visible)
		assert_eq(r.rivet_row.get_child_count(), r.rivet_count())
		assert_null(r.find_child("TagArt", true, false), "no tag art: a plain plate")
		assert_null(BagRevealArt.tag(r.rarity_id()))
		assert_null(BagRevealArt.sting(r.rarity_id()))


func test_the_reveal_uses_the_registry_art_when_it_has_files() -> void:
	# The real registry (no override): a drawn tag where the files exist, never an error.
	for score: int in [1250, 2100, 2600]:
		var r: BagReveal = _reveal(score, false)
		r.play()
		await wait_seconds(0.1)
		r.skip()
		assert_true(r.done)
		assert_eq(r.find_child("TagArt", true, false) != null, BagRevealArt.tag(r.rarity_id()) != null)


func test_null_accessors_fall_back_to_plain_visuals_and_silence() -> void:
	BagRevealArt.source = NullArt.new()
	for score: int in [1250, 1700, 2100, 2600]:
		for reduced: bool in [false, true]:
			var r: BagReveal = _reveal(score, reduced)
			r.play()
			if not reduced:
				await wait_seconds(0.1)
				r.skip()
			assert_true(r.done, "score %d reduced %s" % [score, reduced])
			assert_null(r.find_child("TagArt", true, false))
			assert_not_null(r.find_child("TagName", true, false), "plain tag with the class name")
			assert_eq(r.player.stream, null, "silence")
			assert_not_null(r.drawstring as ColorRect, "plain cord")


func test_present_accessors_are_used_per_rarity() -> void:
	BagRevealArt.source = FullArt.new()
	var r: BagReveal = _reveal(2600, true)
	r.play()
	assert_not_null(r.find_child("TagArt", true, false), "the tag art")
	assert_true(r.drawstring is TextureRect, "the drawstring art")
	assert_not_null(r.player.stream, "the sting plays on the reveal")
	var flipped: BagReveal = _reveal(1250, false)
	flipped.play()
	assert_not_null(flipped.tag_panel.find_child("Flash", true, false), "the flash VFX on the tag")
	flipped.skip()


func test_reduced_motion_shows_the_tag_face_up_at_once() -> void:
	var r: BagReveal = _reveal(1900, true)
	r.play()
	assert_true(r.done)
	assert_true(r.tag_face.visible)
	assert_eq(r.dice.modulate.a, 1.0)


func test_a_rivet_stamps_per_rivet_and_skip_finishes() -> void:
	var r: BagReveal = _reveal(2500, false)
	assert_eq(r.rivet_count(), 6, "Eldritch has six rivets")
	r.play()
	await wait_seconds(BagReveal.FLIP_SECONDS + BagReveal.RIVET_SECONDS * 2.5)
	assert_false(r.done, "a six-rivet tag takes a beat longer")
	assert_gt(r._revealed_rivets, 0)
	assert_lt(r._revealed_rivets, 6)
	r.skip()
	assert_true(r.done)
	assert_eq(r._revealed_rivets, 6)
	var one: BagReveal = _reveal(1250, false)
	assert_eq(one.rivet_count(), 1)


# --- Screens --------------------------------------------------------------------

func _open() -> MenuApp:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	return app


func test_the_award_screen_shows_the_reveals_and_skips_on_a_key() -> void:
	_app = _open()
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	save.save_to(PATH)
	_app.push(&"title")
	(_app.top().find_child("PlayButton", true, false) as BaseButton).pressed.emit()
	(_app.top().find_child("Campaign", true, false) as BaseButton).pressed.emit()
	(_app.top().find_child("Slot2", true, false) as BaseButton).pressed.emit()
	var s: MenuSession = _app.session
	s.night = 2
	s.players = [{"name": "Ada", "class_id": &"stoker", "ready": true, "ping": 0, "local": true}, {"name": "Bo", "class_id": &"lamplighter", "ready": true, "ping": 0, "local": false}]
	var screen: MenuScreen = _app.push(&"night_summary", {"won": true})
	var awards: GridContainer = screen.find_child("Awards", true, false) as GridContainer
	assert_not_null(awards, "the awards grid")
	assert_eq(awards.columns, 2)
	assert_eq(awards.get_child_count(), 2, "one bag per hero")
	for card: Node in awards.get_children():
		assert_true(card is BagReveal)
		assert_eq(card.find_children("Die*", "GridContainer", true, false).size(), (card as BagReveal).bag.dice.size())
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_SPACE
	screen.call(&"_unhandled_input", key)
	for r: Variant in screen.get("reveals"):
		assert_true((r as BagReveal).done, "any key skips to the end")


func test_the_pool_screen_has_cards_in_two_columns_with_die_grids() -> void:
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	BagAwards.put_in_pool(save, BagAwards.for_night(_cfg, 1, 6, 0, SimRng.new(4)))
	save.save_to(PATH)
	_app = _open()
	(_app.top().find_child("PlayButton", true, false) as BaseButton).pressed.emit()
	(_app.top().find_child("Campaign", true, false) as BaseButton).pressed.emit()
	(_app.top().find_child("Slot2", true, false) as BaseButton).pressed.emit()
	_app.session.chosen_class = load("res://data/classes/stoker.tres") as ClassData
	var screen: MenuScreen = _app.push(&"bag_pool", {"next": "view"})
	var found: int = 0
	for grid: Node in screen.find_children("Cards", "GridContainer", true, false):
		assert_eq((grid as GridContainer).columns, 2)
		found += grid.get_child_count()
	assert_gt(found, 0, "pool bags show as cards")
	for die: Node in screen.find_children("Die*", "GridContainer", true, false):
		assert_eq((die as GridContainer).columns, 3)
		assert_eq(die.get_child_count(), 6)
