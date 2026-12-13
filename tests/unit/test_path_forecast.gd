extends GutTest
## A push preview uses the same plan as the push that resolves, for a wall,
## a unit, the canal edge and a canal-bound unit. An edge stop previews no
## Bump. Colours come from the path overlay theme.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const THEME: String = "res://assets/ui/theme/path_overlay_theme.tres"


func after_each() -> void:
	PathStyle.art_enabled = true


func test_wall_bump_matches_the_resolved_push() -> void:
	var built: Dictionary = _shove(3, [Vector2i(4, 0)], [])
	var b: Battle = built["battle"]
	var victim: Unit = built["victim"]
	var f: PathForecast = _preview(b, built["hero"], victim)
	assert_eq(f.path.size(), 2)
	assert_eq(f.path[0], Vector2i(2, 0))
	assert_eq(f.path[1], Vector2i(3, 0))
	assert_true(f.has_bump)
	assert_eq(f.bump_hex, Vector2i(4, 0))
	assert_eq(f.bump_damage, 1)
	assert_false(f.canal)
	assert_eq(f.final_hex, Vector2i(3, 0))
	_play(b, built["hero"], victim, &"shove")
	_matches(b, victim, f, 20)


func test_unit_bump_matches_the_resolved_push() -> void:
	var built: Dictionary = _shove(3, [], [])
	var b: Battle = built["battle"]
	var blocker: Unit = b.spawn_monster(BF.enemy(20), Vector2i(4, 0))
	var victim: Unit = built["victim"]
	var f: PathForecast = _preview(b, built["hero"], victim)
	assert_eq(f.bump_hex, Vector2i(4, 0))
	assert_eq(f.bump_damage, 1)
	assert_eq(f.final_hex, Vector2i(3, 0))
	assert_false(f.harms_hero)
	var blocker_hp: int = blocker.hp
	_play(b, built["hero"], victim, &"shove")
	_matches(b, victim, f, 20)
	assert_eq(blocker.hp, blocker_hp - f.bump_damage, "the blocker takes the same bump")


func test_canal_edge_matches_drown_and_climb() -> void:
	var built: Dictionary = _shove(2, [], [Vector2i(3, 0)])
	var b: Battle = built["battle"]
	var victim: Unit = built["victim"]
	victim.hp = 5
	victim.max_hp = 5
	var f: PathForecast = _preview(b, built["hero"], victim)
	assert_true(f.canal)
	assert_true(f.drown)
	assert_eq(f.landing(), Vector2i(3, 0))
	assert_false(f.has_bump)
	_play(b, built["hero"], victim, &"shove")
	assert_false(victim.alive, "max HP 6 or less drowns")
	assert_eq(victim.hex, f.landing(), "they go under on the canal hex")
	var climb: Dictionary = _shove(1, [], [Vector2i(3, 0)])
	var cb: Battle = climb["battle"]
	var swimmer: Unit = climb["victim"]
	cb.board.place(climb["hero"], Vector2i(-3, 0))
	cb.board.place(swimmer, Vector2i(2, 0))
	var cf: PathForecast = _preview(cb, climb["hero"], swimmer)
	assert_true(cf.canal)
	assert_false(cf.drown)
	var hp: int = swimmer.hp
	_play(cb, climb["hero"], swimmer, &"shove")
	assert_true(swimmer.alive)
	assert_eq(swimmer.hex, cf.final_hex, "the climb-out hex matches")
	assert_eq(hp - swimmer.hp, cb.rules.canal_damage)


func test_canal_bound_edge_previews_no_bump() -> void:
	var a: ArenaData = BF.arena()
	a.canal = [Vector2i(0, 0), Vector2i(1, 0)]
	var push1: CardData = BF.card(&"push1", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 4, [BF.effect(EffectData.Kind.PUSH, 1)])
	var b: Battle = BF.make([BF.hero_class([push1])], 1, a)
	var hero: Unit = b.heroes()[0]
	b.board.place(hero, Vector2i(-1, 0))
	var data: EnemyData = BF.enemy(30)
	data.canal_born = true
	data.canal_bound = true
	var edge: Unit = b.spawn_monster(data, Vector2i(1, 0))
	BF.advance_to(b, 1)
	var blocked: Array[PathForecast] = b.card_paths(hero, _slot(hero, &"push1"), edge.hex)
	assert_eq(blocked.size(), 0, "a push that does not move and does not Bump draws no path")
	_play(b, hero, edge, &"push1")
	assert_eq(edge.hex, Vector2i(1, 0))
	assert_eq(edge.hp, 30)
	var along: Battle = BF.make([BF.hero_class([BF.card(&"push3", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 4, [BF.effect(EffectData.Kind.PUSH, 3)])])], 1, a)
	var hero2: Unit = along.heroes()[0]
	along.board.place(hero2, Vector2i(-1, 0))
	var deep: EnemyData = BF.enemy(30)
	deep.canal_born = true
	deep.canal_bound = true
	var swimmer: Unit = along.spawn_monster(deep, Vector2i(0, 0))
	BF.advance_to(along, 1)
	var slid: PathForecast = _preview_card(along, hero2, swimmer, &"push3")
	assert_eq(slid.path.size(), 1)
	assert_eq(slid.path[0], Vector2i(1, 0))
	assert_false(slid.has_bump)
	assert_eq(slid.bump_damage, 0)
	assert_eq(slid.final_hex, Vector2i(1, 0))
	_play(along, hero2, swimmer, &"push3")
	_matches(along, swimmer, slid, 30)


func test_enemy_card_and_friendly_colours() -> void:
	var theme: Theme = load(THEME) as Theme
	assert_not_null(theme)
	assert_eq(PathStyle.color(&"enemy"), theme.get_color(&"enemy", &"PathOverlay"))
	assert_eq(PathStyle.color(&"player"), theme.get_color(&"player", &"PathOverlay"))
	assert_eq(PathStyle.color(&"ally_hit"), theme.get_color(&"ally_hit", &"PathOverlay"))
	assert_true(PathStyle.color(&"player").is_equal_approx(FightPalette.SIGNAL), "verdigris")
	assert_true(PathStyle.color(&"ally_hit").is_equal_approx(FightPalette.HOSTILE), "friendly-fire red")
	var built: Dictionary = _shove(3, [Vector2i(4, 0)], [])
	var b: Battle = built["battle"]
	var victim: Unit = built["victim"]
	var card: PathForecast = _preview(b, built["hero"], victim)
	assert_eq(card.source, PathForecast.Source.CARD)
	assert_false(card.harms_hero)
	assert_eq(PathStyle.color_of(card), PathStyle.color(&"player"))
	var pusher: Unit = b.spawn_monster(BF.enemy(10), Vector2i(0, 1))
	var marked: Unit = b.spawn_monster(BF.enemy(10), Vector2i(1, 1))
	var intent: IntentData = BF.intent([Vector2i(1, 0)], 0)
	intent.push = 3
	b._declare(pusher, intent, 0, [] as Array[Vector2i], false)
	var tele: PathForecast = _path_of(b.telegraph_paths(), marked.id)
	assert_not_null(tele)
	assert_eq(tele.source, PathForecast.Source.ENEMY)
	assert_eq(PathStyle.color_of(tele), PathStyle.color(&"enemy"))
	assert_false(tele.has_bump, "the map edge is not a Bump")
	assert_eq(tele.bump_damage, 0)
	assert_eq(tele.final_hex, Vector2i(3, 1), "stops on the last arena hex")
	var marked_hp: int = marked.hp
	b._push(marked, tele.direction, intent.push, pusher.id)
	assert_eq(marked.hex, tele.final_hex, "the telegraph push lands where the preview said")
	assert_eq(marked.hp, marked_hp, "the arena edge deals no Bump")
	var party: Array[ClassData] = [BF.hero_class([BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 5, [BF.effect(EffectData.Kind.PUSH, 3)])]), BF.hero_class([])]
	var fb: Battle = BF.make(party, 1, _arena([Vector2i(4, 0)], []))
	var caster: Unit = fb.heroes()[0]
	var ally: Unit = fb.heroes()[1]
	fb.board.place(caster, Vector2i(-4, 0))
	fb.board.place(ally, Vector2i(4, 0))
	var mob: Unit = fb.spawn_monster(BF.enemy(20), Vector2i(1, 0))
	BF.advance_to(fb, 1)
	var hit: PathForecast = _preview(fb, caster, mob)
	assert_true(hit.harms_hero, "the path hits a hero")
	assert_eq(hit.bump_hex, ally.hex)
	assert_eq(PathStyle.color_of(hit), PathStyle.color(&"ally_hit"))


func test_paths_draw_with_and_without_the_art() -> void:
	var built: Dictionary = _shove(3, [Vector2i(4, 0)], [])
	var b: Battle = built["battle"]
	var view: BoardView = BoardView.new()
	add_child_autofree(view)
	view.setup(b, built["hero"].id)
	view.card_paths = b.card_paths(built["hero"], 0, built["victim"].hex)
	assert_false(view.card_paths.is_empty())
	for art: bool in [false, true]:
		PathStyle.art_enabled = art
		view.show_skid_paths = true
		view.refresh()
		await get_tree().process_frame
	view.show_skid_paths = false
	view.refresh()
	await get_tree().process_frame


func _shove(n: int, walls: Array[Vector2i], canal: Array[Vector2i]) -> Dictionary:
	var shove: CardData = BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 5, [BF.effect(EffectData.Kind.PUSH, n)])
	var b: Battle = BF.make([BF.hero_class([shove])], 1, _arena(walls, canal))
	var hero: Unit = b.heroes()[0]
	b.board.place(hero, Vector2i(-4, 0))
	var victim: Unit = b.spawn_monster(BF.enemy(20), Vector2i(1, 0))
	BF.advance_to(b, 1)
	return {"battle": b, "hero": hero, "victim": victim}


func _arena(walls: Array[Vector2i], canal: Array[Vector2i]) -> ArenaData:
	var a: ArenaData = BF.arena()
	a.walls = walls
	a.canal = canal
	return a


func _preview(b: Battle, hero: Unit, victim: Unit) -> PathForecast:
	return _preview_card(b, hero, victim, &"shove")


func _preview_card(b: Battle, hero: Unit, victim: Unit, card_id: StringName) -> PathForecast:
	var hp: int = victim.hp
	var at: Vector2i = victim.hex
	var events: int = b.events.size()
	var paths: Array[PathForecast] = b.card_paths(hero, _slot(hero, card_id), victim.hex)
	assert_eq(paths.size(), 1, "the card previews one push")
	assert_eq(victim.hp, hp, "preview changes no HP")
	assert_eq(victim.hex, at, "preview changes no hex")
	assert_eq(b.events.size(), events, "preview emits nothing")
	return paths[0]


func _play(b: Battle, hero: Unit, victim: Unit, card_id: StringName) -> void:
	BF.act(b, BattleCommand.play(0, hero.id, card_id, victim.id))


func _matches(b: Battle, u: Unit, f: PathForecast, hp_before: int) -> void:
	assert_false(f.drown)
	assert_true(u.alive)
	assert_eq(u.hex, f.final_hex)
	if f.has_bump:
		assert_eq(hp_before - u.hp, f.bump_damage)
	elif f.canal:
		assert_eq(hp_before - u.hp, b.rules.canal_damage)
	else:
		assert_eq(u.hp, hp_before)


func _slot(hero: Unit, card_id: StringName) -> int:
	for i: int in hero.hero.hand.slots.size():
		var card: CardData = hero.hero.hand.slots[i]
		if card != null and card.id == card_id:
			return i
	return 0


func _path_of(paths: Array[PathForecast], mover_id: int) -> PathForecast:
	for f: PathForecast in paths:
		if f.mover_id == mover_id:
			return f
	return null
