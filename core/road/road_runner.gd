class_name RoadRunner
extends RefCounted
## Plays one Road at Dusk beat (README section 3) on its own scripted Battle:
## builds the start state from RoadBeatData, places each wave on its Bell,
## walks the neighbour, keeps the beat's counters from the Battle's events
## and decides success, failure and Gold. It changes the Battle only through
## the scripted-fight API (spawn_monster, spawn_summon, give_face, relocate,
## script_hand, end_scripted), so the rules are the live rules.
##
## The fight screen calls `update()` once per frame (tests and the smoke call
## it after each step); `note_aim()` passes the aim preview for the aim
## triggers. Nothing here reads the profile: RoadWalk records the results.

enum Outcome { RUNNING, SUCCESS, FAILURE }

const RULES_PATH: String = "res://data/rules/core_rules.tres"
## What a RoadGoalData may count (road_goal_data.gd explains each).
const COUNTERS: Array[StringName] = [&"all_down", &"spots", &"charges", &"covers", &"bag_reloads", &"card_plays", &"class_moves", &"dodged", &"answers", &"skid_hits", &"status_combo", &"overheats", &"ally_home", &"no_hp_lost", &"ally_untouched", &"hp_above", &"events", &"hits", &"kills", &"summons_at_once"]
## What a beat's edge hint may wait for: move (the hero's first Move),
## bag_empty (a bag starts its reload), empty_socket (a card with sockets
## played with none filled), hit_in_telegraph (a monster's hit lands on the
## hero), answer, aim_ally (an aim outlines an ally), skid, aim_card (aiming
## `hint_card`), loaded_roll (a loaded roll lands), status_combo, blank (a roll
## shows a Blank), card_played (`hint_card` played), status (a monster
## gains the hint's `status_id`, with at least `status_stacks` stacks), burst
## (a monster bursts), hero_pushed (the hero is pushed or pulled), summon_lost
## (one of the hero's own summons is killed), gauge (the hero's gauge reaches
## the hint's `status_stacks`).
const HINT_TRIGGERS: Array[StringName] = [&"move", &"bag_empty", &"empty_socket", &"hit_in_telegraph", &"answer", &"aim_ally", &"skid", &"aim_card", &"loaded_roll", &"status_combo", &"blank", &"card_played", &"status", &"burst", &"hero_pushed", &"summon_lost", &"gauge"]
## An edge hint stays this long (README section 3).
const HINT_SECONDS: float = 4.0
## From this retry on, the edge hint shows from the start of the beat.
const HINT_AT_START_RETRY: int = 2

var road: RoadData
var beat: RoadBeatData
var kit: RoadKitData
var hero_class: ClassData
var battle: Battle
var hero_id: int = -1
var ally_id: int = -1
## Times this beat was retried before this attempt.
var retries: int = 0
var outcome: Outcome = Outcome.RUNNING
## downed, bell or ally (failure); empty while running or on success.
var fail_reason: String = ""
var gold: bool = false
## The street line and edge hint text, with the kit's per-hero lines.
var street_line: String = ""
var hint_text: String = ""
## Tick the edge hint started, or -1 while it has not shown.
var hint_tick: int = -1

var _seen: int = 0
var _plays: Array[Dictionary] = []
var _moves: Array[Dictionary] = []
var _overheats: Array[Dictionary] = []
var _simple: Dictionary = {}
var _spots: Dictionary = {}
var _combos: Dictionary = {}
var _pending_faces: Array[Dictionary] = []
var _face_roll: Dictionary = {}
var _roll_no: int = 0
var _last_hit: Dictionary = {}
var _covering: Dictionary = {}
var _danger: Dictionary = {}
var _last_hex: Vector2i = Vector2i.ZERO
var _last_play_tick: int = -1
var _loaded_groups: Array[StringName] = []
var _ally_step: int = 0
var _ally_home: bool = false
var _ally_hurt: bool = false
var _last_wave_bell: int = 0
## events goals' counts, by goal.
var _events: Dictionary = {}
## Every hit of the hero's on a monster: card, enemy, amount, statuses
## (id -> stacks at the hit).
var _hits: Array[Dictionary] = []
## Every monster the hero's hits killed: card, enemy, statuses, gauge.
var _kills: Array[Dictionary] = []
## The last hero hit on each monster, by unit id.
var _last_hero_hit: Dictionary = {}
## The most of the hero's own summons alive at once.
var _most_summons: int = 0
var _ally_data: SummonData
var _ally_stop: int = -1
var _ally_flask: int = 0


## Builds the beat's Battle for `hero`. `rng_seed` seeds the monsters and,
## with `p_retries`, the hero's dice and draws.
static func start(p_road: RoadData, beat_index: int, hero: ClassData, rng_seed: int = 1, p_retries: int = 0, rules: RulesData = null) -> RoadRunner:
	var r: RoadRunner = RoadRunner.new()
	r.road = p_road
	r.beat = p_road.beat(beat_index)
	r.hero_class = hero
	r.retries = p_retries
	r.kit = p_road.kit_for(hero.id) if p_road.is_out_the_door() else null
	r._build(rng_seed, rules if rules != null else load(RULES_PATH) as RulesData)
	return r


func hero() -> Unit:
	return battle.unit(hero_id)


func ally() -> Unit:
	return battle.unit(ally_id) if ally_id >= 0 else null


func running() -> bool:
	return outcome == Outcome.RUNNING


## The beat's class: the hero with the beat's (or kit's) cards only.
func beat_class() -> ClassData:
	var c: ClassData = hero_class.duplicate() as ClassData
	var keep: Array[CardData] = []
	var deck: Array[CardData] = []
	if beat.use_kit and kit != null:
		keep.append_array(kit.keepsakes)
		deck.append_array(kit.deck)
	else:
		keep.append_array(beat.keepsakes)
		deck.append_array(beat.deck_order)
	c.keepsakes = keep
	c.deck = deck
	return c


func _build(rng_seed: int, rules: RulesData) -> void:
	street_line = kit.street_line(beat.index, beat.street_line) if kit != null else beat.street_line
	var base_hint: String = beat.edge_hint.text if beat.edge_hint != null else ""
	hint_text = kit.hint_text(beat.index, base_hint) if kit != null else base_hint
	var cls: ClassData = beat_class()
	var enc: EncounterData = EncounterData.new()
	enc.id = StringName("road_%s_%d" % [road.id, beat.index])
	enc.display_name = beat.title
	enc.exact_mix = true
	enc.arenas = [beat.arena]
	var setup: BattleSetup = BattleSetup.new()
	setup.rules = rules
	setup.encounter = enc
	setup.scripted = true
	setup.rng_seed = rng_seed
	setup.hero_rng_seed = rng_seed + 7919 * retries if retries > 0 else -1
	var hs: HeroSetup = setup.add_hero(cls, 0)
	hs.start_hp = beat.start_hp
	setup.host_player_id = 0
	battle = Battle.new(setup)
	var u: Unit = battle.heroes()[0]
	hero_id = u.id
	battle.relocate(u, beat.hero_hex)
	var gauge: int = beat.start_gauge if beat.start_gauge >= 0 else (kit.start_gauge if kit != null else -1)
	if gauge >= 0 and u.hero.class_data.gauge != null:
		u.hero.gauge = mini(gauge, u.hero.class_data.gauge.max_value - 1)
	if not beat.shuffle:
		battle.script_hand(u, cls.deck)
	var tray: PackedStringArray = beat.tray.duplicate()
	if beat.kit_tray and kit != null:
		tray.append_array(kit.socket_faces)
	for label: String in tray:
		battle.give_face(u, Face.from_label(label).symbols)
	for roll: RoadRollData in beat.rolls:
		if not u.hero.groups.has(roll.group):
			continue
		var g: GroupState = u.hero.group(roll.group)
		g.scripted_faces = kit.socket_faces.duplicate() if roll.kit_faces and kit != null else roll.faces.duplicate()
		if not g.scripted_faces.is_empty():
			_loaded_groups.append(roll.group)
		if roll.at_seconds > 0.0:
			g.start(rules.seconds_to_ticks(roll.at_seconds), 0)
	for w: RoadWaveData in beat.waves:
		_last_wave_bell = maxi(_last_wave_bell, w.bell)
		if w.bell <= 0:
			_place(w)
	var objs: Array[RoadObjectData] = beat.objects.duplicate()
	if kit != null:
		objs.append_array(kit.objects_for(beat.index))
	for o: RoadObjectData in objs:
		if o.summon != null:
			for h: Vector2i in o.hexes:
				battle.spawn_summon(u, o.summon, h)
	_ally_data = beat.ally
	if beat.ally != null and kit != null and kit.ally != null:
		_ally_data = kit.ally
		_ally_stop = kit.ally_stop
		_ally_flask = kit.ally_flask
	if _ally_data != null and not beat.ally_path.is_empty():
		var a: Unit = battle.spawn_summon(u, _ally_data, beat.ally_path[0])
		if a != null:
			ally_id = a.id
	_last_hex = u.hex
	_seen = battle.events.size()
	if retries >= HINT_AT_START_RETRY:
		_show_hint()


func _place(w: RoadWaveData) -> void:
	if w.enemy == null:
		return
	for h: Vector2i in w.hexes:
		battle.spawn_monster(w.enemy, h)


## Steps the Battle `ticks` times, updating after each (tests, the smoke).
func run(ticks: int) -> void:
	for i: int in ticks:
		if not running():
			return
		battle.step()
		update()


## Reads the events since the last call, keeps the counters and decides the
## outcome. Call after the Battle steps.
func update() -> void:
	if battle == null:
		return
	var evs: Array[BattleEvent] = battle.events.slice(_seen)
	_seen = battle.events.size()
	for e: BattleEvent in evs:
		_on_event(e)
	_track()
	if not running():
		return
	var me: Unit = hero()
	var a: Unit = ally()
	if (battle.ended and battle.outcome == "loss") or me == null or not me.active() or (me.hero != null and me.hero.downed):
		_fail("downed")
	elif ally_id >= 0 and (a == null or not a.alive):
		_fail("ally")
	elif _met(beat.win):
		outcome = Outcome.SUCCESS
		gold = _met(beat.gold)
		battle.end_scripted("win")
	elif beat.fail_bell > 0 and battle.bell_index >= beat.fail_bell:
		_fail("bell")


func _fail(reason: String) -> void:
	outcome = Outcome.FAILURE
	fail_reason = reason
	battle.end_scripted("loss")


func _met(goals: Array[RoadGoalData]) -> bool:
	for g: RoadGoalData in goals:
		var n: int = count(g)
		if n < g.at_least or (g.at_most >= 0 and n > g.at_most):
			return false
	return true


## The edge hint to show now, or "" (it shows once per attempt, for 4 s).
func hint_now() -> String:
	if hint_tick < 0 or hint_text.is_empty():
		return ""
	var rate: int = battle.rules.tick_rate
	return hint_text if battle.tick - hint_tick < int(HINT_SECONDS * rate) else ""


func hint_shown() -> bool:
	return hint_tick >= 0


func _trigger(name: StringName) -> void:
	if beat.edge_hint != null and beat.edge_hint.trigger == name:
		_show_hint()


func _show_hint() -> void:
	if hint_tick < 0 and not hint_text.is_empty():
		hint_tick = battle.tick


## The aim preview of the card being aimed: the aim triggers read it.
func note_aim(p: AimPreview) -> void:
	if p == null or p.card == null or not running():
		return
	if not p.friendly_hexes.is_empty():
		var me: Unit = hero()
		for h: Vector2i in p.friendly_hexes:
			if me == null or h != me.hex:
				_trigger(&"aim_ally")
				break
	if p.card.id == beat.hint_card:
		_trigger(&"aim_card")


# --- Counters ---------------------------------------------------------------

## The value of `g`'s counter now.
func count(g: RoadGoalData) -> int:
	match g.counter:
		&"all_down":
			return 1 if battle.monsters().is_empty() and battle.bell_index >= _last_wave_bell else 0
		&"spots":
			return _spots.size()
		&"card_plays":
			var n: int = 0
			for p: Dictionary in _plays:
				if _play_fits(p, g):
					n += 1
			return n
		&"class_moves":
			var n: int = 0
			for m: Dictionary in _moves:
				if (g.move_id == &"" or m["move"] == g.move_id) and (m["hits"] as Dictionary).size() >= g.min_hits and (not g.out_of_telegraph or bool(m["out"])):
					n += 1
			return n
		&"overheats":
			var n: int = 0
			for o: Dictionary in _overheats:
				if (o["hits"] as Dictionary).size() >= g.min_hits:
					n += 1
			return n
		&"status_combo":
			return (_combos.get(_combo_key(g.statuses), {}) as Dictionary).size()
		&"ally_home":
			return 1 if _ally_home else 0
		&"ally_untouched":
			return 1 if ally_id >= 0 and _ally_home and not _ally_hurt else 0
		&"no_hp_lost":
			var me: Unit = hero()
			return 1 if me != null and me.hero.damage_taken == 0 else 0
		&"hp_above":
			var me: Unit = hero()
			return 1 if me != null and me.hp * 100 > g.percent * me.max_hp else 0
		&"events":
			return int(_events.get(g, 0))
		&"summons_at_once":
			return _most_summons
		&"hits":
			var n: int = 0
			for h: Dictionary in _hits:
				if (g.card == &"" or h["card"] == g.card) and (g.enemy == &"" or h["enemy"] == g.enemy) and int(h["amount"]) >= g.min_amount and _carries(h["statuses"], g):
					n += 1
			return n
		&"kills":
			var n: int = 0
			for k: Dictionary in _kills:
				if (g.card == &"" or k["card"] == g.card) and (g.enemy == &"" or k["enemy"] == g.enemy) and int(k["gauge"]) >= g.gauge_at_least and _carries(k["statuses"], g):
					n += 1
			return n
	return int(_simple.get(g.counter, 0))


## True when a monster's statuses (id -> stacks) hold all of `g.statuses`.
static func _carries(statuses: Dictionary, g: RoadGoalData) -> bool:
	for st: StringName in g.statuses:
		if int(statuses.get(st, 0)) < maxi(1, g.stacks_at_least):
			return false
	return true


func _play_fits(p: Dictionary, g: RoadGoalData) -> bool:
	if g.card != &"" and p["card"] != g.card:
		return false
	var hits: Dictionary = p["hits"]
	var landed: int = hits.size()
	if not g.statuses.is_empty():
		landed = 0
		for t: int in hits:
			if hits[t] is Dictionary and _carries(hits[t] as Dictionary, g):
				landed += 1
	if landed < g.min_hits:
		return false
	if g.kills and int(p["kills"]) <= 0:
		return false
	var faces: Array = p["faces"]
	if g.with_face and faces.is_empty():
		return false
	if g.force_at_least > 0:
		var best: int = 0
		for f: Dictionary in faces:
			best = maxi(best, int(f["force"]))
		if best < g.force_at_least:
			return false
	if g.rolls_at_least > 0:
		var rolls: Dictionary = {}
		for f: Dictionary in faces:
			rolls[int(f["roll"])] = true
		if rolls.size() < g.rolls_at_least:
			return false
	return true


## True once the hero has stood beside work spot `s`.
func visited_spot(s: Vector2i) -> bool:
	return _spots.has(s)


func _bump(key: StringName) -> void:
	_simple[key] = int(_simple.get(key, 0)) + 1


static func _combo_key(statuses: Array[StringName]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for s: StringName in statuses:
		parts.append(String(s))
	parts.sort()
	return ",".join(parts)


func _is_monster(u: Unit) -> bool:
	return u != null and u.team == Unit.Team.MONSTERS and u.kind == Unit.Kind.MONSTER


## Who unit `id` is to the beat: hero, ally, summon (the hero's own),
## monster or other.
func _role(id: int) -> StringName:
	if id < 0:
		return &"none"
	if id == hero_id:
		return &"hero"
	if id == ally_id:
		return &"ally"
	var u: Unit = battle.unit(id)
	if u == null:
		return &"none"
	if u.kind == Unit.Kind.MONSTER:
		return &"monster"
	if u.kind == Unit.Kind.SUMMON and u.owner_id == hero_id:
		return &"summon"
	return &"other"


func _count_events(e: BattleEvent) -> void:
	var tname: StringName = StringName(BattleEvent.Type.keys()[e.type])
	for g: RoadGoalData in beat.win + beat.gold:
		if g.counter != &"events" or g.event != tname:
			continue
		if g.key != &"" and e.key != g.key:
			continue
		if g.actor_role != &"" and _role(e.actor) != g.actor_role:
			continue
		if g.target_role != &"" and _role(e.target) != g.target_role:
			continue
		if e.amount < g.min_amount:
			continue
		_events[g] = int(_events.get(g, 0)) + 1


static func _snapshot(u: Unit) -> Dictionary:
	var out: Dictionary = {}
	for st: StringName in u.statuses:
		out[st] = maxi(1, u.stacks(st))
	return out


func _on_event(e: BattleEvent) -> void:
	_count_events(e)
	var T := BattleEvent.Type
	match e.type:
		T.BELL:
			if e.amount > 0:
				for w: RoadWaveData in beat.waves:
					if w.bell == e.amount:
						_place(w)
				_walk_ally()
		T.DICE_ROLLED:
			if e.actor == hero_id:
				_roll_no += 1
				if _loaded_groups.has(e.key):
					_loaded_groups.erase(e.key)
					_trigger(&"loaded_roll")
				if e.detail.split(",").has("blank"):
					_trigger(&"blank")
		T.FACE_ADDED:
			if e.actor == hero_id:
				_face_roll[e.amount] = _roll_no
		T.FACE_SOCKETED:
			if e.actor == hero_id:
				var me: Unit = hero()
				var f: Face = null
				for s: Face in me.hero.socketed:
					if s != null and s.uid == e.amount:
						f = s
				_pending_faces.append({"force": f.count(Face.FORCE) if f != null else 0, "roll": int(_face_roll.get(e.amount, 0))})
		T.FACE_UNSOCKETED:
			if e.actor == hero_id:
				_pending_faces.clear()
		T.CARD_PLAYED:
			if e.actor == hero_id:
				_last_play_tick = e.tick
				_plays.append({"card": e.key, "hits": {}, "kills": 0, "faces": _pending_faces.duplicate()})
				var card: CardData = _card(e.key)
				if card != null and not card.sockets.is_empty() and _pending_faces.is_empty():
					_trigger(&"empty_socket")
				_pending_faces.clear()
				if e.key == beat.hint_card:
					_trigger(&"card_played")
		T.CLASS_MOVE:
			if e.actor == hero_id:
				var out: bool = _danger.has(_last_hex) and not _hostile_hexes().has(e.hex)
				_moves.append({"move": e.key, "hits": {}, "out": out, "tick": e.tick})
				_trigger(&"move")
		T.GAUGE_MAXED:
			if e.actor == hero_id:
				_overheats.append({"key": e.key, "hits": {}, "tick": e.tick})
		T.DAMAGE:
			_on_damage(e)
		T.UNIT_DIED:
			if _role(e.target) == &"summon":
				_trigger(&"summon_lost")
			var idx: int = int(_last_hit.get(e.target, -1))
			if idx >= 0 and idx < _plays.size():
				_plays[idx]["kills"] = int(_plays[idx]["kills"]) + 1
			if _last_hero_hit.has(e.target):
				_kills.append(_last_hero_hit[e.target])
				_last_hero_hit.erase(e.target)
		T.CHARGE:
			if e.actor == hero_id:
				_bump(&"charges")
		T.WARD_GAINED:
			if e.actor == hero_id and e.target == hero_id and e.tick != _last_play_tick:
				_bump(&"covers")
		T.COOLDOWN_STARTED:
			var me: Unit = hero()
			if e.actor == hero_id and me != null and me.hero.is_bag(e.key):
				_bump(&"bag_reloads")
				_trigger(&"bag_empty")
		T.ANSWER:
			if e.actor == hero_id:
				_bump(&"answers")
				_trigger(&"answer")
		T.SKIDDED:
			_trigger(&"skid")
		T.BURST:
			_trigger(&"burst")
		T.PUSHED:
			if e.actor == hero_id:
				_trigger(&"hero_pushed")
		T.GAUGE_CHANGED:
			var me: Unit = hero()
			if e.actor == hero_id and me != null and beat.edge_hint != null and me.hero.gauge >= beat.edge_hint.status_stacks:
				_trigger(&"gauge")
		T.BUMPED:
			if e.key == &"skid":
				_bump(&"skid_hits")
		T.TELEGRAPH_RESOLVED:
			if _covering.has(e.amount):
				_covering.erase(e.amount)
				var me: Unit = hero()
				if me != null and not e.hexes.has(me.hex):
					_bump(&"dodged")
		T.TELEGRAPH_CANCELLED:
			_covering.erase(e.amount)
		T.STATUS_APPLIED:
			var u: Unit = battle.unit(e.target)
			if _is_monster(u) and beat.edge_hint != null and e.key == beat.edge_hint.status_id and u.stacks(e.key) >= beat.edge_hint.status_stacks:
				_trigger(&"status")
			if _is_monster(u):
				for g: RoadGoalData in beat.win + beat.gold:
					if g.counter != &"status_combo" or g.statuses.is_empty():
						continue
					var all: bool = true
					for s: StringName in g.statuses:
						if not u.statuses.has(s):
							all = false
					if all:
						var k: String = _combo_key(g.statuses)
						var seen: Dictionary = _combos.get(k, {})
						if not seen.has(u.id):
							seen[u.id] = true
							_combos[k] = seen
							_trigger(&"status_combo")


func _on_damage(e: BattleEvent) -> void:
	var target: Unit = battle.unit(e.target)
	if e.target == hero_id:
		var src: Unit = battle.unit(e.actor)
		if _is_monster(src):
			_trigger(&"hit_in_telegraph")
		return
	if ally_id >= 0 and e.target == ally_id and e.amount > 0:
		_ally_hurt = true
		return
	if not _is_monster(target):
		return
	var snap: Dictionary = _snapshot(target)
	if e.source_hero == hero_id or (e.actor == hero_id and e.source_hero < 0):
		var me: Unit = hero()
		var row: Dictionary = {"card": e.source_card, "enemy": target.enemy.id if target.enemy != null else &"", "amount": e.amount, "statuses": snap, "gauge": me.hero.gauge if me != null else 0}
		_hits.append(row)
		_last_hero_hit[e.target] = row
	else:
		_last_hero_hit.erase(e.target)
	if e.source_hero == hero_id and e.source_card != &"":
		for i: int in range(_plays.size() - 1, -1, -1):
			if _plays[i]["card"] == e.source_card:
				(_plays[i]["hits"] as Dictionary)[e.target] = snap
				_last_hit[e.target] = i
				break
		return
	_last_hit.erase(e.target)
	if e.actor != hero_id:
		return
	if not _overheats.is_empty():
		var o: Dictionary = _overheats.back()
		if int(o["tick"]) == e.tick and o["key"] == e.key:
			(o["hits"] as Dictionary)[e.target] = true
			return
	if not _moves.is_empty():
		var m: Dictionary = _moves.back()
		if int(m["tick"]) == e.tick:
			(m["hits"] as Dictionary)[e.target] = true


func _card(id: StringName) -> CardData:
	var me: Unit = hero()
	if me == null:
		return null
	for c: CardData in me.hero.class_data.keepsakes + me.hero.class_data.deck:
		if c != null and c.id == id:
			return c
	return null


func _hostile_hexes() -> Dictionary:
	var out: Dictionary = {}
	for it: Intent in battle.intents:
		if battle.hostile(it):
			for h: Vector2i in battle.intent_hexes(it):
				out[h] = true
	return out


## Spots stood beside, telegraphs covering the hero, and where the hero stood.
func _track() -> void:
	var me: Unit = hero()
	if me == null:
		return
	for s: Vector2i in beat.spots:
		if HexCoord.distance_v(s, me.hex) == 1:
			_spots[s] = true
	var mine: int = 0
	for v: Unit in battle.units:
		if v.alive and v.kind == Unit.Kind.SUMMON and v.owner_id == hero_id and v.id != ally_id:
			mine += 1
	_most_summons = maxi(_most_summons, mine)
	_danger = _hostile_hexes()
	for it: Intent in battle.intents:
		if battle.hostile(it) and battle.intent_hexes(it).has(me.hex):
			_covering[it.uid] = true
	_last_hex = me.hex


## The neighbour walks one hex along their path each Bell; the last hex is
## their door. The carter throws a flask at every Bell, then walks on to
## their stop.
func _walk_ally() -> void:
	var a: Unit = ally()
	if a == null or not a.alive:
		return
	if _ally_flask > 0:
		_throw_flask(a)
	if _ally_home:
		return
	var last: int = beat.ally_path.size() - 1 if _ally_stop < 0 else mini(_ally_stop, beat.ally_path.size() - 1)
	if _ally_step < last:
		var next: Vector2i = beat.ally_path[_ally_step + 1]
		if battle.board.is_free(a, next):
			battle.relocate(a, next)
			_ally_step += 1
	if _ally_step >= last:
		_ally_home = true


## The carter's flask (out-the-door.md beat 6): `_ally_flask` damage to every
## unit within 1 of the monster nearest the carter, the hero included.
func _throw_flask(a: Unit) -> void:
	var near: Unit = null
	for m: Unit in battle.monsters():
		if near == null or HexCoord.distance_v(m.hex, a.hex) < HexCoord.distance_v(near.hex, a.hex):
			near = m
	if near == null:
		return
	var at: Vector2i = near.hex
	for v: Unit in battle.units.duplicate():
		if v.alive and v.on_board() and v != a and HexCoord.distance_v(v.hex, at) <= 1:
			battle.scripted_damage(a, v, _ally_flask)
