class_name BattleDamage
extends RefCounted
## Damage, healing, Ward, Rind, credit, Riposte and Barnacle.
## Battle owns the fight state. This reads and changes it through `battle`.

const AUTO_CARD: StringName = Battle.AUTO_CARD

var battle: Battle


func _init(p_battle: Battle) -> void:
	battle = p_battle


# --- Damage, healing, protection --------------------------------------------

func _credit_hero(credit: int) -> HeroState:
	var c: Unit = battle.unit(credit)
	if c == null:
		return null
	if c.hero != null:
		return c.hero
	if c.owner_id >= 0:
		var o: Unit = battle.unit(c.owner_id)
		return o.hero if o != null else null
	return null


## Unit id of the hero credited through `credit` (a hero or its summon), or -1.
func _credit_unit(credit: int) -> int:
	var c: Unit = battle.unit(credit)
	if c == null:
		return -1
	if c.hero != null:
		return c.id
	if c.owner_id >= 0:
		var o: Unit = battle.unit(c.owner_id)
		return o.id if o != null and o.hero != null else -1
	return -1


## Card credited for what `source` does with hero credit `credit`. An
## explicit `card` wins, then the indirect cause being resolved, then the
## card the credited hero is playing, then the card that placed a summon.
## Sets _resolved_indirect.
func _resolve_card(credit: int, source: Unit, card: StringName = AUTO_CARD) -> StringName:
	battle._resolved_indirect = true
	if card != AUTO_CARD:
		return card
	if battle._card_override != AUTO_CARD:
		return battle._card_override
	var ch: HeroState = battle._damage._credit_hero(credit)
	if ch != null and ch == battle._card_hero:
		battle._resolved_indirect = false
		return battle._card_in_play
	if source != null and source.summon_card != &"":
		return source.summon_card
	return &""


## Adds `amount` HP removed from a monster to the credited hero and card,
## as the hero's own damage or, with `support`, as support damage. False if
## `credit` leads to no hero.
func _credit_damage(credit: int, card: StringName, amount: int, indirect: bool, support: bool = false) -> bool:
	var ch: HeroState = battle._damage._credit_hero(credit)
	if ch == null:
		return false
	if support:
		ch.support_damage += amount
	else:
		ch.damage_dealt += amount
	if card != &"":
		var st: Array = ch.card_stat(card)
		st[1] += amount
		if indirect:
			st[2] += amount
	return true


## Deals damage. `card` names the card credited for it (AUTO_CARD works it
## out from the context); `extra` lists parts of `amount` credited to other
## sources. Statuses on the target that add damage (Exposed, Corroded,
## Salted) credit their own source for what they add.
func _deal_damage(source: Unit, target: Unit, amount: int, credit: int, from_card: bool, cause: StringName, gauge_gain: bool = true, card: StringName = AUTO_CARD, extra: Array[Battle.Share] = [], dealt_bonus: Array[Battle.Share] = [], redirected_hit: bool = false) -> int:
	if target != null and target.kneeling:
		return 0
	if target != null and target.tuning_shift != 0.0:
		if amount > 0:
			battle._night5.on_weight_hit(target)
		return 0
	if amount <= 0 or not target.on_board() or (target.hero != null and target.hero.downed):
		return 0
	if not redirected_hit and battle._night3.indemnifies(target):
		return battle._night3.pay_indemnity(source, target, amount, credit, from_card, cause)
	var main_card: StringName = battle._damage._resolve_card(credit, source, card)
	var main_indirect: bool = battle._resolved_indirect
	var parts: Array[Battle.Share] = []
	var base: int = amount
	for x: Battle.Share in extra:
		base -= x.amount
		parts.append(x)
	var dmg: int = amount
	var spent: Array[StringName] = []
	for inst: StatusInstance in target.statuses.values():
		var per_stack: int = inst.data.extra_damage_taken_per_stack
		var added: int = 0
		if target.canal_born:
			added += inst.data.extra_damage_if_canal_born
		if inst.data.next_hit_bonus > 0:
			added += inst.data.next_hit_bonus
			spent.append(inst.data.id)
		dmg += added + per_stack * inst.stacks
		if per_stack > 0:
			# Each stack's bonus goes to the card that added that stack.
			for row: Array in inst.stack_sources():
				parts.append(Battle.Share.new(row[0], row[1], per_stack * int(row[2])))
		else:
			base += per_stack * inst.stacks
		if added > 0:
			parts.append(Battle.Share.new(inst.source_id, inst.source_card, added))
		else:
			base += added
	for id: StringName in spent:
		battle._effects._remove_status(target, id)
	var reduction: int = 0
	var reduction_rows: Array[Battle.Share] = []
	var guard_unit: Unit = null
	var redirected: int = 0
	if not redirected_hit:
		for red_inst: StatusInstance in target.statuses.values():
			var red: int = red_inst.data.damage_taken_reduction
			if red <= 0:
				continue
			if red_inst.data.reduction_skips_self and _self_sourced(source, target, cause):
				continue
			if red_inst.data.reduction_needs_canal and not battle._effects._by_canal(target):
				continue
			reduction += red
			reduction_rows.append(Battle.Share.new(red_inst.source_id, red_inst.source_card, red))
		if not _self_sourced(source, target, cause):
			guard_unit = _nearest_ally_guard(target)
			if guard_unit != null:
				var ginst: StatusInstance = _guard_status(guard_unit)
				var shift: int = 0 if ginst == null else mini(ginst.data.damage_taken_reduction, maxi(dmg - reduction, 0))
				if shift > 0:
					reduction += shift
					reduction_rows.append(Battle.Share.new(ginst.source_id, ginst.source_card, shift))
					redirected = shift
				else:
					guard_unit = null
	var before_reduction: int = maxi(dmg, 0)
	dmg -= reduction
	if from_card and source != null and source != target and source.team == target.team:
		dmg = dmg * battle.friendly_percent / 100
	dmg = maxi(dmg, 0)
	var dealt: int = dmg
	dmg = battle._damage._shell_hit(source, target, dmg, cause)
	var absorbed: int = 0
	var w: int = mini(target.ward, dmg)
	target.ward -= w
	dmg -= w
	absorbed += w
	var r: int = mini(target.rind, dmg)
	target.rind -= r
	dmg -= r
	absorbed += r
	var lost: int = mini(dmg, target.hp)
	target.hp -= dmg
	if target.link_id >= 0:
		var partner: Unit = battle.unit(target.link_id)
		if partner != null and partner.alive:
			partner.hp = target.hp
	target.damaged_since_bell = true
	if lost > 0 and source != null and source != target and (source.is_hero() or source.kind == Unit.Kind.MONSTER):
		battle._night5.interrupt(target, source.id)
	var ev: BattleEvent = battle._emit(battle.T.DAMAGE, source.id if source != null else -1, target.id, lost, cause)
	if absorbed > 0:
		ev.detail = "absorbed=%d" % absorbed
	ev.source_hero = battle._damage._credit_unit(credit)
	ev.source_card = main_card
	var prevented_left: int = mini(reduction, before_reduction)
	var prevented_parts: Array[Battle.Share] = []
	for row: Battle.Share in reduction_rows:
		var kept: int = mini(prevented_left, row.amount)
		if kept <= 0:
			continue
		prevented_left -= kept
		prevented_parts.append(Battle.Share.new(row.credit, row.card, kept))
	ev.prevented = battle._damage._credit_rows(prevented_parts)
	ev.dealt_bonus = battle._damage._credit_rows(dealt_bonus)
	var flock_inst: StatusInstance = battle._movement._flock_instance(target)
	if flock_inst != null and lost > 0:
		ev.flock_taken = lost
		ev.flock_card = flock_inst.source_card
		ev.flock_hero = battle._damage._credit_unit(flock_inst.source_id)
	# The hit's own source takes the HP lost first, then each share in turn.
	var main_lost: int = mini(lost, maxi(base, 0))
	var left: int = lost - main_lost
	var credited: Array[Battle.Share] = []
	for x: Battle.Share in parts:
		var part: int = mini(left, x.amount)
		if part <= 0:
			continue
		left -= part
		if battle._damage._credit_unit(x.credit) < 0:
			main_lost += part
		else:
			credited.append(Battle.Share.new(x.credit, x.card, part, x.indirect))
	main_lost += left
	if target.team == Unit.Team.MONSTERS:
		# Core rules 16.8: a share for another hero than the one who hit is
		# that hero's support; the hitter keeps the whole hit as their own.
		var main_hero: HeroState = battle._damage._credit_hero(credit)
		var own: int = main_lost
		for x: Battle.Share in credited:
			var xh: HeroState = battle._damage._credit_hero(x.credit)
			if main_hero == null or xh == main_hero:
				battle._damage._credit_damage(x.credit, x.card, x.amount, x.indirect)
			else:
				own += x.amount
				battle._damage._credit_damage(x.credit, x.card, x.amount, x.indirect, true)
		battle._damage._credit_damage(credit, main_card, main_lost, main_indirect)
		if main_hero != null:
			main_hero.damage_dealt += own - main_lost
	if not credited.is_empty():
		ev.shares = battle._damage._share_rows(credit, main_card, main_lost, credited)
	if target.hero != null:
		target.hero.damage_taken += lost
		if source != null and source.team == Unit.Team.MONSTERS:
			battle.monster_damage_dealt += lost
		battle._interrupt_channel(target)
	if source != null and source != target:
		for inst: StatusInstance in target.statuses.values():
			if inst.data.attacker_status != &"":
				battle._apply_status(source, battle.rules.status(inst.data.attacker_status), maxi(inst.data.attacker_stacks, 1), target)
	if target.hero != null and target.hero.class_data.gauge != null and gauge_gain:
		var gain: int = lost * target.hero.class_data.gauge.per_damage_taken + target.status_sum(&"gauge_per_hit_taken")
		if gain > 0:
			battle._gain_gauge(target, gain)
	if lost > 0 and target.hero != null:
		_pay_policies(target)
	var bond: StatusInstance = battle._damage._bond_of(target)
	if _splits(target, lost):
		battle._spawning.split(target, credit)
	elif target.hp <= 0 and target.alive and not (target.hero != null and target.hero.downed):
		battle._damage._on_zero_hp(target, credit)
	elif target.alive and target.hp > 0:
		battle._spawning._check_boss_phase(target)
	if bond != null and dealt > 0 and not battle._sharing:
		var other: Unit = battle.unit(bond.partner_id)
		if other != null and other.on_board():
			battle._sharing = true
			battle._deal_damage(null, other, dealt + bond.share_bonus, bond.source_id, false, bond.data.id, true, bond.source_card)
			battle._sharing = false
	if redirected > 0 and guard_unit != null and guard_unit.on_board():
		var guard_credit: int = source.id if source != null else -1
		_deal_damage(source, guard_unit, redirected, guard_credit, false, cause, true, AUTO_CARD, [], [], true)
	return lost


## A monster with `split_into` splits on one hit that took `split_on_hit` HP or
## more, whether or not the hit killed it (Head of Froth).
func _splits(target: Unit, lost: int) -> bool:
	var e: EnemyData = target.enemy
	return e != null and target.alive and e.split_into != null and e.split_on_hit > 0 and lost >= e.split_on_hit


## Overheat, Backlash and Recoil are the holder's own hits.
func _self_sourced(source: Unit, target: Unit, cause: StringName) -> bool:
	if source == target:
		return true
	return source == null and (cause == &"recoil" or cause == &"backlash")


## The nearest living hero whose Banked Coals (or any ally-guard status)
## covers `target`. Lowest id breaks a distance tie. Null when `target`
## is not a hero, or nobody is in range.
func _nearest_ally_guard(target: Unit) -> Unit:
	if target.hero == null:
		return null
	var best: Unit = null
	var best_d: int = 1000000
	for v: Unit in battle.heroes():
		if v == target or not v.on_board() or not v.alive or v.hero.downed:
			continue
		var inst: StatusInstance = _guard_status(v)
		if inst == null:
			continue
		var d: int = HexCoord.distance_v(v.hex, target.hex)
		if d > inst.data.ally_guard_range or d < 1:
			continue
		if best == null or d < best_d or (d == best_d and v.id < best.id):
			best = v
			best_d = d
	return best


func _guard_status(u: Unit) -> StatusInstance:
	var best: StatusInstance = null
	for inst: StatusInstance in u.statuses.values():
		if inst.data.ally_guard_range <= 0 or inst.data.damage_taken_reduction <= 0:
			continue
		if best == null or inst.data.damage_taken_reduction > best.data.damage_taken_reduction:
			best = inst
	return best


## Binding Contract on `u` that still has a partner, or null.
func _bond_of(u: Unit) -> StatusInstance:
	for inst: StatusInstance in u.statuses.values():
		if inst.partner_id >= 0 and inst.data.shares_damage:
			return inst
	return null


## DAMAGE event shares: the hit's own part, then each other credited part,
## merged by hero and card.
func _share_rows(credit: int, card: StringName, amount: int, others: Array[Battle.Share]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var all: Array[Battle.Share] = [Battle.Share.new(credit, card, amount)]
	all.append_array(others)
	for x: Battle.Share in all:
		var hero_id: int = battle._damage._credit_unit(x.credit)
		var merged: bool = false
		for row: Dictionary in rows:
			if row["hero"] == hero_id and row["card"] == String(x.card):
				row["amount"] = int(row["amount"]) + x.amount
				merged = true
		if not merged and x.amount > 0:
			rows.append({"hero": hero_id, "card": String(x.card), "amount": x.amount})
	return rows


## {hero, card, amount} rows for a log field, merged by hero and card.
func _credit_rows(parts: Array[Battle.Share]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for x: Battle.Share in parts:
		if x.amount <= 0:
			continue
		var hero_id: int = battle._damage._credit_unit(x.credit)
		var merged: bool = false
		for row: Dictionary in rows:
			if row["hero"] == hero_id and row["card"] == String(x.card):
				row["amount"] = int(row["amount"]) + x.amount
				merged = true
		if not merged:
			rows.append({"hero": hero_id, "card": String(x.card), "amount": x.amount})
	return rows


func _on_zero_hp(u: Unit, credit: int) -> void:
	if u.hero == null:
		battle._damage._kill(u, credit)
		return
	var h: HeroState = u.hero
	if h.last_breath:
		h.last_breath = false
		u.hp = battle.rules.last_breath_hp
		for gid: StringName in h.group_ids():
			h.group(gid).reset(battle.tick)
		for g: GroupState in h.hand.clocks:
			g.reset(battle.tick)
		battle._cards._refill_hands(u)
		battle._emit(battle.T.LAST_BREATH, u.id, -1, u.hp)
		for i: int in 6:
			var v: Unit = battle.board.unit_at(u.hex + HexCoord.DIRECTIONS[i])
			if v != null:
				battle._push(v, i, battle.rules.last_breath_push, u.id)
		return
	u.hp = 0
	h.downed = true
	h.times_downed += 1
	h.tray.clear()
	h.bleed_bells = battle.rules.bleed_out_bells
	h.channel_target = -1
	battle._emit(battle.T.DOWNED, credit, u.id)
	battle._fuses.snuff_caster(u.id, "downed")
	if battle.no_revive:
		battle._damage._make_ghost(u)


func _make_ghost(u: Unit) -> void:
	u.hero.downed = false
	u.hero.ghost = true
	battle.board.remove(u)
	battle._fuses.snuff_caster(u.id, "ghost")
	battle._emit(battle.T.GHOST, -1, u.id)


func _kill(u: Unit, credit: int, from_link: bool = false) -> void:
	if battle._night5.try_kneel(u):
		return
	battle._night5.note_death(u)
	u.alive = false
	battle.board.remove(u)
	if u.link_id >= 0:
		var partner: Unit = battle.unit(u.link_id)
		u.link_id = -1
		if partner != null and partner.alive:
			partner.link_id = -1
			partner.hp = 0
			battle._damage._kill(partner, credit, true)
	if not from_link:
		battle._damage._summon_death_face(u)
		battle._damage._summon_death_burst(u)
	battle._damage._heal_on_death(u)
	if u.kind == Unit.Kind.MONSTER:
		battle.monsters_killed += 1
	battle._emit(battle.T.UNIT_DIED, credit, u.id, 0, u.name)
	for it: Intent in battle.live_intents_of(u):
		battle.intents.erase(it)
		battle._emit(battle.T.TELEGRAPH_CANCELLED, u.id, -1, it.uid, &"owner died")
	battle._intents.runner.break_routine(u, "died")
	for inst: StatusInstance in u.statuses.values():
		if inst.data.burst_on_death and inst.stacks > 0:
			battle._damage._burst(u, inst.stacks, inst.source_id if inst.source_id >= 0 else credit, inst.source_card, inst.stack_sources())
	if u.enemy != null and u.enemy.boss:
		battle._spawning._flee_adds(u)


## Flock: a killed summon drops `on_death_faces` into its owner's Tray.
## A downed or ghost owner gains none. Timer expiry does not come through here.
func _summon_death_face(dead: Unit) -> void:
	var s: SummonData = dead.summon
	if s == null or s.on_death_faces <= 0:
		return
	var owner: Unit = battle.unit(dead.owner_id)
	if owner == null or owner.hero == null or owner.hero.downed or owner.hero.ghost:
		return
	var left: int = s.on_death_faces
	while left > 0:
		battle.give_face(owner, {s.on_death_symbol: 1})
		left -= 1


## A summon with a death burst (Wind a Lamb's [F] 2+) hits every adjacent
## unit, allies included, and puts its status on adjacent monsters.
func _summon_death_burst(dead: Unit) -> void:
	if dead.death_burst <= 0:
		return
	var owner: Unit = battle.unit(dead.owner_id)
	var credit: int = dead.owner_id
	var card: StringName = dead.summon_card
	var near: Array[Unit] = []
	for i: int in 6:
		var v: Unit = battle.board.unit_at(dead.hex + HexCoord.DIRECTIONS[i])
		if v != null and v.on_board():
			near.append(v)
	battle._emit(battle.T.BURST, credit, dead.id, dead.death_burst, card)
	for v: Unit in near:
		if not v.on_board():
			continue
		battle._deal_damage(null, v, dead.death_burst, credit, false, &"burst", true, card)
		if dead.death_status != &"" and v.on_board() and v.team == Unit.Team.MONSTERS:
			battle._apply_status(v, battle.rules.status(dead.death_status), 1, owner, -1, card)


## Let It In: heroes with a heal_on_death_of status heal when a unit carrying
## that status dies within the radius.
func _heal_on_death(dead: Unit) -> void:
	for h: Unit in battle.heroes():
		if not h.active():
			continue
		for inst: StatusInstance in h.statuses.values():
			var d: StatusData = inst.data
			if d.heal_on_death_of != &"" and dead.has_status(d.heal_on_death_of) and HexCoord.distance_v(h.hex, dead.hex) <= d.heal_on_death_radius:
				battle._damage._heal(h, d.heal_on_death_amount, h, inst.source_card)


func _burst(u: Unit, stacks: int, credit: int, card: StringName = AUTO_CARD, sources: Array = []) -> void:
	battle._emit(battle.T.BURST, credit, u.id, stacks)
	var groups: Array[Battle.Share] = battle._damage._burst_groups(stacks, credit, card, sources)
	for i: int in 6:
		var v: Unit = battle.board.unit_at(u.hex + HexCoord.DIRECTIONS[i])
		if v == null or v == u:
			continue
		if groups.size() <= 1:
			var g: Battle.Share = groups[0] if groups.size() == 1 else Battle.Share.new(credit, card, stacks)
			battle._deal_damage(null, v, stacks, g.credit, false, &"burst", true, g.card)
		else:
			# One hit, so Ward and Exposed apply once. Each hero's stacks are
			# their own damage (no hitter to keep the whole hit).
			var extras: Array[Battle.Share] = []
			for g2: Battle.Share in groups:
				extras.append(Battle.Share.new(g2.credit, g2.card, g2.amount))
			battle._deal_damage(null, v, stacks, -1, false, &"burst", true, &"", extras)


## One share per hero and card. Stacks with no hero stay with `credit`
## (the killer, for an unowned Proving). An empty `sources` is one share,
## so a card that bursts now (Spore Bloom, Spirit Flare) keeps the whole hit.
func _burst_groups(stacks: int, credit: int, card: StringName, sources: Array) -> Array[Battle.Share]:
	if sources.is_empty():
		return [Battle.Share.new(credit, card, stacks)]
	var order: Array[String] = []
	var merged: Dictionary = {}
	var unowned: int = 0
	for row: Variant in sources:
		var rec: Array = row
		var sid: int = int(rec[0])
		var scard: StringName = rec[1]
		var n: int = int(rec[2])
		if battle._damage._credit_unit(sid) < 0:
			unowned += n
			continue
		var key: String = "%d:%s" % [sid, String(scard)]
		if not merged.has(key):
			merged[key] = Battle.Share.new(sid, scard, 0)
			order.append(key)
		var share: Battle.Share = merged[key]
		share.amount += n
	if unowned > 0:
		var fallback: String = "%d:%s" % [credit, String(card)]
		if not merged.has(fallback):
			merged[fallback] = Battle.Share.new(credit, card, 0)
			order.append(fallback)
		var owned: Battle.Share = merged[fallback]
		owned.amount += unowned
	var out: Array[Battle.Share] = []
	for key2: String in order:
		var g: Battle.Share = merged[key2]
		if g.amount > 0:
			out.append(g)
	if out.is_empty():
		return [Battle.Share.new(credit, card, stacks)]
	var sum: int = 0
	for g2: Battle.Share in out:
		sum += g2.amount
	if sum != stacks:
		out[0].amount += stacks - sum
	return out


func _heal(u: Unit, amount: int, source: Unit, card: StringName = AUTO_CARD) -> void:
	if amount <= 0 or not u.on_board():
		return
	for inst: StatusInstance in u.statuses.values():
		if inst.data.blocks_healing:
			return
	var healed: int = mini(amount, u.max_hp - u.hp)
	if healed <= 0:
		return
	u.hp += healed
	var ch: HeroState = battle._damage._credit_hero(source.id) if source != null else null
	if ch != null and u.team == Unit.Team.HEROES:
		ch.healing_done += healed
	var ev: BattleEvent = battle._emit(battle.T.HEAL, source.id if source != null else -1, u.id, healed)
	if source != null:
		ev.source_card = battle._damage._resolve_card(source.id, source, card)
		ev.source_hero = source.id if source.hero != null else battle._damage._credit_unit(source.id)


func _gain_ward(u: Unit, amount: int) -> void:
	u.ward += amount
	battle._emit(battle.T.WARD_GAINED, u.id, u.id, amount)


func _gain_rind(u: Unit, amount: int) -> void:
	var before: int = u.rind
	u.rind = mini(u.rind + amount, battle.rules.rind_max)
	battle._emit(battle.T.RIND_GAINED, u.id, u.id, u.rind - before)


## At the Bell after a take-hold gauge maxes, the hero declares its intent
## towards the nearest unit and is held until it resolves.
func _declare_holds() -> void:
	for u: Unit in battle.heroes():
		var h: HeroState = u.hero
		if h.held_by != 0 or not u.active():
			continue
		var gd: GaugeData = h.class_data.gauge
		var near: Unit = null
		for v: Unit in battle.units:
			if gd.take_hold_intent.spares_allies and v.team == u.team:
				continue
			if v != u and v.on_board() and (near == null or HexCoord.distance_v(u.hex, v.hex) < HexCoord.distance_v(u.hex, near.hex)):
				near = v
		var facing: int = HexCoord.direction_between(u.hex, near.hex) if near != null else 0
		battle._declare(u, gd.take_hold_intent, facing, [], false)
		h.held_by = battle.intents[battle.intents.size() - 1].uid


func _release_hold(u: Unit) -> void:
	var h: HeroState = u.hero
	h.held_by = -1
	h.gauge = 0
	battle._emit(battle.T.GAUGE_CHANGED, u.id, -1, 0, h.class_data.gauge.id)


func _gain_gauge(u: Unit, amount: int) -> void:
	var h: HeroState = u.hero
	var gd: GaugeData = h.class_data.gauge
	if gd == null:
		return
	if h.held_by >= 0:
		return
	h.gauge = mini(h.gauge + amount, gauge_cap(u))
	battle._emit(battle.T.GAUGE_CHANGED, u.id, -1, h.gauge, gd.id)
	if h.gauge >= gd.max_value and gd.take_hold_intent != null:
		h.held_by = 0
		battle._emit(battle.T.GAUGE_MAXED, u.id, -1, gd.max_value, gd.id)
	elif h.gauge >= gd.max_value:
		h.gauge = 0
		battle._emit(battle.T.GAUGE_MAXED, u.id, -1, gd.max_value, gd.id)
		if gd.at_max_melts_butter:
			var heat: Array[Vector2i] = [u.hex]
			for i: int in 6:
				heat.append(u.hex + HexCoord.DIRECTIONS[i])
			battle._movement._melt_butter(heat)
		# Overheat never fills a gauge, so one Boiler cannot set off the next.
		for i: int in 6:
			var v: Unit = battle.board.unit_at(u.hex + HexCoord.DIRECTIONS[i])
			if v != null:
				battle._deal_damage(u, v, gd.at_max_adjacent_damage, u.id, false, gd.id, false)
		battle._deal_damage(u, u, gd.at_max_self_damage, -1, false, gd.id, false)


## Highest value `u`'s gauge may reach: its max, or lower under a status
## with `gauge_cap` (Remember Her). Gain past the cap is lost.
func gauge_cap(u: Unit) -> int:
	var cap: int = u.hero.class_data.gauge.max_value
	for inst: StatusInstance in u.statuses.values():
		if inst.data.gauge_cap > 0:
			cap = mini(cap, inst.data.gauge_cap)
	return cap


## True while a status stops `u`'s gauge from costing HP at the Bell.
func drain_stopped(u: Unit) -> bool:
	for inst: StatusInstance in u.statuses.values():
		if inst.data.stops_gauge_drain:
			return true
	return false


## Policy: once per Bell, an insured hero who loses HP gains a Force face and
## the insurer gains Ward faces.
func _pay_policies(target: Unit) -> void:
	if target.hero.downed or target.hero.ghost:
		return
	for inst: StatusInstance in target.statuses.values():
		if inst.data.insured_force_face <= 0 or inst.paid_bell == battle.bell_index:
			continue
		inst.paid_bell = battle.bell_index
		battle._dice.add_force_faces(target, 1, inst.data.insured_force_face)
		var insurer: Unit = battle.unit(inst.source_id)
		if insurer != null and insurer.hero != null and insurer.alive and not insurer.hero.downed and not insurer.hero.ghost:
			for k: int in inst.data.insurer_ward_faces:
				battle._dice._add_face(insurer, Face.of(Face.WARD, 1))


# --- The Bell ---------------------------------------------------------------

# --- Guards (core rules 6.5) -------------------------------------------------

## Raises Riposte on `m` in place of an intent; it lasts until the next Bell.

## Raises Riposte on `m` in place of an intent; it lasts until the next Bell.
func _raise_riposte(m: Unit, g: GuardData) -> void:
	m.riposte = g
	m.riposte_due = false
	battle._emit(battle.T.RIPOSTE_RAISED, m.id, -1, g.parry_damage, g.id)


func _end_ripostes() -> void:
	for m: Unit in battle.units:
		if m.riposte != null:
			m.riposte = null
			battle._emit(battle.T.RIPOSTE_ENDED, m.id, -1, 0, &"riposte")


## True when a hero card or Move by `hero_u` hitting `target` is parried.
func parries(hero_u: Unit, target: Unit) -> bool:
	return target.riposte != null and hero_u != null and hero_u.is_hero() and target.team != hero_u.team and target.on_board()


## A parried hit: the target takes nothing and the hero takes the parry damage.
func _parry(hero_u: Unit, target: Unit, cause: StringName) -> void:
	var dmg: int = target.riposte.parry_damage
	battle._emit(battle.T.PARRIED, target.id, hero_u.id, dmg, cause)
	hero_u.hero.parried += 1
	var lost: int = battle._deal_damage(target, hero_u, dmg, target.id, false, &"riposte")
	if hero_u.hero != null:
		hero_u.hero.guard_damage_taken += lost


## A monster in Riposte, with a Barnacle shell left, or inside a Mould.
func is_guarded(m: Unit) -> bool:
	return m.riposte != null or m.shell > 0


## True when `m` is inside a Mould that ordinary cards cannot crack.
func is_moulded(m: Unit) -> bool:
	return m != null and m.shell > 0 and m.shell_guard != null and m.shell_guard.kind == GuardData.Kind.MOULD


## Pick (the Skeleton Key): `m` drops its Riposte, its Barnacle shell and its Mould.
func pick_guards(m: Unit) -> void:
	if m.riposte != null:
		m.riposte = null
		battle._emit(battle.T.RIPOSTE_ENDED, m.id, -1, 0, &"key")
	var opened: bool = is_moulded(m)
	_break_shell(m, &"key")
	if opened:
		expose_after_mould(m)


## A push, pull, Bump or skid collision breaks the whole Barnacle shell.
## A Mould ignores those on the moulded unit itself: only a monster body
## colliding with it, a charge into it, or a Pick shatters it.
func _break_shell(u: Unit, cause: StringName) -> void:
	if u == null or u.shell <= 0:
		return
	if is_moulded(u) and cause != &"key":
		return
	_shatter_guard(u, cause)


## A monster body met the Mould (charge, push, skid or Bump). No-op otherwise.
func shatter_mould_from_body(body: Unit, moulded: Unit, cause: StringName) -> void:
	if body == null or moulded == null or body == moulded:
		return
	if body.team != Unit.Team.MONSTERS or not is_moulded(moulded):
		return
	_shatter_guard(moulded, cause)


func _shatter_guard(u: Unit, cause: StringName) -> void:
	var had: int = u.shell
	var mould: bool = is_moulded(u)
	u.shell = 0
	u.shell_guard = null
	battle._emit(battle.T.SHELL_BROKEN, -1, u.id, had, cause)
	if not mould:
		return
	for it: Intent in battle.live_intents_of(u):
		battle.intents.erase(it)
		battle._emit(battle.T.TELEGRAPH_CANCELLED, u.id, -1, it.uid, &"mould")
	battle._intents.runner.break_routine(u, "mould")
	battle._spawning._advance_after_mould(u)


## Exposed after the Mould opens. Applied once the breaking hit has landed,
## so that hit does not spend the Exposed window.
func expose_after_mould(u: Unit) -> void:
	if u == null or not u.on_board() or is_moulded(u):
		return
	var exposed: StatusData = battle.rules.status(&"exposed")
	if exposed != null:
		battle._apply_status(u, exposed, 1, null)


## Barnacle shell or Mould on `target` against a hit of `dmg` from `source`.
## Returns the damage left over for Ward and HP.
func _shell_hit(source: Unit, target: Unit, dmg: int, cause: StringName) -> int:
	if target.shell <= 0 or dmg <= 0:
		return dmg
	var g: GuardData = target.shell_guard
	if g != null and g.kind == GuardData.Kind.MOULD:
		battle._emit(battle.T.SHELL_ABSORBED, source.id if source != null else -1, target.id, dmg, cause, "mould")
		if source != null and source != target and source.on_board() and g.reflect_damage > 0 and cause != &"barnacle" and cause != &"riposte" and cause != &"mould":
			var bounced: int = battle._deal_damage(target, source, g.reflect_damage, target.id, false, &"mould")
			if source.hero != null:
				source.hero.guard_damage_taken += bounced
		return 0
	if dmg >= g.break_damage:
		battle._damage._break_shell(target, cause)
		return dmg
	var absorbed: int = mini(target.shell, dmg)
	target.shell -= absorbed
	battle._emit(battle.T.SHELL_ABSORBED, source.id if source != null else -1, target.id, absorbed, cause, str(target.shell))
	if target.shell == 0:
		battle._emit(battle.T.SHELL_BROKEN, -1, target.id, 0, cause)
	if absorbed == dmg and source != null and source != target and source.on_board() and g.reflect_damage > 0 and cause != &"barnacle" and cause != &"riposte":
		var lost: int = battle._deal_damage(target, source, g.reflect_damage, target.id, false, &"barnacle")
		if source.hero != null:
			source.hero.guard_damage_taken += lost
	return dmg - absorbed


## A monster hit another monster: every active hero gains `turnabout_force`
## Stars, clamped so a hero gains at most `turnabout_max_per_bell` Turnabout
## Stars in one Bell.
func _turnabout() -> void:
	for u: Unit in battle.heroes():
		if u.active() and u.hero != null:
			_grant_turnabout(u)


func _grant_turnabout(hero: Unit) -> void:
	var room: int = battle.rules.turnabout_max_per_bell - hero.hero.turnabout_this_bell
	if room <= 0:
		return
	var grant: int = mini(1, room)
	hero.hero.turnabout_this_bell += grant
	battle._emit(battle.T.TURNABOUT, -1, hero.id, grant)
	battle._dice.add_force_faces(hero, grant, battle.rules.turnabout_force)
