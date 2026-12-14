class_name CardAnchors
extends RefCounted
## Cards that work through the player's own objects or the board under them:
## lamp lines (CardData.Target.SUMMON_LINE), a card aimed at or through one of
## the player's objects (CardData.anchor_summon), an area round the target
## (CardData.area_around_target), a card that needs the canal (Bow Wave), and
## the Bell effects of Rites that read them (Gas Curfew, Oilskins).
## Pure helpers: Battle and BattleCards call them; they hold no state.


## A lamp line: the straight hex line between two endpoints (two of the
## player's objects, or the player and one), the endpoints left out.
class Line:
	var a: Vector2i = Vector2i.ZERO
	var b: Vector2i = Vector2i.ZERO
	var a_id: int = -1
	var b_id: int = -1
	var hexes: Array[Vector2i] = []


## The player's living objects with summon id `summon_id`, by unit id.
static func own(battle: Battle, u: Unit, summon_id: StringName) -> Array[Unit]:
	var out: Array[Unit] = []
	if summon_id == &"":
		return out
	for v: Unit in battle.units:
		if v.alive and v.kind == Unit.Kind.SUMMON and v.owner_id == u.id and v.summon != null and v.summon.id == summon_id:
			out.append(v)
	return out


## Every lamp line of `u`: between two of their `summon_id` objects, and with
## `from_player` also between them and one, up to `max_len` hexes apart. Walls,
## buildings and objects that block lines break a line; units do not. Lines
## with no hex between their ends are left out. Fixed order: by endpoint ids.
static func lines(battle: Battle, u: Unit, summon_id: StringName, from_player: bool, max_len: int) -> Array[Line]:
	var ends: Array[Unit] = []
	if from_player and u.on_board():
		ends.append(u)
	ends.append_array(own(battle, u, summon_id))
	var out: Array[Line] = []
	for i: int in ends.size():
		for j: int in range(i + 1, ends.size()):
			var p: Unit = ends[i]
			var q: Unit = ends[j]
			var d: int = HexCoord.distance_v(p.hex, q.hex)
			if d < 2 or (max_len > 0 and d > max_len):
				continue
			var path: Array[Vector2i] = Board.hex_line(p.hex, q.hex)
			path.pop_back()
			var broken: bool = false
			for h: Vector2i in path:
				if battle.board.is_solid(h) or battle.board.blocks_line(h):
					broken = true
					break
			if broken:
				continue
			var ln: Line = Line.new()
			ln.a = p.hex
			ln.b = q.hex
			ln.a_id = p.id
			ln.b_id = q.id
			ln.hexes = path
			out.append(ln)
	return out


## The lamp lines a SUMMON_LINE card can use now.
static func card_lines(battle: Battle, u: Unit, card: CardData, area_bonus: int = 0) -> Array[Line]:
	return lines(battle, u, card.anchor_summon, card.line_from_player, card.area + area_bonus)


## The line that holds `hex`, else the one passing nearest it (first in order
## on a tie). Null when there is none.
static func pick_line(all: Array[Line], hex: Vector2i) -> Line:
	var best: Line = null
	var best_d: int = 1000000
	for ln: Line in all:
		if ln.hexes.has(hex) or ln.a == hex or ln.b == hex:
			return ln
		for h: Vector2i in ln.hexes:
			var d: int = HexCoord.distance_v(h, hex)
			if d < best_d:
				best_d = d
				best = ln
	return best


## Units standing on `ln`, in line order. The player's own anchor objects on
## it are not hit by their own flame.
static func line_units(battle: Battle, u: Unit, card: CardData, ln: Line) -> Array[Unit]:
	var out: Array[Unit] = []
	for h: Vector2i in ln.hexes:
		var v: Unit = battle.board.unit_at(h)
		if v == null or not v.on_board() or v == u or out.has(v):
			continue
		if v.owner_id == u.id and v.summon != null and v.summon.id == card.anchor_summon:
			continue
		out.append(v)
	return out


## Targets of a SUMMON_LINE play aimed at `hex` (BattleCards._card_targets).
static func line_play(battle: Battle, u: Unit, card: CardData, hex: Vector2i, ctx: Battle.PlayContext) -> Array[Unit]:
	var ln: Line = pick_line(card_lines(battle, u, card, ctx.area_bonus), hex)
	if ln == null:
		ctx.error = "no lamp line"
		return []
	ctx.hexes = ln.hexes.duplicate()
	ctx.hex = ln.hexes[ln.hexes.size() / 2]
	return line_units(battle, u, card, ln)


## The player's anchor object within the card's anchor range: `want_id` when it
## is one, else the nearest (lowest id on a tie). Null when there is none.
static func anchor_near(battle: Battle, u: Unit, card: CardData, want_id: int, range_bonus: int = 0) -> Unit:
	var best: Unit = null
	var best_d: int = 1000000
	for v: Unit in own(battle, u, card.anchor_summon):
		var d: int = HexCoord.distance_v(u.hex, v.hex)
		if card.anchor_range > 0 and d > card.anchor_range + range_bonus:
			continue
		if v.id == want_id:
			return v
		if d < best_d:
			best = v
			best_d = d
	return best


## Heroes and monsters within `card.area_around_target` of `t` (Mantle Glare),
## in unit order. Objects are left out.
static func around(battle: Battle, card: CardData, t: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for v: Unit in battle.units:
		if not v.on_board() or v.kind == Unit.Kind.SUMMON:
			continue
		if HexCoord.distance_v(v.hex, t.hex) <= card.area_around_target:
			out.append(v)
	return out


## Why the card's board cost is not met, or "". Sets ctx.anchor_id for a card
## that works through an object it does not target. Pure apart from ctx.
static func check(battle: Battle, u: Unit, card: CardData, cmd: BattleCommand, ctx: Battle.PlayContext, targets: Array[Unit]) -> String:
	if card.needs_canal and not battle.board.is_water(u.hex):
		return "not in the canal"
	if card.anchor_count > 0 and own(battle, u, card.anchor_summon).size() < card.anchor_count:
		return "needs %d %ss" % [card.anchor_count, card.anchor_summon]
	if card.anchor_summon == &"" or card.target == CardData.Target.SUMMON_LINE or card.anchor_count > 0:
		return ""
	if card.target == CardData.Target.UNIT or card.target == CardData.Target.ALLY_OR_SELF:
		var t: Unit = battle.unit(cmd.target_id)
		if t == null or t.owner_id != u.id or t.summon == null or t.summon.id != card.anchor_summon:
			return "not your %s" % card.anchor_summon
		ctx.anchor_id = t.id
		return ""
	var a: Unit = anchor_near(battle, u, card, cmd.target_id)
	if a == null:
		return "no %s in reach" % card.anchor_summon
	ctx.anchor_id = a.id
	return ""


## Heat: butter melts on `hexes`.
static func melt(battle: Battle, card: CardData, hexes: Array[Vector2i]) -> void:
	if card != null and card.heat and not hexes.is_empty():
		battle._movement._melt_butter(hexes)


## The Bell (step 5): the Rites that act at this Bell, [unit, StatusInstance]
## pairs, read before statuses tick so a Rite's last Bell still acts.
static func bell_rites(battle: Battle) -> Array[Array]:
	var out: Array[Array] = []
	for u: Unit in battle.heroes():
		if not u.active() or not u.on_board():
			continue
		for inst: StatusInstance in u.statuses.values():
			if inst.data.canal_bell_ward > 0 or inst.data.line_summon != &"":
				out.append([u, inst])
	return out


## The Bell (step 5, after statuses tick and lamps tend, so what it applies
## lasts until the next Bell): Rites that burn lamp lines (Gas Curfew) and
## canal Ward (Oilskins), for the pairs bell_rites() read.
static func bell(battle: Battle, rites: Array[Array]) -> void:
	for pair: Array in rites:
		var u: Unit = pair[0]
		var inst: StatusInstance = pair[1]
		if not u.active() or not u.on_board():
			continue
		if inst.data.canal_bell_ward > 0 and battle.board.is_water(u.hex):
			battle._damage._gain_ward(u, inst.data.canal_bell_ward)
		if inst.data.line_summon != &"":
			_curfew(battle, u, inst)


static func _curfew(battle: Battle, u: Unit, inst: StatusInstance) -> void:
	var hit: Array[Unit] = []
	for ln: Line in lines(battle, u, inst.data.line_summon, false, 0):
		for h: Vector2i in ln.hexes:
			var m: Unit = battle.board.unit_at(h)
			if m != null and m.team != u.team and m.on_board() and not hit.has(m):
				hit.append(m)
	var card: StringName = inst.source_card
	for m: Unit in hit:
		var dmg: int = inst.data.line_damage + inst.power
		if dmg > 0:
			battle._deal_damage(u, m, dmg, u.id, false, &"curfew", true, card)
		if not m.on_board():
			continue
		if inst.data.line_status != &"":
			battle._apply_status(m, battle.rules.status(inst.data.line_status), inst.data.line_stacks, u, -1, card)
		if inst.power > 0 and inst.data.line_power_status != &"" and m.on_board():
			battle._apply_status(m, battle.rules.status(inst.data.line_power_status), 1, u, -1, card)
