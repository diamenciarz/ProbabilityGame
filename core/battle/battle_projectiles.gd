class_name BattleProjectiles
extends RefCounted
## Hero projectiles (docs/rules/projectiles.md, section 5): a card with
## `projectile_range` launches a slow shot instead of hitting at once. Every
## shot steps one hex at 0.25 and 0.75 of each Bell, hits the first unit in
## its way with the card's effects, and is removed by a wall, the end of its
## range, or another shot it clashes with. A unit that enters a shot's hex is
## hit at once. Heat shots melt the butter on every hex they cross.
##
## Monster shots are not in the engine yet: no shooter is placed in a Night.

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
			_gone(other, "clash")
			_gone(s, "clash")
			return
	_hit_standing()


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
	var clashed: Dictionary[int, bool] = {}
	for a: Shot in order:
		for b: Shot in order:
			if a.id >= b.id:
				continue
			if dest[a.id] == dest[b.id] or (dest[a.id] == b.hex and dest[b.id] == a.hex):
				clashed[a.id] = true
				clashed[b.id] = true
	for s: Shot in order:
		if clashed.has(s.id):
			_gone(s, "clash")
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
		var e: BattleEvent = battle._emit(battle.T.PROJECTILE_STEPPED, s.caster_id, -1, s.id, s.card.id)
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


func _gone(s: Shot, why: String) -> void:
	if not live.has(s):
		return
	live.erase(s)
	var e: BattleEvent = battle._emit(battle.T.PROJECTILE_GONE, s.caster_id, -1, s.id, s.card.id, why)
	e.hex = s.hex


## Heat shots (a card with Steam) melt the butter they cross.
func _heat(s: Shot, h: Vector2i) -> void:
	if s.card.heat:
		battle._movement._melt_butter([h])
		return
	for e: EffectData in s.card.effects:
		if e.kind == EffectData.Kind.APPLY_ELEMENT:
			var el: ElementData = battle.rules.element(e.element)
			if el != null and el.melts_butter:
				battle._movement._melt_butter([h])
				return
