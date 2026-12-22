class_name BattleSpawning
extends RefCounted
## Party and encounter scaling, spawns, surfacing, boss phases and buildings.
## Battle owns the fight state. This reads and changes it through `battle`.

var battle: Battle
## Opening wave plus `EncounterData.next_waves`, in order. Empty for one wave.
var _plans: Array[WaveData] = []


func _init(p_battle: Battle) -> void:
	battle = p_battle


# --- Public API -------------------------------------------------------------

## Queues a command. Pause and resume act at once; anything else is rejected
## while the clock is paused.

## Monsters still waiting to surface, in order.
func pending_spawns() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for s: Battle.Spawn in battle._bubbling:
		out.append(s.enemy)
	for s: Battle.Spawn in battle._spawn_queue:
		out.append(s.enemy)
	return out


## Places a monster directly (scripted encounters and tests).
func spawn_monster(e: EnemyData, h: Vector2i) -> Unit:
	return battle._spawning._spawn_monster(e, h)


## `u` splits (EnemyData.split_into): it is removed as a kill credited to
## `credit`, and `split_count` halves come up on the free street hexes nearest
## where it stood, in the same wave. The monster cap does not stop them.
func split(u: Unit, credit: int) -> void:
	var at: Vector2i = u.hex
	var data: EnemyData = u.enemy
	u.hp = 0
	battle._damage._kill(u, credit)
	var made: int = 0
	for i: int in data.split_count:
		var h: Vector2i = battle.board.nearest_free(null, at, true)
		if battle.board.cell(h) != Board.Cell.STREET or battle.board.unit_at(h) != null:
			break
		var half: Unit = _spawn_monster(data.split_into, h)
		half.wave = u.wave
		made += 1
	var e: BattleEvent = battle._emit(battle.T.UNIT_SPLIT, credit, u.id, made, data.id)
	e.hex = at


## Places `owner`'s summon or object `s` on `h` as a Calls card would
## (scripted fights and tests).
func spawn_summon(owner: Unit, s: SummonData, h: Vector2i) -> Unit:
	var card: CardData = CardData.new()
	card.id = s.id
	card.summon = s
	var ctx: Battle.PlayContext = Battle.PlayContext.new()
	ctx.hex = h
	return battle._spawning._summon(owner, card, ctx)


# --- Setup ------------------------------------------------------------------

func _apply_party_settings() -> void:
	var bell_secs: float = battle.rules.bell_seconds
	battle.revive_hp = battle.rules.revive_hp
	var revive_secs: float = battle.rules.revive_seconds
	var extra_ws: int = 0
	battle.reward_percent = 100 + battle.setup.fathom * battle.rules.fathom_reward_percent
	for m: ModifierData in battle.setup.modifiers:
		battle.reward_percent += m.reward_percent
		if m.bell_seconds > 0.0:
			bell_secs = m.bell_seconds
		if m.revive_seconds > 0.0:
			revive_secs = m.revive_seconds
		if m.revive_hp > 0:
			battle.revive_hp = m.revive_hp
		battle.friendly_percent = mini(battle.friendly_percent, m.friendly_damage_percent)
		battle.no_harmful_ally_status = battle.no_harmful_ally_status or m.no_harmful_ally_status
		battle.no_revive = battle.no_revive or m.no_revive
		battle.undamaged_heal = maxi(battle.undamaged_heal, m.undamaged_monster_heal)
		extra_ws += m.extra_wellsprings
	battle.bell_ticks = battle.rules.seconds_to_ticks(bell_secs)
	battle.half_ticks = roundi(float(battle.bell_ticks) * battle.rules.half_bell_seconds / battle.rules.bell_seconds)
	battle.revive_ticks = battle.rules.seconds_to_ticks(revive_secs)
	battle.max_ticks = battle.rules.seconds_to_ticks(battle.setup.max_seconds)
	var n: int = battle.setup.heroes.size()
	var ws: PackedInt32Array = battle.rules.wellsprings_by_players
	battle.wellspring_count = ws[clampi(n - 1, 0, ws.size() - 1)] + extra_ws
	if battle.rules.fathom_damage_step > 0:
		battle.intent_damage_bonus = battle.setup.fathom / battle.rules.fathom_damage_step
	battle.monster_hp_percent = _by_players(battle.rules.monster_hp_percent_by_players, n)
	battle.monster_damage_percent = _by_players(battle.rules.monster_damage_percent_by_players, n)


func _by_players(values: PackedInt32Array, n: int) -> int:
	if values.is_empty():
		return 100
	return values[clampi(n - 1, 0, values.size() - 1)]


func _spawn_hero(hs: HeroSetup, index: int) -> void:
	var c: ClassData = hs.class_data
	var u: Unit = battle._spawning._new_unit(Unit.Kind.HERO, Unit.Team.HEROES, c.id)
	var h: HeroState = HeroState.new()
	u.hero = h
	h.class_data = c
	h.player_id = hs.player_id
	var hp_percent: int = 100
	if battle.setup.heroes.size() == 1:
		hp_percent = battle.rules.solo_hp_percent
		h.last_breath = battle.rules.solo_last_breath
		if battle.setup.fathom == 0:
			if battle.rules.solo_f0_hp_percent >= 0:
				hp_percent = battle.rules.solo_f0_hp_percent
			h.last_breath = h.last_breath and battle.rules.solo_f0_last_breath
	for m: ModifierData in hs.modifiers:
		hp_percent = hp_percent * m.max_hp_percent / 100
		h.cooldown_percent = h.cooldown_percent * m.cooldown_percent / 100
		h.last_face_blank = h.last_face_blank or m.last_face_blank
	u.max_hp = maxi(1, roundi(float(c.max_hp * hp_percent) / 100.0))
	u.hp = u.max_hp if hs.start_hp < 0 else clampi(hs.start_hp, 1, u.max_hp)
	u.push_immune = c.push_immune
	u.canal_walker = c.canal_walker
	h.tray_size = c.tray_size if c.tray_size > 0 else battle.rules.tray_size
	for gid: StringName in h.group_ids():
		h.groups[gid] = GroupState.new(gid)
	h.hand = CardHand.new(c, battle.hero_rng)
	var spawns: Array[Vector2i] = battle.board.arena.hero_spawns
	var want: Vector2i = spawns[index] if index < spawns.size() else Vector2i.ZERO
	battle._spawning._place_new(u, want)


func _build_encounter() -> void:
	var enc: EncounterData = battle.setup.encounter
	var n: int = battle.setup.heroes.size()
	var mult: float = battle.rules.threat_base + battle.rules.threat_per_player * float(n)
	var fathom_mult: float = 1.0 + float(battle.setup.fathom * battle.rules.fathom_threat_percent) / 100.0
	battle.threat_budget = floori(float(battle.rules.base_threat) * mult * fathom_mult + 1e-6)
	if enc.threat_budget_override > 0:
		battle.threat_budget = enc.threat_budget_override
	if enc.deepening > 0:
		battle.intent_damage_bonus += enc.deepening
	if enc.boss != null:
		battle._spawning._build_boss_encounter(enc)
		return
	var mix_budget: int = battle.threat_budget
	var roster: Array[EnemyData] = []
	if enc.elite != null and not enc.elites_by_players.is_empty():
		var elites: int = enc.elites_by_players[mini(n, enc.elites_by_players.size()) - 1]
		for k: int in elites:
			roster.append(enc.elite)
			if not enc.exact_mix:
				mix_budget -= enc.elite.threat
	if enc.exact_mix:
		# Authored counts, scaled for the party and Fathom. No filler.
		roster.append_array(battle._spawning._exact_roster(enc.enemies, enc.counts))
	else:
		var base: int = 0
		var cheapest: EnemyData = null
		for i: int in enc.enemies.size():
			base += enc.enemies[i].threat * enc.counts[i]
			if cheapest == null or enc.enemies[i].threat < cheapest.threat:
				cheapest = enc.enemies[i]
		var used: int = 0
		if base > 0:
			var scale: float = float(mix_budget) / float(base)
			for i: int in enc.enemies.size():
				var count: int = floori(float(enc.counts[i]) * scale + 1e-6)
				for k: int in count:
					roster.append(enc.enemies[i])
					used += enc.enemies[i].threat
		while cheapest != null and mix_budget - used >= cheapest.threat:
			roster.append(cheapest)
			used += cheapest.threat
	# Seeded shuffle so each fight surfaces in a different order.
	for i: int in range(roster.size() - 1, 0, -1):
		var j: int = battle.rng.range_int(0, i)
		var tmp: EnemyData = roster[i]
		roster[i] = roster[j]
		roster[j] = tmp
	var total: int = 0
	for e: EnemyData in roster:
		total += e.threat
	var start_threat: int = ceili(float(total * battle.rules.start_threat_percent) / 100.0)
	var present: int = 0
	var idx: int = 0
	var spawns: Array[Vector2i] = battle.board.arena.monster_spawns
	var cap: int = battle.monster_cap()
	var surface_bells: int = enc.surfacing_bells_override if enc.surfacing_bells_override > 0 else battle.rules.surfacing_bells
	while idx < roster.size() and present < start_threat and idx < cap:
		var want: Vector2i = spawns[idx] if idx < spawns.size() else Vector2i.ZERO
		battle._spawning._spawn_monster(roster[idx], want)
		present += roster[idx].threat
		idx += 1
	var rest: int = roster.size() - idx
	for k: int in rest:
		var s: Battle.Spawn = Battle.Spawn.new()
		s.enemy = roster[idx + k]
		s.bell = 1 + (k * surface_bells) / maxi(rest, 1)
		battle._spawn_queue.append(s)
	battle._spawning._arm_waves(enc)


## 1-player counts scaled by the party threat multiplier and Fathom.
func _exact_roster(enemies: Array[EnemyData], counts: PackedInt32Array) -> Array[EnemyData]:
	var roster: Array[EnemyData] = []
	var n: int = battle.setup.heroes.size()
	var mult: float = battle.rules.threat_base + battle.rules.threat_per_player * float(n)
	var fathom_mult: float = 1.0 + float(battle.setup.fathom * battle.rules.fathom_threat_percent) / 100.0
	var party_scale: float = mult * fathom_mult
	if battle.setup.encounter != null and battle.setup.encounter.skip_party_scale:
		party_scale = 1.0
	for i: int in enemies.size():
		var written: int = counts[i] if i < counts.size() else 0
		var count: int = maxi(0, floori(float(written) * party_scale + 1e-6))
		for k: int in count:
			roster.append(enemies[i])
	return roster


func _arm_waves(enc: EncounterData) -> void:
	if enc.next_waves.is_empty():
		return
	_plans.clear()
	var opening := WaveData.new()
	opening.id = enc.id
	opening.max_bells = enc.max_bells
	opening.enemies = enc.enemies
	opening.counts = enc.counts
	_plans.append(opening)
	for w: WaveData in enc.next_waves:
		_plans.append(w)
	for u: Unit in battle.monsters():
		u.wave = 0
	for s: Battle.Spawn in battle._spawn_queue:
		s.wave = 0
	battle.wave_roster = battle.monsters().size() + battle._spawn_queue.size()
	battle.wave_index = 0
	battle.wave_start_bell = 0


## True while a later wave has not been queued yet.
func waves_pending() -> bool:
	return battle.wave_index < _plans.size() - 1


## At the end of a Bell, before wellsprings bubble. The next wave is queued
## ahead of leftovers, and its opening share is due on the following Bell,
## so this Bell is the breather.
func _maybe_advance_wave() -> void:
	if not waves_pending():
		return
	var plan: WaveData = _plans[battle.wave_index]
	var elapsed: int = battle.bell_index - battle.wave_start_bell
	var left: int = battle._spawning._wave_left(battle.wave_index)
	var by_count: bool = left <= 1 and left < battle.wave_roster
	var by_bells: bool = plan.max_bells > 0 and elapsed >= plan.max_bells
	if not by_count and not by_bells:
		return
	battle.wave_index += 1
	var nxt: WaveData = _plans[battle.wave_index]
	var surface_bell: int = battle.bell_index + 1
	battle.wave_start_bell = surface_bell
	battle._spawning._queue_wave(nxt, surface_bell)
	battle._emit(battle.T.WAVE_ADVANCED, -1, -1, battle.wave_index, nxt.id)


func _wave_left(index: int) -> int:
	var n: int = 0
	for u: Unit in battle.monsters():
		if u.wave == index:
			n += 1
	for s: Battle.Spawn in battle._spawn_queue:
		if s.wave == index:
			n += 1
	for s: Battle.Spawn in battle._bubbling:
		if s.wave == index:
			n += 1
	return n


func _queue_wave(plan: WaveData, surface_bell: int) -> void:
	var roster: Array[EnemyData] = battle._spawning._exact_roster(plan.enemies, plan.counts)
	for i: int in range(roster.size() - 1, 0, -1):
		var j: int = battle.rng.range_int(0, i)
		var tmp: EnemyData = roster[i]
		roster[i] = roster[j]
		roster[j] = tmp
	var total: int = 0
	for e: EnemyData in roster:
		total += e.threat
	var start_threat: int = ceili(float(total * battle.rules.start_threat_percent) / 100.0)
	var idx: int = 0
	var present: int = 0
	while idx < roster.size() and present < start_threat:
		present += roster[idx].threat
		idx += 1
	var rest: int = roster.size() - idx
	# Ahead of leftovers, so this wave's opening share takes the wells on the breather.
	var block: Array[Battle.Spawn] = []
	for k: int in idx:
		var s: Battle.Spawn = Battle.Spawn.new()
		s.enemy = roster[k]
		s.bell = surface_bell
		s.wave = battle.wave_index
		block.append(s)
	for k: int in rest:
		var s_rest: Battle.Spawn = Battle.Spawn.new()
		s_rest.enemy = roster[idx + k]
		s_rest.bell = surface_bell + 1 + (k * battle.rules.surfacing_bells) / maxi(rest, 1)
		s_rest.wave = battle.wave_index
		block.append(s_rest)
	var tail: Array[Battle.Spawn] = []
	tail.assign(battle._spawn_queue)
	battle._spawn_queue.clear()
	battle._spawn_queue.append_array(block)
	battle._spawn_queue.append_array(tail)
	battle.wave_roster = roster.size()


func _new_unit(kind: Unit.Kind, team: Unit.Team, unit_name: StringName) -> Unit:
	var u: Unit = Unit.new()
	u.id = battle._next_id
	battle._next_id += 1
	u.kind = kind
	u.team = team
	u.name = unit_name
	battle.units.append(u)
	battle._by_id[u.id] = u
	return u


func _place_new(u: Unit, want: Vector2i) -> void:
	var h: Vector2i = want
	if not battle.board.is_free(u, h):
		h = battle.board.nearest_free(u, want, false)
	battle.board.place(u, h)


func _spawn_monster(e: EnemyData, want: Vector2i) -> Unit:
	var u: Unit = battle._spawning._new_unit(Unit.Kind.MONSTER, Unit.Team.MONSTERS, e.id)
	u.enemy = e
	var hp: float = float(e.max_hp) * (1.0 + float(battle.setup.fathom * battle.rules.fathom_hp_percent) / 100.0)
	# Adds take the party-scale HP percent. The boss does not.
	if not e.boss:
		var scale: PartyScaleData = party_scale()
		if scale != null:
			hp *= 1.0 + float(scale.at(scale.add_hp_percent, battle.party_at_start)) / 100.0
	if not e.boss:
		hp *= float(battle.monster_hp_percent) / 100.0
	if e.elite:
		hp *= battle.rules.elite_hp_base + battle.rules.elite_hp_per_player * float(battle.setup.heroes.size())
	if e.boss and battle.setup.encounter != null and battle.setup.encounter.boss_hp_percent != 100:
		hp *= float(battle.setup.encounter.boss_hp_percent) / 100.0
	u.max_hp = maxi(1, roundi(hp))
	u.hp = u.max_hp
	u.move = e.move
	u.canal_born = e.canal_born
	u.canal_bound = e.canal_bound
	u.push_immune = e.immovable
	var mould: GuardData = battle._spawning._active_guard(u, GuardData.Kind.MOULD)
	battle._night3.after_spawn(u)
	var shell: GuardData = battle._spawning._active_guard(u, GuardData.Kind.BARNACLE)
	if mould != null:
		u.shell = maxi(mould.shell, 1)
		u.shell_guard = mould
	elif shell != null and shell.shell > 0:
		u.shell = shell.shell
		u.shell_guard = shell
	if e.off_board:
		u.off_board = true
	else:
		battle._spawning._place_new(u, want)
	for i: int in e.start_statuses.size():
		var stacks: int = e.start_status_stacks[i] if i < e.start_status_stacks.size() else 1
		battle._apply_status(u, e.start_statuses[i], stacks, null)
	return u


func _count_monsters_spawned() -> int:
	var n: int = 0
	for u: Unit in battle.units:
		if u.kind == Unit.Kind.MONSTER:
			n += 1
	return n


# --- Cards ------------------------------------------------------------------

## Fills every empty, unlocked hand slot (fight start, or after a play
## when a slot found nothing to draw).

## True when `u` already has as many `s` alive as its cap allows.
func summon_capped(u: Unit, s: SummonData) -> bool:
	var alive: int = 0
	for v: Unit in battle.units:
		if v.alive and v.owner_id == u.id and v.summon == s:
			alive += 1
	return alive >= s.cap


func _summon(u: Unit, card: CardData, ctx: Battle.PlayContext) -> Unit:
	var s: SummonData = card.summon
	if s.cap_replaces_oldest:
		_put_out_oldest(u, s)
	var v: Unit = battle._spawning._new_unit(Unit.Kind.SUMMON, u.team, s.id)
	v.summon = s
	v.owner_id = u.id
	v.summon_card = card.id
	v.max_hp = (card.summon_hp if card.summon_hp > 0 else s.max_hp) + ctx.summon_hp_bonus
	v.hp = v.max_hp
	v.move = s.move
	v.bells_left = card.summon_bells if card.summon_bells > 0 else s.duration_bells
	if card.group != CardData.Group.RITES and card.duration_bells > 0:
		# A Calls card that says how long its object lasts (Butter Churn): [S] adds Bells.
		v.bells_left = card.duration_bells + ctx.bells_bonus
	v.bump_stacks = s.bump_status_stacks + ctx.bump_stacks
	if s.bell_thump_from_force:
		v.bell_damage = ctx.damage_bonus
	v.nibble_stacks = ctx.nibble_stacks
	v.death_burst = ctx.death_burst
	v.death_status = ctx.death_status
	var at: Vector2i = ctx.hex
	var squatter: Unit = battle.board.unit_at(at)
	if squatter != null or not battle.board.can_stand(v, at):
		# The posted hex was taken while the Fuse burned (Lamb in a Crate).
		at = battle.board.nearest_free(v, ctx.hex, true)
	battle.board.place(v, at)
	var e: BattleEvent = battle._emit(battle.T.SUMMONED, u.id, v.id, v.max_hp, s.id)
	e.hex = at
	if card.land_damage > 0:
		if squatter != null and squatter.on_board():
			battle._deal_damage(v, squatter, card.land_damage, u.id, false, s.id)
		for i: int in 6:
			var lm: Unit = battle.board.unit_at(v.hex + HexCoord.DIRECTIONS[i])
			if lm != null and lm != squatter and lm.team != u.team and lm.on_board():
				battle._deal_damage(v, lm, card.land_damage, u.id, false, s.id)
	if s.span >= 2 and ctx.hexes.size() >= 2:
		var w: Unit = battle._spawning._new_unit(Unit.Kind.SUMMON, u.team, s.id)
		w.summon = s
		w.owner_id = u.id
		w.summon_card = card.id
		w.max_hp = v.max_hp
		w.hp = v.hp
		w.bells_left = v.bells_left
		w.bump_stacks = v.bump_stacks
		w.link_id = v.id
		v.link_id = w.id
		battle.board.place(w, ctx.hexes[1])
		var e2: BattleEvent = battle._emit(battle.T.SUMMONED, u.id, w.id, w.max_hp, s.id)
		e2.hex = ctx.hexes[1]
	if s.land_damage_adjacent_monsters > 0:
		# A Rite that widens the owner's lamps (Pilot Flame) widens the landing too.
		var reach: int = 1 + (u.status_sum(&"summon_radius_bonus") if s.bell_status_monsters != &"" else 0)
		for m: Unit in battle.monsters():
			if m.team != u.team and HexCoord.distance_v(m.hex, v.hex) <= reach:
				battle._deal_damage(v, m, s.land_damage_adjacent_monsters, u.id, false, s.id)
	if s.bell_butter_adjacent:
		battle._effects._churn_butter(v, u)
	battle._intents._summon_declare(v)
	return v


## A placement past the cap puts out the owner's oldest one (lamps).
func _put_out_oldest(u: Unit, s: SummonData) -> void:
	var mine: Array[Unit] = []
	for v: Unit in battle.units:
		if v.alive and v.owner_id == u.id and v.summon == s:
			mine.append(v)
	if mine.size() < s.cap:
		return
	var oldest: Unit = mine[0]
	for v: Unit in mine:
		if v.id < oldest.id:
			oldest = v
	oldest.alive = false
	battle.board.remove(oldest)
	battle._emit(battle.T.SUMMON_EXPIRED, u.id, oldest.id, 0, oldest.name)


# --- Guards (core rules 6.5) -------------------------------------------------

## Raises Riposte on `m` in place of an intent; it lasts until the next Bell.

func _tick_summons() -> void:
	for v: Unit in battle.units:
		if v.kind != Unit.Kind.SUMMON or not v.alive or v.bells_left <= 0:
			continue
		v.bells_left -= 1
		if v.bells_left == 0:
			battle._spawning._expire_summon(v)


func _expire_summon(v: Unit) -> void:
	v.alive = false
	battle.board.remove(v)
	for it: Intent in battle.live_intents_of(v):
		battle.intents.erase(it)
	battle._emit(battle.T.SUMMON_EXPIRED, v.owner_id, v.id, 0, v.name)


func _surface() -> void:
	if battle.wellsprings_sealed:
		battle._bubbling.clear()
		return
	for s: Battle.Spawn in battle._bubbling:
		var occupant: Unit = battle.board.unit_at(s.hex)
		if occupant != null:
			battle._deal_damage(null, occupant, battle.rules.surfacing_damage, -1, false, &"surfacing")
		var m: Unit = battle._spawning._spawn_monster(s.enemy, s.hex)
		m.wave = s.wave
		var e: BattleEvent = battle._emit(battle.T.SURFACED, -1, m.id, m.hp, m.name)
		e.hex = m.hex
	battle._bubbling.clear()


## Most monsters on the board at once (core rules 11).
func monster_cap() -> int:
	return battle.rules.monster_cap_base + battle.rules.monster_cap_per_player * battle.setup.heroes.size()


## Boss adds on the board at once. Further adds stay queued until one dies.
func add_alive_cap() -> int:
	var scale: PartyScaleData = party_scale()
	var players: int = battle.party_at_start if battle.party_at_start > 0 else battle.setup.heroes.size()
	if scale != null:
		return scale.add_cap_base + scale.add_cap_per_player * players
	return 4 + 2 * battle.setup.heroes.size()


## Party tables for this fight's boss, or null when the fight has none.
func party_scale() -> PartyScaleData:
	var enc: EncounterData = battle.setup.encounter
	if enc != null and enc.boss != null and enc.boss.party_scale != null:
		return enc.boss.party_scale
	for m: Unit in battle.monsters():
		if m.enemy != null and m.enemy.party_scale != null:
			return m.enemy.party_scale
	return null


## Offsets a marked intent uses now. Ring intents grow to the party table.
func scaled_offsets(data: IntentData) -> Array[Vector2i]:
	if data == null:
		var empty: Array[Vector2i] = []
		return empty
	var scale: PartyScaleData = party_scale()
	if scale == null or not scale.is_ring(data.id):
		return data.offsets
	var rings_n: int = scale.at(scale.toll_rings, battle.party_at_start)
	if rings_n <= 1:
		return data.offsets
	return HexCoord.rings(Vector2i.ZERO, rings_n)


## One ring or swing that caught enough heroes spawns `clump_adds` adds.
## One resolving intent spawns that many, not one per hero. A full add cap
## spawns none. The hex is the first free wellspring in arena order, else
## the nearest free hex in board order.
func clump_on_hit(owner: Unit, it: Intent, victims: Array[Unit]) -> void:
	if owner == null or owner.enemy == null or it == null or it.data == null:
		return
	var scale: PartyScaleData = owner.enemy.party_scale
	if scale == null or scale.clump_heroes <= 0 or scale.clump_adds <= 0 or scale.clump_add == null:
		return
	if not scale.is_ring(it.data.id) and not scale.is_swing(it.data.id):
		return
	var caught: int = 0
	for v: Unit in victims:
		if v.is_hero():
			caught += 1
	if caught < scale.clump_heroes:
		return
	var room: int = battle.add_alive_cap() - _adds_alive() - battle._bubbling.size()
	var left: int = mini(scale.clump_adds, room)
	while left > 0:
		var want: Vector2i = _clump_hex(scale.clump_add, owner.hex)
		var add: Unit = _spawn_monster(scale.clump_add, want)
		var ev: BattleEvent = battle._emit(battle.T.SURFACED, owner.id, add.id, add.hp, add.name, "clump")
		ev.hex = add.hex
		left -= 1


## First free wellspring in arena order, else the nearest free hex to `near`.
## Equal distances keep the earlier hex in board order.
func _clump_hex(data: EnemyData, near: Vector2i) -> Vector2i:
	var probe: Unit = Unit.new()
	probe.canal_born = data.canal_born
	probe.canal_bound = data.canal_bound
	for h: Vector2i in battle.board.arena.wellsprings:
		if battle.board.is_free(probe, h):
			return h
	var best: Vector2i = near
	var best_d: int = 1 << 30
	var found: bool = false
	for h: Vector2i in battle.board.hexes():
		if not battle.board.is_free(probe, h):
			continue
		var d: int = HexCoord.distance_v(h, near)
		if d < best_d:
			best_d = d
			best = h
			found = true
	return best if found else near


## Heroes one Clapper Swing strikes. Other intents strike one line.
func clapper_hits(data: IntentData) -> int:
	if data == null:
		return 1
	var scale: PartyScaleData = party_scale()
	if scale == null or not scale.is_swing(data.id):
		return 1
	return maxi(scale.at(scale.clapper_hits, battle.party_at_start), 1)


## Adds surfaced by one toll. The authored batch is the fallback.
func toll_batch(adds: BossAddsData) -> int:
	var scale: PartyScaleData = party_scale()
	if scale != null and not scale.toll_spawns.is_empty():
		return maxi(scale.at(scale.toll_spawns, battle.party_at_start), 1)
	return maxi(adds.batch, 1)


## Bells a routine waits on the attention cap before it ends.
## Adds in a party-scaled fight reach that threshold sooner. The boss does not.
func attention_wait_limit(m: Unit) -> int:
	var base: int = battle.rules.routine_wait_bells
	if m == null or m.enemy == null or m.enemy.boss:
		return base
	var scale: PartyScaleData = party_scale()
	if scale == null:
		return base
	var sooner: int = scale.at(scale.attention_bells_sooner, battle.party_at_start)
	return maxi(0, base - sooner)


func _adds_alive() -> int:
	var n: int = 0
	for m: Unit in battle.monsters():
		if m.enemy == null or not m.enemy.boss:
			n += 1
	return n


func _bubble() -> void:
	if battle.wellsprings_sealed:
		return
	var boss_fight: bool = battle.setup.encounter != null and battle.setup.encounter.boss != null
	# A boss fight's adds follow the add cap. The boss does not take one of
	# those slots, and the ordinary monster cap does not cut the toll short.
	var room: int = battle.monster_cap() - battle.monsters().size() - battle._bubbling.size()
	if boss_fight:
		room = battle.add_alive_cap() - battle._spawning._adds_alive() - battle._bubbling.size()
	var active: Array[Vector2i] = []
	for i: int in mini(battle.wellspring_count, battle.board.arena.wellsprings.size()):
		active.append(battle.board.arena.wellsprings[i])
	if active.is_empty() and not boss_fight:
		return
	var used: int = 0
	for s: Battle.Spawn in battle._spawn_queue.duplicate():
		if s.bell > battle.bell_index + 1:
			continue
		if used >= room:
			s.bell = battle.bell_index + 2
			continue
		# A toll larger than the open wells still comes up together. The
		# rest take the nearest free hex, the same way a clump add does.
		if used < active.size():
			s.hex = active[battle._ws_cursor % active.size()]
			battle._ws_cursor += 1
		elif boss_fight:
			s.hex = battle._spawning._clump_hex(s.enemy, _boss_hex())
		else:
			s.bell = battle.bell_index + 2
			continue
		used += 1
		battle._spawn_queue.erase(s)
		battle._bubbling.append(s)
		var e: BattleEvent = battle._emit(battle.T.WELLSPRING_BUBBLING, -1, -1, 0, s.enemy.id)
		e.hex = s.hex


func _boss_hex() -> Vector2i:
	for m: Unit in battle.monsters():
		if m.enemy != null and m.enemy.boss:
			return m.hex
	return Vector2i.ZERO


# --- Boss phases (Night 1: Old Gloam) ---------------------------------------

func _build_boss_encounter(enc: EncounterData) -> void:
	var boss: EnemyData = enc.boss
	var spawns: Array[Vector2i] = battle.board.arena.monster_spawns
	var want: Vector2i = spawns[0] if not spawns.is_empty() else Vector2i.ZERO
	battle._spawning._spawn_monster(boss, want)
	# Night 5 queues the authored add lists itself (mixed threats do not
	# survive the equal split). Other bosses keep the threat budget.
	if enc.rhythm_goal != null:
		return
	# 1-player add budget. The party threat curve is not applied; each phase's
	# list is repeated once per player in `_scaled_roster`.
	battle._add_shares = battle._spawning._add_shares_for(boss, battle._spawning._solo_add_threat(enc))
	for i: int in boss.phases.size():
		var adds: BossAddsData = boss.phases[i].adds
		if adds != null and adds.every_bells > 0:
			battle._spawning._queue_batched(adds, battle._add_shares[i])
	# The opening phase's spread adds start with the fight, the same way a
	# later phase queues them at its break.
	if not boss.phases.is_empty():
		var opening: BossAddsData = boss.phases[0].adds
		if opening != null and opening.surface_bells > 0 and battle._add_shares.size() > 0:
			battle._spawning._queue_spread(opening, battle._add_shares[0])


## Add threat at 1 player. Fathom scales it; party size does not.
func _solo_add_threat(enc: EncounterData) -> int:
	var fathom_num: int = 100 + battle.setup.fathom * battle.rules.fathom_threat_percent
	return (battle.rules.base_threat * fathom_num * enc.add_threat_percent) / 10000


## Share of the 1-player add threat for each phase. Earlier phases take their
## percent, floored. The last phase that has adds takes what is left.
func _add_shares_for(boss: EnemyData, add_threat: int) -> Array[int]:
	var shares: Array[int] = []
	shares.resize(boss.phases.size())
	shares.fill(0)
	var idxs: Array[int] = []
	for i: int in boss.phases.size():
		var adds: BossAddsData = boss.phases[i].adds
		if adds != null and adds.threat_percent > 0 and not adds.enemies.is_empty():
			idxs.append(i)
	var used: int = 0
	for k: int in idxs.size():
		var i: int = idxs[k]
		var share: int
		if k == idxs.size() - 1:
			share = maxi(add_threat - used, 0)
		else:
			share = (add_threat * boss.phases[i].adds.threat_percent) / 100
			used += share
		shares[i] = share
	return shares


## Monsters bought with `budget` threat. One enemy type spends as many as its
## threat divides. Several types each spend the same amount: the greatest
## total at most `budget / types` that every type's threat divides.
func _adds_roster(adds: BossAddsData, budget: int) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	if adds.enemies.is_empty() or budget <= 0:
		return out
	var counts: Array[int] = []
	counts.resize(adds.enemies.size())
	counts.fill(0)
	if adds.enemies.size() == 1:
		counts[0] = budget / maxi(adds.enemies[0].threat, 1)
	else:
		var spend: int = budget / adds.enemies.size()
		var changed: bool = true
		var guard: int = 0
		while changed and guard < 8:
			changed = false
			guard += 1
			for e: EnemyData in adds.enemies:
				var step: int = maxi(e.threat, 1)
				var snapped: int = (spend / step) * step
				if snapped != spend:
					spend = snapped
					changed = true
		for i: int in adds.enemies.size():
			counts[i] = spend / maxi(adds.enemies[i].threat, 1)
	var remaining: int = 0
	for n: int in counts:
		remaining += n
	var row: int = 0
	while remaining > 0:
		for i: int in adds.enemies.size():
			if row < counts[i]:
				out.append(adds.enemies[i])
				remaining -= 1
		row += 1
	var spent: int = 0
	for i: int in adds.enemies.size():
		spent += counts[i] * maxi(adds.enemies[i].threat, 1)
	# Indivisible threat rounds up to one Spawnling, not a Spawnling per point.
	if budget > spent:
		var extra: EnemyData = load("res://data/enemies/spawnling.tres") as EnemyData
		if extra != null:
			out.append(extra)
	return out


## The 1-player roster, repeated once per player.
func _scaled_roster(adds: BossAddsData, solo_share: int) -> Array[EnemyData]:
	var one: Array[EnemyData] = battle._spawning._adds_roster(adds, solo_share)
	var out: Array[EnemyData] = []
	var players: int = maxi(battle.setup.heroes.size(), 1)
	for _n: int in players:
		for e: EnemyData in one:
			out.append(e)
	return out


func _queue_batched(adds: BossAddsData, budget: int) -> void:
	var roster: Array[EnemyData] = battle._spawning._scaled_roster(adds, budget)
	var idx: int = 0
	var bell: int = adds.first_bell
	var batch: int = battle._spawning.toll_batch(adds)
	while idx < roster.size():
		var n: int = mini(batch, roster.size() - idx)
		for j: int in n:
			var s: Battle.Spawn = Battle.Spawn.new()
			s.enemy = roster[idx + j]
			s.bell = bell
			battle._spawn_queue.append(s)
		idx += n
		bell += adds.every_bells


func _queue_spread(adds: BossAddsData, budget: int) -> void:
	var roster: Array[EnemyData] = battle._spawning._scaled_roster(adds, budget)
	var span: int = maxi(adds.surface_bells, 1)
	# s.bell is the Bell the add surfaces on. Between Bells the next bubble
	# already passed, so the first one waits for the bubble after this one.
	var start: int = battle.bell_index + 1
	if battle.tick != battle.last_bell_tick:
		start += 1
	for k: int in roster.size():
		var s: Battle.Spawn = Battle.Spawn.new()
		s.enemy = roster[k]
		s.bell = start + (k * span) / maxi(roster.size(), 1)
		battle._spawn_queue.append(s)


func _phase(m: Unit) -> BossPhaseData:
	if m.enemy == null or m.enemy.phases.is_empty():
		return null
	return m.enemy.phases[mini(m.phase_index, m.enemy.phases.size() - 1)]


func _active_intent(m: Unit) -> IntentData:
	var phase: BossPhaseData = battle._spawning._phase(m)
	if phase != null and phase.intent != null:
		return phase.intent
	return m.enemy.intent


func _active_alternate(m: Unit) -> IntentData:
	var phase: BossPhaseData = battle._spawning._phase(m)
	if phase != null:
		return phase.alternate_intent
	return m.enemy.alternate_intent


func _active_snap(m: Unit) -> IntentData:
	var phase: BossPhaseData = battle._spawning._phase(m)
	if phase != null:
		return phase.snap_intent
	return m.enemy.snap_intent


func _guard_in(guards: Array[GuardData], kind: GuardData.Kind) -> GuardData:
	for g: GuardData in guards:
		if g.kind == kind:
			return g
	return null


func _active_guard(m: Unit, kind: GuardData.Kind) -> GuardData:
	var phase: BossPhaseData = battle._spawning._phase(m)
	if phase != null:
		return battle._spawning._guard_in(phase.guards, kind)
	if m.enemy == null:
		return null
	return m.enemy.guard(kind)


func _check_boss_phase(m: Unit) -> void:
	if m.enemy == null or m.enemy.phases.is_empty():
		return
	while m.phase_index + 1 < m.enemy.phases.size():
		var cur: BossPhaseData = m.enemy.phases[m.phase_index]
		if cur.hold_until_mould_break and battle._damage.is_moulded(m):
			break
		var nxt: BossPhaseData = m.enemy.phases[m.phase_index + 1]
		if m.hp * 100 >= nxt.hp_below_percent * m.max_hp:
			break
		m.phase_index += 1
		battle._spawning._enter_phase(m, nxt)


## After the Mould shatters, enter the next phase even at full HP.
func _advance_after_mould(m: Unit) -> void:
	if m.enemy == null or m.enemy.phases.is_empty():
		return
	if m.phase_index + 1 >= m.enemy.phases.size():
		return
	var cur: BossPhaseData = m.enemy.phases[m.phase_index]
	if not cur.hold_until_mould_break:
		return
	m.phase_index += 1
	battle._spawning._enter_phase(m, m.enemy.phases[m.phase_index])
	battle._spawning._check_boss_phase(m)


func _enter_phase(m: Unit, phase: BossPhaseData) -> void:
	battle._intents.runner.break_routine(m, "phase")
	for it: Intent in battle.live_intents_of(m):
		battle.intents.erase(it)
		battle._emit(battle.T.TELEGRAPH_CANCELLED, m.id, -1, it.uid, &"phase")
	if m.riposte != null:
		m.riposte = null
		battle._emit(battle.T.RIPOSTE_ENDED, m.id, -1, 0, &"phase")
	m.riposte_due = false
	var mould: GuardData = battle._spawning._guard_in(phase.guards, GuardData.Kind.MOULD)
	var shell: GuardData = battle._spawning._guard_in(phase.guards, GuardData.Kind.BARNACLE)
	if mould != null:
		m.shell = maxi(mould.shell, 1)
		m.shell_guard = mould
	elif shell != null and shell.shell > 0:
		m.shell = shell.shell
		m.shell_guard = shell
	else:
		m.shell = 0
		m.shell_guard = null
	if battle.setup.encounter != null and battle.setup.encounter.rhythm_goal != null:
		battle._night5.on_phase(m.phase_index)
	elif phase.adds != null and phase.adds.surface_bells > 0 and m.phase_index < battle._add_shares.size():
		battle._spawning._queue_spread(phase.adds, battle._add_shares[m.phase_index])
	if phase.seal_wellsprings:
		battle._spawning._seal_wellsprings()
	var detail: String = ""
	if not phase.routines.is_empty():
		var opened: StringName = battle._intents.runner.begin_opening(m, phase)
		detail = String(opened)
		m.alternate_next = false
	elif phase.opening_intent != null:
		battle._spawning._declare_opening(m, phase.opening_intent)
		detail = String(phase.opening_intent.id)
		m.alternate_next = phase.opening_intent != phase.alternate_intent
	else:
		m.alternate_next = false
	if phase.seal_wellsprings:
		detail += ",sealed" if not detail.is_empty() else "sealed"
	battle._emit(battle.T.PHASE_CHANGED, m.id, -1, m.phase_index, phase.id, detail)


## Opening telegraph from the boss's current hex, with no move. An opening
## that centres on a hero picks the one with the most HP.
## Between Bells the due Bell is one later, so the warning stays at least
## the intent's full Slow or Standard time.
func _declare_opening(m: Unit, data: IntentData) -> void:
	var targets: Array[Unit] = []
	for u: Unit in battle.heroes():
		if u.active():
			targets.append(u)
	var facing: int = 0
	var marked: Array[Vector2i] = []
	if data.anchor == IntentData.Anchor.AIMED:
		if not targets.is_empty():
			facing = HexCoord.direction_between(m.hex, battle._intents._nearest(m.hex, targets).hex)
	else:
		var centre: Vector2i = m.hex
		if data.centre_on_hero and not targets.is_empty():
			var best: Unit = targets[0]
			for u: Unit in targets:
				if u.hp > best.hp:
					best = u
			centre = battle._spawning._clamp_marked(m.hex, best.hex, data.marked_range)
		else:
			var reach: Dictionary[Vector2i, int] = {m.hex: 0}
			var plan: Array = battle._intents._marked_plan(m, data, reach, targets)
			if plan.is_empty():
				if targets.is_empty():
					return
				centre = battle._spawning._clamp_marked(m.hex, battle._intents._nearest(m.hex, targets).hex, data.marked_range)
			else:
				centre = plan[1]
		for o: Vector2i in data.offsets:
			marked.append(centre + o)
	battle._declare(m, data, facing, marked, false)
	if battle.bell_index < 0 or battle.tick != battle.last_bell_tick:
		battle.intents[battle.intents.size() - 1].due_bell += 1


func _clamp_marked(from: Vector2i, target: Vector2i, range_hexes: int) -> Vector2i:
	var c: Vector2i = target
	var guard: int = 0
	while HexCoord.distance_v(c, from) > range_hexes and guard < 32:
		c += HexCoord.DIRECTIONS[HexCoord.direction_between(c, from)]
		guard += 1
	return c


func _seal_wellsprings() -> void:
	battle.wellsprings_sealed = true
	battle._spawn_queue.clear()
	battle._bubbling.clear()


## Every add flees when the boss dies. Living monsters sink (not counted as
## kills, and a Brinebloat does not burst). Adds still queued or bubbling
## never surface. Hero summons stay.
func _flee_adds(boss: Unit) -> void:
	if boss.kneeling:
		return
	battle._spawn_queue.clear()
	battle._bubbling.clear()
	for m: Unit in battle.monsters():
		if m == boss or (m.enemy != null and m.enemy.boss):
			continue
		m.hp = 0
		m.alive = false
		battle.board.remove(m)
		for it: Intent in battle.live_intents_of(m):
			battle.intents.erase(it)
			battle._emit(battle.T.TELEGRAPH_CANCELLED, m.id, -1, it.uid, &"fled")
		battle.monsters_fled += 1
		battle._emit(battle.T.FLED, boss.id, m.id, 0, m.name, "fled")


# --- Monster and summon behaviour (core rules 16.6) -------------------------

## An intent's damage on one building hex. At 0 HP the building falls.
func _damage_building(h: Vector2i, amount: int, actor: int, cause: StringName) -> void:
	if amount <= 0 or not battle.board.is_building(h):
		return
	var before: int = battle.board.building_hp_of(h)
	var lost: int = mini(amount, before)
	if lost <= 0:
		return
	battle.board.building_hp[h] = before - lost
	var hit: BattleEvent = battle._emit(battle.T.BUILDING_DAMAGED, actor, -1, lost, cause)
	hit.hex = h
	if before - lost <= 0:
		var one: Array[Vector2i] = []
		one.append(h)
		battle._spawning._fall_buildings(one, &"damage")


## Standing buildings in `hexes` become street. `reason` is "damage" or "loss".
func _fall_buildings(hexes: Array[Vector2i], reason: StringName) -> void:
	var gone: Array[Vector2i] = []
	for h: Vector2i in hexes:
		if not battle.board.is_building(h):
			continue
		battle.board.fall_building(h)
		battle.buildings_fallen += 1
		gone.append(h)
	if gone.is_empty():
		return
	var ev: BattleEvent = battle._emit(battle.T.BUILDING_FELL, -1, -1, gone.size(), reason)
	ev.hexes = gone
	if gone.size() == 1:
		ev.hex = gone[0]
