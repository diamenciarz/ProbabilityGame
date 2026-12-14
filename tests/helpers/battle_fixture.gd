class_name BattleFixture
extends RefCounted
## Builders for small, fully controlled battles in tests.

const RULES_PATH: String = "res://data/rules/core_rules.tres"


## The live rules, except that dice wait for ROLL_DICE commands (most tests
## place exact faces and roll by hand) and monsters keep their authored HP
## and damage with no rising tide (the difficulty levers are neutral). Use
## auto_rules() for the live game.
static func rules() -> RulesData:
	var r: RulesData = auto_rules()
	r.auto_roll_dice = false
	neutral_difficulty(r)
	return r


## Sets the default-difficulty levers (monster HP and damage by players, the
## rising tide) to no change, so a test reads authored enemy numbers.
static func neutral_difficulty(r: RulesData) -> void:
	r.monster_hp_percent_by_players = PackedInt32Array([100, 100, 100, 100, 100, 100])
	r.monster_damage_percent_by_players = PackedInt32Array([100, 100, 100, 100, 100, 100])
	r.rising_tide_start_bell_by_players = PackedInt32Array([0, 0, 0, 0, 0, 0])
	r.extra_hero_threat_percent = 100


## The live rules unchanged (dice roll themselves).
static func auto_rules() -> RulesData:
	return (load(RULES_PATH) as RulesData).duplicate() as RulesData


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


## A die with the given faces, written as labels: "force_2", "force_1+hook_1",
## "motion_1", "blank". Any number of faces (tests use fewer than six to fix
## a roll).
static func die(faces: Array[String]) -> DiceData:
	var d: DiceData = DiceData.new()
	d.id = &"test_die"
	var specs: Array[Dictionary] = []
	for label: String in faces:
		specs.append(spec(label))
	d.faces = specs
	return d


## A face entry such as {"force": 2} from a label such as "force_2".
static func spec(label: String) -> Dictionary:
	var f: Face = Face.from_label(label)
	if f.is_blank():
		return {"blank": 1}
	var out: Dictionary = {}
	for k: StringName in f.symbols:
		out[String(k)] = f.symbols[k]
	return out


static func dice_group(dice: Array[DiceData], cooldown: float) -> DiceGroupData:
	var g: DiceGroupData = DiceGroupData.new()
	g.id = &"test_group"
	g.dice = dice
	g.cooldown_seconds = cooldown
	return g


## A hero whose hand holds `keepsakes` (always back after cooldown) plus
## `hand_size - keepsakes` slots drawn from `deck`. Without `class_dice` the
## class group is two Force 1 dice; the Satchel holds a Motion and a Ward die.
static func hero_class(keepsakes: Array[CardData] = [], deck: Array[CardData] = [], hand_size: int = 0, class_dice: DiceGroupData = null, hp: int = 20) -> ClassData:
	var c: ClassData = ClassData.new()
	c.id = &"test_hero"
	c.max_hp = hp
	c.class_dice = class_dice if class_dice != null else dice_group([die(["force_1"]), die(["force_1"])], 5.0)
	c.satchel_dice = dice_group([die(["motion_1"]), die(["ward_1"])], 4.0)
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


## Rolls a hero's dice group now if it is ready (dice groups roll by
## themselves when their cooldown ends), then processes the tick.
static func roll(b: Battle, u: Unit, gid: StringName) -> void:
	if u.hero.group(gid).is_ready() and u.hero.dice_group_data(gid) != null:
		b._dice.roll_group(u, gid)
	b.step()


## Puts a face straight into a hero's Tray, from a label such as "force_2".
static func face(b: Battle, u: Unit, label: String) -> Face:
	return b.give_face(u, spec(label))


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
