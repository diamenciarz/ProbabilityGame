class_name FightMoments
extends RefCounted
## What the night summary keeps from one fight (docs/campaign/first-night.md,
## sections 1.9 and 3.7): how many corrupted citizens were brought home, and
## the local hero's best moment. Read from a finished Battle's events; it
## changes nothing in the Battle.
##
## The best moment follows a fixed priority: the longest chain of the hero's
## pops (section 1.5), then the biggest Turnabout, then the most statuses on
## one monster, then the most HP saved by one Answer. A fight with none of
## them names how long the fight took.

## Corrupted citizens (section 1.9): beating one brings the person home.
const CITIZENS: Array[StringName] = [&"drowned_citizen", &"toll_taker", &"drayman", &"hush_acolyte", &"precentor"]
## Chain window when the feel tuning cannot be read (section 1.5).
const DEFAULT_CHAIN_MS: int = 1500

## Corrupted citizens beaten (not fled) in the fight.
var citizens: int = 0
## One line for the summary, such as "Answered the Lamprey with 2 s to spare".
var moment: String = ""
## Which rule chose `moment`: chain, turnabout, layered, answer or time.
var kind: StringName = &""


## The moments of `battle` for the hero `hero_id`. `chain_ms` is the pop chain
## window; -1 reads it from the game feel tuning.
static func of(battle: Battle, hero_id: int, chain_ms: int = -1) -> FightMoments:
	var m: FightMoments = FightMoments.new()
	if battle == null:
		return m
	if chain_ms < 0:
		var tuning: GameFeelTuning = GameFeelTuning.load_default()
		chain_ms = tuning.chain_window_ms if tuning != null and tuning.chain_window_ms > 0 else DEFAULT_CHAIN_MS
	var window: int = maxi(1, chain_ms * battle.rules.tick_rate / 1000)
	m.citizens = _citizens(battle)
	var chain: Array[String] = _longest_chain(battle, hero_id, window)
	if chain.size() >= 2:
		m.kind = &"chain"
		m.moment = "A chain of %d: %s" % [chain.size(), ", ".join(chain)]
		return m
	var turn: Dictionary = _biggest_turnabout(battle)
	if not turn.is_empty():
		m.kind = &"turnabout"
		var victims: int = int(turn["victims"])
		var onto: String = ("the " + str(turn["victim"])) if victims == 1 else "%d monsters" % victims
		m.moment = "Turned the %s onto %s for %d damage" % [turn["attacker"], onto, int(turn["damage"])]
		return m
	var layered: Dictionary = _most_statuses(battle, hero_id)
	if int(layered.get("count", 0)) >= 2:
		m.kind = &"layered"
		m.moment = "Layered %d statuses on the %s" % [int(layered["count"]), layered["name"]]
		return m
	var answer: Dictionary = _best_answer(battle, hero_id)
	if not answer.is_empty():
		m.kind = &"answer"
		m.moment = "Answered the %s with %s s to spare" % [answer["name"], _secs(float(answer["spare"]))]
		return m
	m.kind = &"time"
	var secs: int = int(float(battle.tick) / float(battle.rules.tick_rate))
	m.moment = "Held for %d:%02d" % [secs / 60, secs % 60]
	return m


static func _citizens(battle: Battle) -> int:
	var n: int = 0
	for e: BattleEvent in battle.events:
		if e.type != BattleEvent.Type.UNIT_DIED:
			continue
		var u: Unit = battle.unit(e.target)
		if u != null and u.enemy != null and CITIZENS.has(u.enemy.id):
			n += 1
	return n


## The hero's pops in order, cut into chains: a pop within `window` ticks of
## the last one continues the chain.
static func _longest_chain(battle: Battle, hero_id: int, window: int) -> Array[String]:
	var best: Array[String] = []
	var current: Array[String] = []
	var last: int = -1000000
	var held: Dictionary = {}  # monster id -> Dictionary of status ids
	for e: BattleEvent in battle.events:
		var pop: String = ""
		match e.type:
			BattleEvent.Type.ANSWER:
				if e.actor == hero_id:
					pop = "Answer"
			BattleEvent.Type.TURNABOUT:
				if e.target == hero_id:
					pop = "Turnabout"
			BattleEvent.Type.DOUBLES:
				if e.actor == hero_id:
					pop = "Doubles"
			BattleEvent.Type.JACKPOT:
				if e.actor == hero_id:
					pop = "Jackpot"
			BattleEvent.Type.GAUGE_MAXED:
				if e.actor == hero_id and e.key == &"boiler":
					pop = "Overheat"
			BattleEvent.Type.STATUS_APPLIED, BattleEvent.Type.STATUS_REMOVED:
				var before: int = _held_count(held, e.target)
				_track_status(battle, held, e)
				if e.type == BattleEvent.Type.STATUS_APPLIED and e.actor == hero_id and before == 2 and _held_count(held, e.target) == 3:
					pop = "Layered"
		if pop == "":
			continue
		if e.tick - last > window:
			current = []
		current.append(pop)
		last = e.tick
		if current.size() > best.size():
			best = current.duplicate()
	return best


## The monster intent that hurt the most other monsters at once: attacker and
## victim names, how many monsters it hit and the HP they lost.
static func _biggest_turnabout(battle: Battle) -> Dictionary:
	var best: Dictionary = {}
	var resolving: Dictionary = {}  # "tick/actor" -> row
	for e: BattleEvent in battle.events:
		if e.type == BattleEvent.Type.TELEGRAPH_RESOLVED:
			resolving["%d/%d" % [e.tick, e.actor]] = {"damage": 0, "victims": 0, "victim": "", "attacker": _name(battle, e.actor)}
		elif e.type == BattleEvent.Type.DAMAGE and e.amount > 0 and e.actor != e.target:
			var row: Variant = resolving.get("%d/%d" % [e.tick, e.actor], null)
			var victim: Unit = battle.unit(e.target)
			if row == null or victim == null or victim.kind != Unit.Kind.MONSTER:
				continue
			var r: Dictionary = row
			r["damage"] = int(r["damage"]) + e.amount
			r["victims"] = int(r["victims"]) + 1
			r["victim"] = _name(battle, e.target)
			if best.is_empty() or int(r["damage"]) > int(best["damage"]):
				best = r
	return best


## The most different statuses one monster held at once right after the hero
## applied one: {count, name}.
static func _most_statuses(battle: Battle, hero_id: int) -> Dictionary:
	var held: Dictionary = {}
	var best: Dictionary = {}
	for e: BattleEvent in battle.events:
		if e.type != BattleEvent.Type.STATUS_APPLIED and e.type != BattleEvent.Type.STATUS_REMOVED:
			continue
		_track_status(battle, held, e)
		if e.type == BattleEvent.Type.STATUS_APPLIED and e.actor == hero_id:
			var n: int = _held_count(held, e.target)
			if n > int(best.get("count", 0)):
				best = {"count": n, "name": _name(battle, e.target)}
	return best


## The hero's Answer that kept the most HP off: the damage of the telegraph it
## answered, and the seconds left before that telegraph would have landed.
static func _best_answer(battle: Battle, hero_id: int) -> Dictionary:
	var started: Dictionary = {}   # "owner/intent" -> damage of the latest declaration
	var answered: Dictionary = {}  # intent uid -> {tick, key}
	var best: Dictionary = {}
	for e: BattleEvent in battle.events:
		match e.type:
			BattleEvent.Type.TELEGRAPH_STARTED:
				started["%d/%s" % [e.actor, e.key]] = e.amount
			BattleEvent.Type.TELEGRAPH_ANSWERED:
				if e.actor == hero_id:
					answered[e.amount] = {"tick": e.tick, "key": e.key}
			BattleEvent.Type.TELEGRAPH_RESOLVED:
				if not answered.has(e.amount):
					continue
				var a: Dictionary = answered[e.amount]
				answered.erase(e.amount)
				var saved: int = int(started.get("%d/%s" % [e.actor, a["key"]], 0))
				var spare: float = float(e.tick - int(a["tick"])) / float(battle.rules.tick_rate)
				if saved > 0 and (best.is_empty() or saved > int(best["saved"]) or (saved == int(best["saved"]) and spare > float(best["spare"]))):
					best = {"saved": saved, "spare": spare, "name": _name(battle, e.actor)}
	return best


static func _track_status(battle: Battle, held: Dictionary, e: BattleEvent) -> void:
	var u: Unit = battle.unit(e.target)
	if u == null or u.kind != Unit.Kind.MONSTER:
		return
	var ids: Dictionary = held.get(e.target, {})
	if e.type == BattleEvent.Type.STATUS_REMOVED:
		ids.erase(e.key)
	else:
		var sd: StatusData = battle.rules.status(e.key)
		# Instant statuses (Lull, a turn) land and are gone: nothing is held.
		if sd == null or sd.instant or sd.delays_intents_bells > 0 or sd.rotates_aimed_steps != 0:
			return
		ids[e.key] = true
	held[e.target] = ids


static func _held_count(held: Dictionary, unit_id: int) -> int:
	return (held.get(unit_id, {}) as Dictionary).size()


static func _name(battle: Battle, unit_id: int) -> String:
	var u: Unit = battle.unit(unit_id)
	if u == null:
		return "monster"
	if u.enemy != null and u.enemy.display_name != "":
		return u.enemy.display_name
	return String(u.name)


static func _secs(s: float) -> String:
	var r: float = snappedf(s, 0.1)
	return str(int(r)) if is_equal_approx(r, roundf(r)) else str(r)
