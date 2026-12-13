class_name BattleFixture
extends RefCounted
## Builders for small, fully controlled battles in tests.

const RULES_PATH: String = "res://data/rules/core_rules.tres"


static func rules() -> RulesData:
	return (load(RULES_PATH) as RulesData).duplicate() as RulesData


## Rules with the values of mechanics the design has dropped (Volley, Duet,
## Chilled, the Answer main bonus, Dread on the Leviathan Surge) switched back on, for tests of the
## code that still runs them until that code is removed.
static func legacy_rules() -> RulesData:
	var r: RulesData = rules()
	r.volley_percents = PackedInt32Array([100, 125, 175])
	r.duet_bonus = 2
	r.unanswered_chill_bells = 1
	r.answer_main_bonus = 1
	if r.surge_intent != null:
		r.surge_intent = r.surge_intent.duplicate() as IntentData
		r.surge_intent.dread = true
	return r


static func arena(radius: int = 4) -> ArenaData:
	var a: ArenaData = ArenaData.new()
	a.radius = radius
	a.hero_spawns = [Vector2i(0, 0), Vector2i(-2, 0), Vector2i(-3, 0), Vector2i(-3, 1), Vector2i(-4, 2), Vector2i(-4, 1)]
	return a


static func encounter(a: ArenaData) -> EncounterData:
	var e: EncounterData = EncounterData.new()
	e.id = &"test"
	e.arenas = [a]
	return e


static func die(faces: Array[String]) -> DiceData:
	var d: DiceData = DiceData.new()
	d.id = &"test_die"
	d.faces = PackedStringArray(faces)
	return d


static func dice_group(dice: Array[DiceData], cooldown: float, attune: Array[StringName] = []) -> DiceGroupData:
	var g: DiceGroupData = DiceGroupData.new()
	g.id = &"test_group"
	g.dice = dice
	g.attunements = attune
	g.cooldown_seconds = cooldown
	return g


## A hero whose hand holds `keepsakes` (always back after cooldown) plus
## `hand_size - keepsakes` slots drawn from `deck`.
static func hero_class(keepsakes: Array[CardData] = [], deck: Array[CardData] = [], hand_size: int = 0, class_dice: DiceGroupData = null, hp: int = 20) -> ClassData:
	var c: ClassData = ClassData.new()
	c.id = &"test_hero"
	c.max_hp = hp
	c.class_dice = class_dice if class_dice != null else dice_group([die(["1"]), die(["1"])], 5.0)
	c.satchel_dice = dice_group([die(["motion"]), die(["ward"])], 4.0)
	c.keepsakes = keepsakes
	c.deck = deck
	c.hand_size = hand_size if hand_size > 0 else keepsakes.size()
	return c


static func card(id: StringName, group: CardData.Group, cooldown: float, target: CardData.Target, range_hexes: int, effects: Array[EffectData], sockets: Array[SocketData] = []) -> CardData:
	var c: CardData = CardData.new()
	c.id = id
	c.group = group
	c.cooldown_seconds = cooldown
	c.target = target
	c.range_hexes = range_hexes
	c.effects = effects
	c.sockets = sockets
	return c


static func effect(kind: EffectData.Kind, amount: int = 0) -> EffectData:
	var e: EffectData = EffectData.new()
	e.kind = kind
	e.amount = amount
	return e


static func strike(id: StringName = &"strike", damage: int = 2, cooldown: float = 3.0, range_hexes: int = 3) -> CardData:
	return card(id, CardData.Group.ARTS, cooldown, CardData.Target.UNIT, range_hexes, [effect(EffectData.Kind.DAMAGE, damage)])


static func intent(offsets: Array[Vector2i], damage: int, speed: IntentData.Speed = IntentData.Speed.STANDARD, anchor: IntentData.Anchor = IntentData.Anchor.AIMED, marked_range: int = 0) -> IntentData:
	var i: IntentData = IntentData.new()
	i.id = &"test_intent"
	i.offsets = offsets
	i.damage = damage
	i.speed = speed
	i.anchor = anchor
	i.marked_range = marked_range
	return i


static func enemy(hp: int, data: IntentData = null, move: int = 0, canal_born: bool = false) -> EnemyData:
	var e: EnemyData = EnemyData.new()
	e.id = &"test_enemy"
	e.max_hp = hp
	e.move = move
	e.canal_born = canal_born
	e.intent = data if data != null else intent([Vector2i(1, 0)], 0)
	return e


static func setup(classes: Array[ClassData], seed_value: int = 1, a: ArenaData = null, r: RulesData = null) -> BattleSetup:
	var s: BattleSetup = BattleSetup.new()
	s.rules = r if r != null else rules()
	s.encounter = encounter(a if a != null else arena())
	s.rng_seed = seed_value
	s.max_seconds = 600.0
	for c: ClassData in classes:
		s.add_hero(c)
	return s


static func make(classes: Array[ClassData], seed_value: int = 1, a: ArenaData = null, r: RulesData = null) -> Battle:
	return Battle.new(setup(classes, seed_value, a, r))


## Steps until the battle's next tick to process is `t`.
static func advance_to(b: Battle, t: int) -> void:
	while b.tick < t and not b.ended:
		b.step()


## Submits a command for the current tick and processes that tick.
static func act(b: Battle, cmd: BattleCommand) -> void:
	cmd.tick = b.tick
	b.submit(cmd)
	b.step()


static func events_of(b: Battle, type: BattleEvent.Type) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	for e: BattleEvent in b.events:
		if e.type == type:
			out.append(e)
	return out


static func last_of(b: Battle, type: BattleEvent.Type) -> BattleEvent:
	var all: Array[BattleEvent] = events_of(b, type)
	return all[all.size() - 1] if not all.is_empty() else null
