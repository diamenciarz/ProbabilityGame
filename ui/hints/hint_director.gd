class_name HintDirector
extends RefCounted
## Edge hints for one local player (first-night.md 2). Pure logic: it reads the
## Battle's events and state and never changes the Battle, so the host's
## simulation and the state hash never see it. It decides which HintData shows
## and when; HintView only draws `current`.
##
## The fight screen feeds it every event (`on_event`), every aim preview
## (`note_aim`, `end_aim`) and calls `update` once per frame after the events.
## Shows, retire progress, retired hints and `lessons_done` live in the local
## player's UnlockState, so each player in co-op has their own.

const MODE_ALL: String = "All"
const MODE_NEW: String = "New only"
const MODE_OFF: String = "Off"
const DATA_DIR: String = "res://data/hints"
## A hint fades after this long unless it retires first.
const SHOW_SECONDS: float = 6.0
## A hint that waits behind another is dropped once this many Bells pass.
const PENDING_BELLS: int = 1
## What HintData may name (hint_data.gd explains each). Tests check every
## resource in data/hints against these.
const TRIGGERS: Array[StringName] = [&"intent_declared", &"intent_landed", &"aiming", &"status_stacks", &"move_ready", &"parried", &"shell_reflect", &"recoil_hurt", &"heavy_declared"]
const CONDITIONS: Array[StringName] = [&"covers_you", &"first_of_fight", &"took_damage", &"hand_locked_at_declare", &"would_answer", &"beside_status", &"move_ready_no_answer", &"monster_in_intent", &"ally_outlined", &"self_outlined", &"enemy_lane", &"gauge_at_most", &"ready_socket_card", &"no_ward", &"call_the_deep", &"downbeat"]
const RETIRES: Array[StringName] = [&"none", &"escaped_intent", &"with_hint", &"answers", &"bells_ready", &"burst_hits", &"moves_out", &"turnabout", &"clean_aims", &"safe_self_aims", &"skid", &"card_hits", &"heavy_soaked", &"spawn_denied", &"downbeat_hit"]
const POINTERS: Array[StringName] = [&"intent_badge", &"bell_dial", &"aim_half_mark", &"hand", &"unit", &"move_button", &"turnabout_arrow", &"ally", &"hero", &"lane_hex", &"gauge", &"order_badge", &"guard_icon", &"shell_number", &"faded_face", &"hp"]
## "No hex" for the hex queries below.
const NOWHERE: Vector2i = Vector2i(-9999, -9999)


## One hint on screen or waiting: the data and what it points at.
class Shown:
	var data: HintData
	var tick: int = 0
	var bell: int = 0
	## The unit it points at (-1 = none) and the hex (when `has_hex`).
	var unit_id: int = -1
	var hex: Vector2i = Vector2i.ZERO
	var has_hex: bool = false
	var slot: int = -1


## A declared telegraph the director follows until it resolves.
class Tracked:
	var uid: int = 0
	var owner: int = -1
	var intent_id: StringName = &""
	var covered: bool = false
	var locked: bool = false
	var heavy: bool = false
	var damage: int = 0
	var hex: Vector2i = Vector2i.ZERO
	var resolved: bool = false
	var hit: bool = false
	var taken: int = 0


var hints: Array[HintData] = []
var profile: UnlockState
var mode: String = MODE_NEW
var hero_id: int = -1
## Night 1 lesson hints are on (a campaign Night 1 fight). Reactive hints show
## in any fight.
var lessons: bool = false
## The Night's tides in order, and the tide being fought.
var tide_order: PackedStringArray = PackedStringArray()
var tide: StringName = &""
var current: Shown
var pending: Array[Shown] = []
## Every hint shown this fight, in order (tests and telemetry).
var shown_log: Array[StringName] = []

var _fight_shows: Dictionary = {}
var _last_show_bell: int = -1000000
var _tracked: Dictionary[int, Tracked] = {}
var _first_cover_seen: bool = false
var _bell_streak: int = 0
var _last_moves: int = -1
var _last_hex: Vector2i = Vector2i.ZERO
var _last_hostile: Dictionary = {}
var _burst_hits: Dictionary = {}
var _card_hits: Dictionary = {}
var _skid_tick: int = -1
var _aim_active: bool = false
var _aim_saw_ally: bool = false
var _aim_saw_self: bool = false
var _aim_last: AimPreview
var _dirty: bool = false


func _init(p_hints: Array[HintData], p_profile: UnlockState, p_mode: String, p_hero_id: int) -> void:
	hints = p_hints
	profile = p_profile if p_profile != null else UnlockState.new()
	mode = p_mode if p_mode in [MODE_ALL, MODE_NEW, MODE_OFF] else MODE_NEW
	hero_id = p_hero_id


## Every HintData under data/hints, sorted by id.
static func load_all(dir: String = DATA_DIR) -> Array[HintData]:
	var out: Array[HintData] = []
	for f: String in ResourceLoader.list_directory(dir):
		if not f.ends_with(".tres"):
			continue
		var h: HintData = load(dir.path_join(f)) as HintData
		if h != null:
			out.append(h)
	out.sort_custom(func(a: HintData, b: HintData) -> bool: return String(a.id) < String(b.id))
	return out


func find(id: StringName) -> HintData:
	for h: HintData in hints:
		if h.id == id:
			return h
	return null


## True once the profile changed (shows, progress, retirements): save it.
func take_dirty() -> bool:
	var d: bool = _dirty
	_dirty = false
	return d


## Tap on the hint: it goes away (and counts as shown).
func dismiss() -> void:
	current = null


# --- Feeding -------------------------------------------------------------


func on_event(e: BattleEvent, b: Battle) -> void:
	var T := BattleEvent.Type
	var me: Unit = b.unit(hero_id)
	if me == null:
		return
	match e.type:
		T.TELEGRAPH_STARTED:
			_on_declared(e, b, me)
		T.TELEGRAPH_RESOLVED:
			var tr: Tracked = _tracked.get(e.amount, null)
			if tr != null:
				tr.resolved = true
		T.TELEGRAPH_CANCELLED:
			var tr: Tracked = _tracked.get(e.amount, null)
			if tr != null:
				_tracked.erase(e.amount)
				if tr.covered and e.key == &"owner died":
					_progress(&"escaped_intent", b)
		T.DAMAGE:
			_on_damage(e, b, me)
		T.BURST:
			var u: Unit = b.unit(e.target)
			if u != null and u.kind != Unit.Kind.SUMMON and u.team == Unit.Team.MONSTERS:
				_burst_hits[e.tick] = _burst_hits.get(e.tick, {})
		T.PARRIED:
			if e.target == hero_id:
				_fire(&"parried", b, {"unit": e.actor})
		T.TELEGRAPH_ANSWERED:
			if e.actor == hero_id:
				_progress(&"answers", b)
		T.TURNABOUT:
			if e.target == hero_id:
				_progress(&"turnabout", b)
		T.SKIDDED:
			if e.target == hero_id:
				_skid_tick = e.tick
		T.BUMPED:
			if e.key == &"skid" and e.tick == _skid_tick:
				_progress(&"skid", b)
		T.TELEGRAPH_ROTATED:
			if e.actor == hero_id and e.tick == _skid_tick and _rotated_onto_monster(e, b):
				_progress(&"skid", b)
		T.STATUS_APPLIED:
			var u: Unit = b.unit(e.target)
			if u != null and u.team == Unit.Team.MONSTERS and u.statuses.has(e.key):
				_fire(&"status_stacks", b, {"unit": u.id, "status": e.key, "stacks": u.statuses[e.key].stacks})
		T.BELL:
			_bell_streak = _bell_streak + 1 if me.hero != null and not me.hero.hand.playable().is_empty() else 0
			_progress_to(&"bells_ready", _bell_streak, b)
			_fire(&"move_ready", b, {})
		T.HALF_BELL:
			_fire(&"move_ready", b, {})
		T.COOLDOWN_READY:
			if e.actor == hero_id and e.key == &"move":
				_fire(&"move_ready", b, {})
		T.WAVE_ADVANCED:
			tide = e.key


## The aim preview for the card being aimed (or hovered). Call whenever it
## changes; `end_aim` when the aim ends.
func note_aim(b: Battle, p: AimPreview) -> void:
	var me: Unit = b.unit(hero_id)
	if me == null or p == null:
		return
	_aim_active = true
	_aim_last = p
	var ally: Vector2i = _ally_hex(p, me)
	if ally != me.hex:
		_aim_saw_ally = true
	var self_hit: bool = _hurts_self(p, me)
	if self_hit:
		_aim_saw_self = true
	_fire(&"aiming", b, {"preview": p, "ally_hex": ally, "self": self_hit})


## The aim ended: `played` is true when the card was sent, false when cancelled.
func end_aim(b: Battle, played: bool) -> void:
	if not _aim_active:
		return
	var me: Unit = b.unit(hero_id)
	if me != null:
		if _aim_saw_ally and (not played or _aim_last == null or _ally_hex(_aim_last, me) == me.hex):
			_progress(&"clean_aims", b)
		if _aim_saw_self and (not played or _aim_last == null or not _hurts_self(_aim_last, me)):
			_progress(&"safe_self_aims", b)
	_aim_active = false
	_aim_saw_ally = false
	_aim_saw_self = false
	_aim_last = null


## Once per frame, after the frame's events: resolves what needs the whole
## tick (who a telegraph hit, burst and card hit counts, Moves), fades the
## current hint and shows a waiting one.
func update(b: Battle) -> void:
	var me: Unit = b.unit(hero_id)
	if me == null:
		return
	_finish_resolved(b, me)
	if b._night5 != null and b._night5.spawn_denied:
		_progress(&"spawn_denied", b)
	if b._night5 != null and b._night5.downbeat_hit_monster:
		_progress(&"downbeat_hit", b)
	_count_hits(b)
	_check_moves(b, me)
	var rate: int = b.clock.tick_rate if b.clock != null else 30
	if current != null and b.tick - current.tick >= int(SHOW_SECONDS * rate):
		current = null
	var keep: Array[Shown] = []
	for s: Shown in pending:
		if b.bell_index <= s.bell + PENDING_BELLS and _can_show(s.data, b):
			keep.append(s)
	pending = keep
	if current == null and not pending.is_empty() and _last_show_bell != b.bell_index:
		_show(pending.pop_front(), b)


## The hand card to pulse for an open class lesson (first-night.md 2.4), or "".
func pulse_card(b: Battle) -> StringName:
	var me: Unit = b.unit(hero_id)
	if me == null or me.hero == null or mode == MODE_OFF:
		return &""
	for h: HintData in hints:
		if h.pulse_card == &"" or not _can_show(h, b, false):
			continue
		if me.hero.gauge < h.pulse_gauge_min or _adjacent_monsters(b, me.hex) < h.pulse_adjacent:
			continue
		if me.hero.hand.find_slot(h.pulse_card) >= 0:
			return h.pulse_card
	return &""


# --- Triggers ------------------------------------------------------------


func _on_declared(e: BattleEvent, b: Battle, me: Unit) -> void:
	var it: Intent = null
	for cand: Intent in b.intents:
		if cand.owner_id == e.actor and cand.data.id == e.key and cand.declared_tick == e.tick:
			it = cand
	if it == null or not b.hostile(it):
		return
	var tr: Tracked = Tracked.new()
	tr.uid = it.uid
	tr.owner = it.owner_id
	tr.intent_id = it.data.id
	tr.covered = me.on_board() and e.hexes.has(me.hex)
	tr.locked = me.hero != null and me.hero.hand.playable().is_empty()
	tr.heavy = it.data.speed == IntentData.Speed.SLOW
	tr.damage = it.damage
	var owner: Unit = b.unit(it.owner_id)
	tr.hex = owner.hex if owner != null else (e.hexes[0] if not e.hexes.is_empty() else Vector2i.ZERO)
	_tracked[it.uid] = tr
	var first: bool = tr.covered and not _first_cover_seen
	if tr.covered:
		_first_cover_seen = true
	var ctx: Dictionary = {"intent": it, "tracked": tr, "first": first, "hexes": e.hexes, "hex": tr.hex, "unit": it.owner_id}
	_fire(&"intent_declared", b, ctx)
	if tr.heavy:
		_fire(&"heavy_declared", b, ctx)


func _on_damage(e: BattleEvent, b: Battle, me: Unit) -> void:
	if e.target == hero_id:
		if e.key == &"recoil" and e.amount > 0:
			_fire(&"recoil_hurt", b, {"absorbed": e.detail.begins_with("absorbed=")})
		elif e.key == &"barnacle":
			_fire(&"shell_reflect", b, {"unit": e.actor})
		for tr: Tracked in _tracked.values():
			if tr.resolved and tr.owner == e.actor and tr.intent_id == e.key:
				tr.hit = true
				tr.taken += e.amount
		return
	var v: Unit = b.unit(e.target)
	if v == null or v.team != Unit.Team.MONSTERS:
		return
	if e.key == &"burst" and _burst_hits.has(e.tick):
		var d: Dictionary = _burst_hits[e.tick]
		d[e.target] = true
	if e.source_card != &"" and e.source_hero == hero_id:
		var k: String = "%d:%s" % [e.tick, e.source_card]
		var d2: Dictionary = _card_hits.get(k, {})
		d2[e.target] = true
		_card_hits[k] = d2


func _finish_resolved(b: Battle, me: Unit) -> void:
	for uid: int in _tracked.keys():
		var tr: Tracked = _tracked[uid]
		if not tr.resolved:
			continue
		_tracked.erase(uid)
		if not tr.covered:
			continue
		if tr.hit:
			_fire(&"intent_landed", b, {"tracked": tr, "hex": tr.hex, "unit": tr.owner})
		else:
			_progress(&"escaped_intent", b)
		if tr.heavy and tr.taken * 2 <= tr.damage:
			_progress(&"heavy_soaked", b)


func _count_hits(b: Battle) -> void:
	for t: int in _burst_hits:
		var d: Dictionary = _burst_hits[t]
		for h: HintData in hints:
			if h.retire == &"burst_hits" and d.size() >= h.retire_hits:
				_retire(h, b)
	_burst_hits.clear()
	for k: String in _card_hits:
		var card: StringName = StringName(k.get_slice(":", 1))
		var d: Dictionary = _card_hits[k]
		for h: HintData in hints:
			if h.retire == &"card_hits" and h.retire_card == card and d.size() >= h.retire_hits:
				_retire(h, b)
	_card_hits.clear()


func _check_moves(b: Battle, me: Unit) -> void:
	var now_hostile: Dictionary = _hostile_hexes(b)
	var moves: int = me.hero.moves if me.hero != null else 0
	if _last_moves >= 0 and moves > _last_moves and _last_hostile.has(_last_hex) and not now_hostile.has(me.hex):
		_progress(&"moves_out", b)
	_last_moves = moves
	_last_hex = me.hex
	_last_hostile = now_hostile


func _fire(trigger: StringName, b: Battle, ctx: Dictionary) -> void:
	for h: HintData in hints:
		if h.trigger != trigger or not _can_show(h, b):
			continue
		var s: Shown = _conditions(h, b, ctx)
		if s != null:
			_offer(s, b)


## Whether `h` may show now for this player, ignoring what is on screen.
func _can_show(h: HintData, b: Battle, count_shows: bool = true) -> bool:
	if mode == MODE_OFF:
		return false
	if not h.reactive and not _tide_ok(h):
		return false
	var me: Unit = b.unit(hero_id)
	if h.class_id != &"" and (me == null or me.hero == null or me.hero.class_data.id != h.class_id):
		return false
	var party: int = b.heroes().size()
	if h.party_only and party < 2:
		return false
	if h.solo_only and party != 1:
		return false
	if mode == MODE_NEW:
		if profile.hint_retired(String(h.id)) or (h.lesson != &"" and profile.lesson_done(String(h.lesson))):
			return false
		if count_shows and profile.hint_shows_of(String(h.id)) >= h.max_shows:
			return false
	elif count_shows and int(_fight_shows.get(h.id, 0)) >= h.max_shows:
		return false
	return true


func _tide_ok(h: HintData) -> bool:
	if not lessons:
		return false
	if h.from_tide == &"":
		return true
	var want: int = tide_order.find(String(h.from_tide))
	var now: int = tide_order.find(String(tide))
	return want >= 0 and now >= want


## The hint to show when every condition of `h` holds, else null.
func _conditions(h: HintData, b: Battle, ctx: Dictionary) -> Shown:
	var me: Unit = b.unit(hero_id)
	var s: Shown = Shown.new()
	s.data = h
	if ctx.has("unit"):
		s.unit_id = int(ctx["unit"])
	if ctx.has("hex"):
		s.hex = ctx["hex"]
		s.has_hex = true
	var tr: Tracked = ctx.get("tracked", null)
	var p: AimPreview = ctx.get("preview", null)
	if h.trigger == &"status_stacks" and (ctx.get("status", &"") != h.status_id or int(ctx.get("stacks", 0)) < h.status_stacks):
		return null
	if h.trigger == &"move_ready" and not _move_ready(b, me, h.move_id):
		return null
	if p != null:
		s.hex = p.hex
		s.has_hex = true
		s.slot = p.slot
	for c: StringName in h.conditions:
		match c:
			&"covers_you":
				if tr == null or not tr.covered:
					return null
			&"first_of_fight":
				if not bool(ctx.get("first", false)):
					return null
			&"took_damage":
				if tr == null or tr.taken <= 0:
					return null
			&"hand_locked_at_declare":
				if tr == null or not tr.locked:
					return null
			&"would_answer":
				if p == null or not _would_answer(b, me, p):
					return null
			&"beside_status":
				var u: Unit = b.unit(s.unit_id)
				if u == null or not _hero_beside(b, u.hex):
					return null
			&"move_ready_no_answer":
				if not _move_ready(b, me, &"") or _any_answer_ready(b, me):
					return null
			&"monster_in_intent":
				var it: Intent = ctx.get("intent", null)
				var victim: Vector2i = _monster_in(b, it, ctx.get("hexes", []))
				if victim == NOWHERE:
					return null
				s.hex = victim
				s.has_hex = true
			&"ally_outlined":
				var ah: Vector2i = ctx.get("ally_hex", me.hex)
				if ah == me.hex:
					return null
				var ally: Unit = b.board.unit_at(ah)
				s.unit_id = ally.id if ally != null else -1
				s.hex = ah
			&"self_outlined":
				if not bool(ctx.get("self", false)):
					return null
				s.unit_id = hero_id
			&"enemy_lane":
				var lane: Vector2i = _lane_hex(b, me, h.enemy_id)
				if lane == NOWHERE:
					return null
				s.hex = lane
				s.has_hex = true
			&"gauge_at_most":
				if me.hero == null or me.hero.gauge > h.condition_amount:
					return null
			&"ready_socket_card":
				if not _ready_socket_card(me):
					return null
			&"no_ward":
				if bool(ctx.get("absorbed", false)):
					return null
			&"call_the_deep":
				var called: Intent = ctx.get("intent", null)
				if called == null or called.data == null or called.data.id != &"call_the_deep":
					return null
			&"downbeat":
				var beat: Intent = ctx.get("intent", null)
				if beat == null or beat.data == null or beat.data.id != &"precentor_downbeat":
					return null
			_:
				push_warning("HintData %s: unknown condition %s" % [h.id, c])
				return null
	return s


func _offer(s: Shown, b: Battle) -> void:
	if current != null and current.data == s.data:
		return
	if current != null or _last_show_bell == b.bell_index:
		for p: Shown in pending:
			if p.data == s.data:
				return
		s.bell = b.bell_index
		pending.append(s)
		return
	_show(s, b)


func _show(s: Shown, b: Battle) -> void:
	s.tick = b.tick
	s.bell = b.bell_index
	current = s
	_last_show_bell = b.bell_index
	_fight_shows[s.data.id] = int(_fight_shows.get(s.data.id, 0)) + 1
	profile.count_hint_show(String(s.data.id))
	shown_log.append(s.data.id)
	_dirty = true


# --- Retire --------------------------------------------------------------


func _progress(kind: StringName, b: Battle, n: int = 1) -> void:
	for h: HintData in hints:
		if h.retire != kind or profile.hint_retired(String(h.id)):
			continue
		var done: int = profile.add_hint_progress(String(h.id), n)
		_dirty = true
		if done >= h.retire_count:
			_retire(h, b)


## Progress that must be reached in one run (Bells in a row): sets it.
func _progress_to(kind: StringName, value: int, b: Battle) -> void:
	for h: HintData in hints:
		if h.retire == kind and not profile.hint_retired(String(h.id)) and value >= h.retire_count:
			_retire(h, b)


func _retire(h: HintData, b: Battle) -> void:
	if profile.hint_retired(String(h.id)):
		return
	profile.retire_hint(String(h.id), String(h.lesson))
	_dirty = true
	if current != null and current.data == h:
		current = null
	var keep: Array[Shown] = []
	for s: Shown in pending:
		if s.data != h:
			keep.append(s)
	pending = keep
	for other: HintData in hints:
		if other.retire == &"with_hint" and other.retire_with == h.id:
			_retire(other, b)


# --- Queries (read the Battle only) ---------------------------------------


func _hostile_hexes(b: Battle) -> Dictionary:
	var out: Dictionary = {}
	for it: Intent in b.intents:
		if b.hostile(it):
			for hx: Vector2i in b.intent_hexes(it):
				out[hx] = true
	return out


func _would_answer(b: Battle, me: Unit, p: AimPreview) -> bool:
	if p.card == null or not p.aimed or not p.reason.is_empty() or not b.answer_eligible(me, p.card):
		return false
	var hostile: Dictionary = _hostile_hexes(b)
	for hx: Vector2i in p.hit_hexes:
		if hostile.has(hx):
			return true
	return false


func _any_answer_ready(b: Battle, me: Unit) -> bool:
	if me.hero == null:
		return false
	for card: CardData in me.hero.hand.playable():
		if b.answer_eligible(me, card):
			return true
	return false


func _move_ready(b: Battle, me: Unit, move_id: StringName) -> bool:
	if me == null or me.hero == null or not me.active():
		return false
	var mo: MoveOption = b.move_option(me)
	if mo == null or not mo.reason.is_empty():
		return false
	return move_id == &"" or mo.id == move_id


func _ally_hex(p: AimPreview, me: Unit) -> Vector2i:
	for hx: Vector2i in p.friendly_hexes:
		if hx != me.hex:
			return hx
	return me.hex


func _hurts_self(p: AimPreview, me: Unit) -> bool:
	if p.friendly_hexes.has(me.hex):
		return true
	for c: AimPreview.DrawbackCost in p.drawbacks:
		if not c.free and c.data != null and (c.data.kind == DrawbackData.Kind.RECOIL or c.data.kind == DrawbackData.Kind.BACKFIRE):
			return true
	return false


func _monster_in(b: Battle, it: Intent, hexes: Array) -> Vector2i:
	if it == null or it.canal:
		return NOWHERE
	for hx: Vector2i in hexes:
		var v: Unit = b.board.unit_at(hx)
		if v != null and v.id != it.owner_id and v.team == Unit.Team.MONSTERS and v.on_board():
			return hx
	return NOWHERE


func _hero_beside(b: Battle, hx: Vector2i) -> bool:
	for u: Unit in b.heroes():
		if u.active() and u.on_board() and HexCoord.distance_v(u.hex, hx) == 1:
			return true
	return false


func _adjacent_monsters(b: Battle, hx: Vector2i) -> int:
	var n: int = 0
	for i: int in 6:
		var v: Unit = b.board.unit_at(hx + HexCoord.DIRECTIONS[i])
		if v != null and v.team == Unit.Team.MONSTERS and v.on_board():
			n += 1
	return n


## A free hex between the hero and a monster of `enemy_id` two hexes away
## (the one hex it must cross to reach the hero).
func _lane_hex(b: Battle, me: Unit, want: StringName) -> Vector2i:
	for m: Unit in b.monsters():
		if not m.on_board() or m.enemy == null or (want != &"" and m.enemy.id != want):
			continue
		if HexCoord.distance_v(m.hex, me.hex) != 2:
			continue
		for i: int in 6:
			var hx: Vector2i = me.hex + HexCoord.DIRECTIONS[i]
			if HexCoord.distance_v(hx, m.hex) == 1 and b.board.unit_at(hx) == null and not b.board.is_water(hx):
				return hx
	return NOWHERE


func _ready_socket_card(me: Unit) -> bool:
	if me.hero == null:
		return false
	for card: CardData in me.hero.hand.playable():
		if not card.sockets.is_empty():
			return true
	return false


func _rotated_onto_monster(e: BattleEvent, b: Battle) -> bool:
	for it: Intent in b.intents:
		if it.uid == e.amount:
			return _monster_in(b, it, b.intent_hexes(it)) != NOWHERE
	return false
