extends GutTest
## Codex criterion 2: the Codex lists all content in data/ automatically.

const DUMMY_PATH: String = "res://data/cards/zz_gut_dummy_card.tres"
const NAMELESS_PATH: String = "res://data/cards/zz_gut_nameless_card.tres"


func after_each() -> void:
	for p: String in [DUMMY_PATH, NAMELESS_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_every_content_resource_has_an_entry() -> void:
	var index: CodexIndex = CodexIndex.build(UnlockState.new())
	var expected: Dictionary = {
		"class": index.classes, "card": index.cards, "die": index.dice,
		"dice_group": index.dice_groups, "element": index.elements, "status": index.statuses,
		"enemy": index.enemies, "encounter": index.encounters,
		"modifier": index.modifiers, "lore": index.lore,
	}
	var total: int = 0
	for kind: String in expected:
		var list: Array = expected[kind]
		assert_gt(list.size(), 0, "found some %s resources" % kind)
		for res: Variant in list:
			var r: Resource = res
			var key: String = "%s/%s" % [kind, r.get(&"id")]
			assert_not_null(index.get_entry(key), key)
			total += 1
	assert_eq(index.elements.size(), 8)
	var extra: int = 0
	for e: CodexEntry in index.order:
		if e.page != &"" or e.kind == &"district" or e.kind == &"arena":
			extra += 1
	assert_eq(index.order.size(), total + extra, "every listed resource plus pages, districts and arenas")
	assert_gte(extra, 2, "telegraph and fight lessons pages")
	assert_not_null(index.rules)
	assert_eq(index.classes.size(), 10, "all ten classes from data/classes")
	for c: ClassData in index.classes:
		assert_eq(index.get_entry("class/" + c.id).category, &"classes")
	for key: String in ["card/amend_the_clause", "card/open_the_sluice", "card/adjust_the_odds"]:
		assert_not_null(index.get_entry(key), "%s from the balance pass is listed" % key)


func test_new_card_resource_appears_without_code_change() -> void:
	var before: CodexIndex = CodexIndex.build(UnlockState.new())
	assert_null(before.get_entry("card/zz_gut_dummy_card"))
	var card: CardData = CardData.new()
	card.id = &"zz_gut_dummy_card"
	card.display_name = "Gut Dummy Card"
	card.description = "A temporary card made by a test."
	card.cooldown_seconds = 2.5
	var fx: EffectData = EffectData.new()
	fx.amount = 3
	card.effects.append(fx)
	assert_eq(ResourceSaver.save(card, DUMMY_PATH), OK)
	var unlocks: UnlockState = UnlockState.new()
	unlocks.unlock("card/zz_gut_dummy_card")
	var index: CodexIndex = CodexIndex.build(unlocks)
	var e: CodexEntry = index.get_entry("card/zz_gut_dummy_card")
	assert_not_null(e, "dummy card is in the Codex")
	if e == null:
		return
	assert_eq(e.title, "Gut Dummy Card")
	assert_true(index.entries_in(&"cards").has(e))
	assert_true("".join(e.rules).contains("3 damage"), "rules text comes from the effect data")
	assert_eq(index.search("gut dummy").size(), 1)


func test_resource_without_display_name_is_left_out_with_a_warning() -> void:
	var card: CardData = CardData.new()
	card.id = &"zz_gut_nameless_card"
	assert_eq(ResourceSaver.save(card, NAMELESS_PATH), OK)
	var index: CodexIndex = CodexIndex.build(UnlockState.new())
	assert_null(index.get_entry("card/zz_gut_nameless_card"))
	var warned: bool = false
	for w: String in index.warnings:
		if w.contains("zz_gut_nameless_card"):
			warned = true
	assert_true(warned)


func test_links_are_built_from_data() -> void:
	var index: CodexIndex = CodexIndex.build(UnlockState.new())
	var stoker: CodexEntry = index.get_entry("class/stoker")
	assert_true(stoker.linked_keys().has("card/shovel"), "class links its keepsakes")
	assert_true(stoker.linked_keys().has("dice_group/firebox"))
	var brass: CodexEntry = index.get_entry("die/brass")
	assert_true(brass.links.has("Used in groups"), "a die links back to its groups")
	var hook: CodexEntry = index.get_entry("card/coal_hook")
	assert_true(hook.linked_keys().has("class/stoker"), "a card links to its class")
	assert_true(hook.search_text.contains("coal hook"))


func test_group_odds_are_exact() -> void:
	var index: CodexIndex = CodexIndex.build(UnlockState.new())
	var g: DiceGroupData = DiceGroupData.new()
	var d: DiceData = DiceData.new()
	d.faces = [{"force": 2}, {"blank": 1}] as Array[Dictionary]
	g.dice = [d, d]
	var odds: Dictionary = index.group_odds(g)
	assert_almost_eq(float(odds["force"]), 2.0, 0.0001, "force x2 on half the faces of each of two dice")
	assert_almost_eq(float(odds["blank"]), 0.75, 0.0001)
	assert_almost_eq(float(odds["doubles"]), 0.25, 0.0001, "force x2 twice")
