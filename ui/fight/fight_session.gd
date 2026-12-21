class_name FightSession
extends RefCounted
## One fight as the fight screen sees it: the core Battle, the local hero,
## real time turned into whole ticks, and the events not yet shown.
## Every player action goes in as a BattleCommand; nothing here decides rules.
##
## Solo, the session steps its own Battle. In a network game (`over_net`) the
## Battle is the NetSession's: the host's session steps it through
## `NetSession.pump_tick` (the same loop, so solo and multiplayer run the same
## way) and its commands join the host's queue; a client's session never
## steps, its commands go to the host, and the host's state arrives in the
## same Battle.

const RULES_PATH: String = "res://data/rules/core_rules.tres"
const ENCOUNTER_PATH: String = "res://data/encounters/standard.tres"

var battle: Battle
var hero_id: int = -1
## The local player's id (solo play is the host, player 0).
var player_id: int = 0
## The network session in a shared fight, or null solo.
var net: NetSession
var _carry: float = 0.0
var _seen: int = 0


static func create(class_data: ClassData, rng_seed: int, fathom: int = 0, modifiers: Array[ModifierData] = [], encounter: EncounterData = null, rules: RulesData = null, start_hp: int = -1, hero_rng_seed: int = -1) -> FightSession:
	var setup: BattleSetup = BattleSetup.new()
	setup.rules = rules if rules != null else load(RULES_PATH) as RulesData
	setup.encounter = encounter if encounter != null else load(ENCOUNTER_PATH) as EncounterData
	setup.fathom = fathom
	setup.modifiers = modifiers
	setup.rng_seed = rng_seed
	setup.hero_rng_seed = hero_rng_seed
	if setup.encounter != null and setup.encounter.rhythm:
		setup.max_seconds = 480.0
		setup.brass_early = setup.encounter.brass_early
		setup.weight_signs_set = setup.encounter.weight_signs_set
	var hero: HeroSetup = setup.add_hero(class_data, 0)
	hero.start_hp = start_hp
	setup.host_player_id = 0
	var s: FightSession = FightSession.new()
	s.battle = Battle.new(setup)
	s.hero_id = s.battle.heroes()[0].id
	return s


## A session over a Battle built elsewhere (a Road at Dusk beat's RoadRunner).
static func wrap(p_battle: Battle, p_hero_id: int) -> FightSession:
	var s: FightSession = FightSession.new()
	s.battle = p_battle
	s.hero_id = p_hero_id
	return s


## The shared fight `net` holds, for the hero this peer owns. Null when the
## session has no fight or this peer owns no hero in it.
static func over_net(p_net: NetSession) -> FightSession:
	if p_net == null or p_net.battle == null or p_net.my_player_id < 0:
		return null
	var s: FightSession = FightSession.new()
	s.net = p_net
	s.battle = p_net.battle
	s.player_id = p_net.my_player_id
	for u: Unit in s.battle.heroes():
		if u.hero != null and u.hero.player_id == s.player_id:
			s.hero_id = u.id
	if s.hero_id < 0:
		return null
	return s


## True for a client in a shared fight: the host's state drives the Battle.
func is_mirror() -> bool:
	return net != null and net.role == NetSession.Role.CLIENT


func hero() -> Unit:
	return battle.unit(hero_id)


func tick_seconds() -> float:
	return 1.0 / float(battle.rules.tick_rate)


func seconds(ticks: int) -> float:
	return float(ticks) / float(battle.rules.tick_rate)


## Turns `delta` real seconds into ticks (carrying the remainder) and runs
## them, at most `max_steps` per call so a long frame cannot stall the game.
## This is the one place game speed applies (docs/design/game-speed.md):
## real time is scaled to simulated time before it becomes ticks.
func advance(delta: float, max_steps: int = 8) -> int:
	if is_mirror():
		return 0
	_carry += delta * battle.effective_speed_percent() / float(GameSpeed.FULL)
	var dt: float = tick_seconds()
	var n: int = 0
	while _carry >= dt and n < max_steps and not battle.ended:
		_carry -= dt
		step_once()
		n += 1
	if n == max_steps:
		_carry = 0.0
	return n


## One tick: the Battle steps (solo), or the host's NetSession runs its tick
## and sends it to the clients. Does nothing on a client.
func step_once() -> void:
	if battle.ended:
		return
	if net == null:
		battle.step()
	elif net.role == NetSession.Role.HOST:
		net.pump_tick()


## Checks `cmd` with the core and submits it if valid. Returns "" when
## submitted, otherwise the core's reason. In a shared fight the command goes
## to the host, which submits it on its next tick.
func send(cmd: BattleCommand) -> String:
	var why: String = battle.check_command(cmd)
	if why.is_empty():
		if net != null:
			net.submit(cmd)
		else:
			battle.submit(cmd)
	return why


## Solo: change the game speed at once (pause menu). Returns "" or the reason.
func set_speed(percent: int) -> String:
	return send(BattleCommand.set_speed(player_id, percent, true))


func pause() -> String:
	return send(BattleCommand.pause_by(player_id))


func resume() -> String:
	return send(BattleCommand.pause_by(player_id, true))


## Events since the last call.
func take_events() -> Array[BattleEvent]:
	var out: Array[BattleEvent] = battle.events.slice(_seen)
	_seen = battle.events.size()
	return out


## End-of-fight numbers for the result screen.
func stats() -> Dictionary:
	var r: Dictionary = battle.result()
	var rows: Array = r["heroes"]
	var row: Dictionary = rows[0] if not rows.is_empty() else {}
	for item: Variant in rows:
		if int((item as Dictionary).get("player", -1)) == player_id:
			row = item
			break
	return {
		"outcome": battle.outcome,
		"seconds": float(r["seconds"]),
		"hp_lost": int(row.get("damage_taken", 0)),
		"cards_played": int(row.get("cards_played", 0)),
		"damage_dealt": int(row.get("damage_dealt", 0)),
		"monsters_killed": int((r["monsters"] as Dictionary)["killed"]),
		"result": r,
	}
