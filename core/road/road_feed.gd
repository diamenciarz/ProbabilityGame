class_name RoadFeed
extends RefCounted
## The light spectate feed of a road beat (onboarding.md 8): enough for a
## watcher to draw the walker's view: the street, units, HP, telegraphs,
## hand, Tray, cooldowns and the edge lines. Plain data for an RPC. Pure:
## reading the runner changes nothing.


static func build(r: RoadRunner) -> Dictionary:
	var b: Battle = r.battle
	var units: Array = []
	for u: Unit in b.units:
		if not u.alive or not u.on_board():
			continue
		var kind: String = "hero" if u.is_hero() else ("monster" if u.kind == Unit.Kind.MONSTER else "summon")
		var name: String = u.enemy.display_name if u.enemy != null else (u.summon.display_name if u.summon != null else String(u.name))
		units.append({"id": u.id, "kind": kind, "name": name, "q": u.hex.x, "r": u.hex.y, "hp": u.hp, "max": u.max_hp})
	var danger: Array = []
	for it: Intent in b.intents:
		if b.hostile(it):
			for h: Vector2i in b.intent_hexes(it):
				danger.append([h.x, h.y])
	var hex_list: Array = []
	for h: Vector2i in b.board.hexes():
		var c: int = b.board.cell(h)
		if c != Board.Cell.NONE and c != Board.Cell.WALL:
			hex_list.append([h.x, h.y, 1 if c == Board.Cell.STREET else 0])
	var hand: Array = []
	var tray: Array = []
	var me: Unit = r.hero()
	if me != null:
		var h: CardHand = me.hero.hand
		for i: int in h.slots.size():
			var card: CardData = h.slots[i]
			hand.append({"name": card.display_name if card != null else "", "ready": h.clocks[i].is_ready()})
		for f: Face in me.hero.tray:
			tray.append(f.label())
	return {
		"road": String(r.road.id), "beat": r.beat.index, "title": r.beat.title, "bell": b.bell_index,
		"street_line": r.street_line, "hint": r.hint_now(), "hexes": hex_list, "units": units,
		"danger": danger, "hand": hand, "tray": tray,
	}
