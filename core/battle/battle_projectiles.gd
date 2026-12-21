class_name BattleProjectiles
extends RefCounted
## Hero projectiles (docs/rules/projectiles.md, section 5): a card with
## `projectile_range` launches a slow shot instead of hitting at once. Every
## shot steps one hex at 0.25 and 0.75 of each Bell, hits the first unit in
## its way with the card's effects, and is removed by a wall, the end of its
## range, or another shot it clashes with. A unit that enters a shot's hex is
## hit at once. Heat shots melt the butter on every hex they cross.
##
## Monster shots (projectiles 4.5): an intent with `projectile_range` rolls a
## shot down its facing when it resolves. It hits the first unit of any side
## with the intent's damage and push. A `reversible` shot (the Vat-Mother's
## kegs) is turned round once by a hero hit: a card play whose hexes take in
## the shot's hex, or a hero shot meeting it. Turned, it is the hero's shot;
## reaching its owner it deals `return_damage` and cancels the owner's live
## intents.

class Shot:
	var id: int = 0
	var caster_id: int = -1
	var card: CardData
	var slot: int = -1
	var ctx: Battle.PlayContext
	var hex: Vector2i = Vector2i.ZERO
	var direction: int = 0
	## Hexes it may still move after the muzzle.
	var steps_left: int = 0
	## Monster shots: the intent that rolled it, its damage and push, and
	## whether a hero turned it (and who).
	var intent: IntentData
	var damage: int = 0
	var push: int = 0
	var turned: bool = false
	var turned_by: int = -1

	func is_monster() -> bool:
		return intent != null

	func key() -> StringName:
		return intent.id if intent != null else (card.id if card != null else &"")


var battle: Battle
var live: Array[Shot] = []
## Shots waiting for their hero's Step (SocketData.launch_after_step).
var held: Array[Shot] = []
var next_id: int = 1


func _init(p_battle: Battle) -> void:
	battle = p_battle


## Why `u` cannot launch now, or "". Pure.
func refuse(u: Unit, ctx: Battle.PlayContext) -> String:
	if ctx.direction < 0:
		return "no direction"
	var n: int = 0
	for s: Shot in live + held:
		if s.caster_id == u.id:
			n += 1
	if n >= battle.rules.hero_projectiles_max:
		return "too many shots"
	var muzzle: Vector2i = _origin(u, ctx) + HexCoord.DIRECTIONS[ctx.direction]
	if battle.board.cell(muzzle) == Board.Cell.NONE or battle.board.is_solid(muzzle):
		return "no room"
	return ""


## The hex the shot is fired from: the player's anchor object when the play
## has one (Will-o'-the-Wick fires beside a lamp), else the player.
func _origin(u: Unit, ctx: Battle.PlayContext) -> Vector2i:
	var a: Unit = battle.unit(ctx.anchor_id) if ctx.anchor_id >= 0 else null
	return a.hex if a != null and a.alive else u.hex


## The shot appears on the hex beside `u` along ctx.direction. A unit there is
## hit at once; a shot already there clashes with it.
func launch(u: Unit, card: CardData, slot: int, ctx: Battle.PlayContext) -> void:
	var s: Shot = Shot.new()
	s.id = next_id
	next_id += 1
	s.caster_id = u.id
	s.card = card
	s.slot = slot
	s.ctx = ctx
	s.direction = ctx.direction
	s.hex = _origin(u, ctx) + HexCoord.DIRECTIONS[ctx.direction]
	s.steps_left = maxi(card.projectile_range - 1, 0)
	# A head start (SocketData.bonus_muzzle): it appears further along its line,
	# never past a wall, and its range still ends where it would have.
	for k: int in ctx.muzzle_bonus:
		var nxt: Vector2i = s.hex + HexCoord.DIRECTIONS[ctx.direction]
		if s.steps_left <= 0 or battle.board.cell(nxt) == Board.Cell.NONE or battle.board.is_solid(nxt):
			break
		s.hex = nxt
		s.steps_left -= 1
	live.append(s)
	var e: BattleEvent = battle._emit(battle.T.PROJECTILE_LAUNCHED, u.id, -1, s.id, card.id)
	e.hex = s.hex
	e.hexes = path(s)
	_heat(s, s.hex)
	for other: Shot in live.duplicate():
		if other != s and other.hex == s.hex and live.has(other):
			_clash(s, other)
			return
	_hit_standing()


## `owner`'s intent `it` resolves as one rolling shot down its facing and one
## down each further facing (a party-scaled swing: a keg for each hero). A
## full set of this intent's shots already rolling: no more are launched.
## Mooring Throw: the shot starts on the edge hex the Leviathan borrowed.
func launch_from_edge(owner: Unit, it: Intent, damage: int) -> void:
	if owner == null:
		return
	_launch_one(owner, it, damage, it.facing)


func launch_monster(owner: Unit, it: Intent, damage: int) -> void:
	var facings: Array[int] = [it.facing]
	for f: int in it.strike_facings:
		if not facings.has(f):
			facings.append(f)
	for f: int in facings:
		if owner.on_board():
			_launch_one(owner, it, damage, f)


func _launch_one(owner: Unit, it: Intent, damage: int, facing: int) -> void:
	var n: int = 0
	for other: Shot in live:
		if other.caster_id == owner.id and other.intent == it.data and not other.turned:
			n += 1
	if n >= maxi(it.data.projectile_max_live, 1):
		return
	var s: Shot = Shot.new()
	s.id = next_id
	next_id += 1
	s.caster_id = owner.id
	s.intent = it.data
	s.damage = damage
	s.push = it.push
	s.direction = facing
	s.hex = owner.hex + HexCoord.DIRECTIONS[facing]
	s.steps_left = maxi(it.data.projectile_range - 1, 0)
	var e: BattleEvent = battle._emit(battle.T.PROJECTILE_LAUNCHED, owner.id, -1, s.id, s.key())
	e.hex = s.hex
	if battle.board.cell(s.hex) == Board.Cell.NONE or battle.board.is_solid(s.hex):
		live.append(s)
		_gone(s, "wall")
		return
	live.append(s)
	e.hexes = path(s)
	for other: Shot in live.duplicate():
		if other != s and other.hex == s.hex and live.has(other):
			_clash(s, other)
			return
	_hit_standing()


## Every rolling reversible monster shot on one of `hexes` is turned round by
## `hero` (a card play hit it). Returns how many turned.
func turn_at(hexes: Array[Vector2i], hero: Unit) -> int:
	var n: int = 0
	for s: Shot in live.duplicate():
		if hexes.has(s.hex) and _turn(s, hero):
			n += 1
	return n


func _turn(s: Shot, hero: Unit) -> bool:
	if not s.is_monster() or not s.intent.reversible or s.turned or hero == null or not hero.is_hero():
		return false
	s.turned = true
	s.turned_by = hero.id
	s.direction = (s.direction + 3) % 6
	s.steps_left = maxi(s.intent.projectile_range, 1)
	var e: BattleEvent = battle._emit(battle.T.PROJECTILE_TURNED, hero.id, -1, s.id, s.key())
	e.hex = s.hex
	e.hexes = path(s)
	return true


## Two shots meet. A hero shot meeting a reversible monster shot turns it and
## is spent; any other pair both vanish.
func _clash(a: Shot, b: Shot) -> void:
	for pair: Array in [[a, b], [b, a]]:
		var hero_shot: Shot = pair[0]
		var keg: Shot = pair[1]
		if not hero_shot.is_monster() and keg.is_monster() and keg.intent.reversible and not keg.turned:
			_gone(hero_shot, "turned")
			_turn(keg, battle.unit(hero_shot.caster_id))
			return
	_gone(a, "clash")
	_gone(b, "clash")


## The shot waits for `u`'s Step: it launches from where they land, along the
## direction chosen at play.
func hold(u: Unit, card: CardData, slot: int, ctx: Battle.PlayContext) -> void:
	var s: Shot = Shot.new()
	s.caster_id = u.id
	s.card = card
	s.slot = slot
	s.ctx = ctx
	s.direction = ctx.direction
	held.append(s)


## `u` has taken their Step: their held shots launch. A muzzle with no room
## loses the shot.
func release(u: Unit) -> void:
	for s: Shot in held.duplicate():
		if s.caster_id != u.id:
			continue
		held.erase(s)
		if not u.active():
			continue
		var muzzle: Vector2i = u.hex + HexCoord.DIRECTIONS[s.direction]
		if battle.board.cell(muzzle) == Board.Cell.NONE or battle.board.is_solid(muzzle):
			var e: BattleEvent = battle._emit(battle.T.PROJECTILE_GONE, u.id, -1, 0, s.card.id, "no room")
			e.hex = muzzle
			continue
		launch(u, s.card, s.slot, s.ctx)


## The Bell: every shot whose hero did not Step launches from where they stand.
func release_all() -> void:
	var casters: Array[int] = []
	for s: Shot in held:
		if not casters.has(s.caster_id):
			casters.append(s.caster_id)
	for id: int in casters:
		var u: Unit = battle.unit(id)
		if u != null:
			release(u)
		else:
			for s: Shot in held.duplicate():
				if s.caster_id == id:
					held.erase(s)


## Hexes the shot will still cross, its own hex first.
func path(s: Shot) -> Array[Vector2i]:
	var out: Array[Vector2i] = [s.hex]
	var at: Vector2i = s.hex
	for k: int in s.steps_left:
		at += HexCoord.DIRECTIONS[s.direction]
		if battle.board.cell(at) == Board.Cell.NONE or battle.board.is_solid(at):
			break
		out.append(at)
	return out


## Called every tick after hero actions: steps on the step grid, then hits
## any unit that has walked onto a shot.
func tick(t: int) -> void:
	if live.is_empty():
		return
	if _is_step(t):
		_step()
	_hit_standing()


func clear() -> void:
	live.clear()
	held.clear()


func _is_step(t: int) -> bool:
	var since: int = t - battle.last_bell_tick
	var every: int = maxi(roundi(float(battle.bell_ticks) * battle.rules.projectile_step_bells), 1)
	var first: int = roundi(float(battle.bell_ticks) * battle.rules.projectile_step_offset_bells)
	return since >= first and (since - first) % every == 0 and t != battle.next_bell_tick


func _step() -> void:
	var order: Array[Shot] = live.duplicate()
	var dest: Dictionary[int, Vector2i] = {}
	for s: Shot in order:
		dest[s.id] = s.hex + HexCoord.DIRECTIONS[s.direction]
	# Clashes: two shots heading for one hex, or swapping hexes.
	for a: Shot in order:
		for b: Shot in order:
			if a.id >= b.id or not live.has(a) or not live.has(b):
				continue
			if dest[a.id] == dest[b.id] or (dest[a.id] == b.hex and dest[b.id] == a.hex):
				_clash(a, b)
				if live.has(a):
					dest[a.id] = a.hex + HexCoord.DIRECTIONS[a.direction]
				if live.has(b):
					dest[b.id] = b.hex + HexCoord.DIRECTIONS[b.direction]
	for s: Shot in order:
		if not live.has(s):
			continue
		var nxt: Vector2i = dest[s.id]
		var v: Unit = battle.board.unit_at(nxt)
		if v != null and _hittable(v):
			_heat(s, nxt)
			_hit(s, v)
			continue
		if battle.board.cell(nxt) == Board.Cell.NONE or battle.board.is_solid(nxt):
			_gone(s, "wall")
			continue
		if s.steps_left <= 0:
			_gone(s, "range")
			continue
		s.hex = nxt
		s.steps_left -= 1
		_heat(s, nxt)
		var e: BattleEvent = battle._emit(battle.T.PROJECTILE_STEPPED, s.caster_id, -1, s.id, s.key())
		e.hex = nxt


## A unit standing on a shot's hex (it walked, was pushed or was launched
## onto) is hit.
func _hit_standing() -> void:
	for s: Shot in live.duplicate():
		if not live.has(s):
			continue
		var v: Unit = battle.board.unit_at(s.hex)
		if v != null and _hittable(v):
			_hit(s, v)


func _hittable(v: Unit) -> bool:
	return v.on_board() and not (v.hero != null and (v.hero.downed or v.hero.ghost))


## The card's effects land on `v`, from the hero who launched it, wherever
## they are now. Enrage lands on a monster hit.
func _hit(s: Shot, v: Unit) -> void:
	if s.is_monster():
		_monster_hit(s, v)
		return
	live.erase(s)
	var u: Unit = battle.unit(s.caster_id)
	var e: BattleEvent = battle._emit(battle.T.PROJECTILE_HIT, s.caster_id, v.id, s.id, s.card.id)
	e.hex = v.hex
	if u == null or u.hero == null:
		return
	battle._card_in_play = s.card.id
	battle._card_hero = u.hero
	battle._effects._apply_card_to(u, s.card, s.ctx, v)
	if not s.ctx.waive_drawbacks:
		var enrage: Array[DrawbackData] = []
		for d: DrawbackData in s.card.drawbacks:
			if d.kind == DrawbackData.Kind.ENRAGE:
				enrage.append(d)
		if not enrage.is_empty():
			battle._movement._apply_drawbacks(u, enrage, s.slot, [v], true)
	battle._card_in_play = &""
	battle._card_hero = null


## A monster shot bursts on `v`. Untouched, it is the owner's hit. Turned, it
## is the turning hero's hit, and on its owner it deals `return_damage` and
## cancels the owner's live intents and routine.
func _monster_hit(s: Shot, v: Unit) -> void:
	live.erase(s)
	var owner: Unit = battle.unit(s.caster_id)
	var e: BattleEvent = battle._emit(battle.T.PROJECTILE_HIT, s.caster_id, v.id, s.id, s.key())
	e.hex = v.hex
	var source: Unit = owner
	var credit: int = s.caster_id
	var dmg: int = s.damage
	if s.turned:
		source = battle.unit(s.turned_by)
		credit = s.turned_by
		if v == owner:
			dmg = s.intent.return_damage
	elif owner != null and v != owner and v.team == Unit.Team.MONSTERS and owner.team == Unit.Team.MONSTERS:
		credit = -1
	battle._deal_damage(source, v, dmg, credit, false, s.key())
	if s.push > 0 and v.on_board():
		battle._push(v, s.direction, s.push, credit)
	if s.turned and v == owner and owner.alive:
		for it: Intent in battle.live_intents_of(owner):
			battle.intents.erase(it)
			battle._emit(battle.T.TELEGRAPH_CANCELLED, owner.id, -1, it.uid, &"keg")
		battle._intents.runner.break_routine(owner, "keg")


func _gone(s: Shot, why: String) -> void:
	if not live.has(s):
		return
	live.erase(s)
	var e: BattleEvent = battle._emit(battle.T.PROJECTILE_GONE, s.caster_id, -1, s.id, s.key(), why)
	e.hex = s.hex


## Heat shots (a card with Steam) melt the butter they cross.
func _heat(s: Shot, h: Vector2i) -> void:
	if s.card == null:
		return
	if s.card.heat:
		battle._movement._melt_butter([h])
		return
	for e: EffectData in s.card.effects:
		if e.kind == EffectData.Kind.APPLY_ELEMENT:
			var el: ElementData = battle.rules.element(e.element)
			if el != null and el.melts_butter:
				battle._movement._melt_butter([h])
				return
