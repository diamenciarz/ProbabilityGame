class_name CampaignRun
extends RefCounted
## The host's campaign night. Pure state: no Node, no scene tree, no input.
## Screens call these methods and render the phase. Solo play is a host with
## no clients, so the same run drives a solo night.
##
## Renown recorded per cleared fight node (a map fight or the boss), not per tide.

const RENOWN_PER_FIGHT: int = 10

enum Phase { INTRO, MAP, TIDE, REWARD, WORKSHOP, APPROACH, OUTRO, SUMMARY, DEFEATED }

var content: NightContent
var rng: SimRng
var phase: Phase = Phase.INTRO
var node_index: int = 0
var tide_index: int = 0
## Fight nodes cleared (Lamp Quay is 1). The reward band uses this.
var fights_cleared: int = 0
var buildings_saved: int = 0
var approach_done: bool = false
var party_size: int = 1

var offers_ready: bool = false
var reward_resolved: bool = false
var last_reward_id: StringName = &""
var pending_cards: Array[CardData] = []
var pending_dice: Array[DiceData] = []
var pending_etchings: Array[EtchingData] = []
var pending_relics: Array[RelicData] = []
var relics: Array[RelicData] = []


static func start(p_content: NightContent, p_rng: SimRng) -> CampaignRun:
	var run := CampaignRun.new()
	run.content = p_content
	run.rng = p_rng if p_rng != null else SimRng.new(1)
	run.phase = Phase.INTRO
	return run


func current_node() -> MapNodeData:
	if content == null or content.night == null or content.night.map == null:
		return null
	var nodes: Array[MapNodeData] = content.night.map.nodes
	if node_index < 0 or node_index >= nodes.size():
		return null
	return nodes[node_index]


func current_tide() -> TideData:
	var tides: Array[TideData] = node_tides()
	if tide_index < 0 or tide_index >= tides.size():
		return null
	return tides[tide_index]


## Every tide of the current node, in map order.
func node_tides() -> Array[TideData]:
	var out: Array[TideData] = []
	var node := current_node()
	if node == null or content == null or content.night == null or content.night.tides == null:
		return out
	for tide_id: String in node.tide_ids:
		var tide: TideData = content.night.tides.tide(StringName(tide_id))
		if tide != null:
			out.append(tide)
	return out


func sequence_named(which: String) -> StorySequenceData:
	if content == null or content.night == null:
		return null
	if which == "outro":
		return content.night.outro
	if which == "approach":
		return content.night.approach
	return content.night.intro


func finish_intro() -> Phase:
	if phase != Phase.INTRO:
		return phase
	phase = Phase.MAP
	return phase


## From the map, enter the current node: a workshop, the boss approach, or a tide.
func begin_from_map() -> Phase:
	if phase != Phase.MAP:
		return phase
	var node := current_node()
	if node == null:
		phase = Phase.OUTRO
		return phase
	if node.kind == MapNodeData.Kind.WORKSHOP:
		phase = Phase.WORKSHOP
		return phase
	if node.kind == MapNodeData.Kind.BOSS and not approach_done:
		phase = Phase.APPROACH
		return phase
	tide_index = 0
	phase = Phase.TIDE
	return phase


## The node's fight is won. Every tide of the node was a wave of that fight.
func on_tide_cleared() -> Phase:
	if phase != Phase.TIDE:
		return phase
	var node := current_node()
	fights_cleared += 1
	if node != null and node.building != "":
		buildings_saved += 1
	var last_node: bool = content.night.map.nodes.size() <= node_index + 1
	if node != null and (node.kind == MapNodeData.Kind.BOSS or last_node):
		phase = Phase.OUTRO
		return phase
	phase = Phase.REWARD
	return phase


func on_tide_lost() -> Phase:
	if phase != Phase.TIDE:
		return phase
	phase = Phase.DEFEATED
	return phase


func retry() -> Phase:
	if phase != Phase.DEFEATED:
		return phase
	phase = Phase.TIDE
	return phase


func abandon() -> Phase:
	phase = Phase.SUMMARY
	return phase


func finish_reward() -> Phase:
	if phase != Phase.REWARD:
		return phase
	if not reward_resolved:
		last_reward_id = &"skip"
		reward_resolved = true
	reward_resolved = false
	offers_ready = false
	_clear_offers()
	node_index += 1
	tide_index = 0
	phase = Phase.MAP
	return phase


func leave_workshop() -> Phase:
	if phase != Phase.WORKSHOP:
		return phase
	node_index += 1
	tide_index = 0
	phase = Phase.MAP
	return phase


func finish_approach() -> Phase:
	if phase != Phase.APPROACH:
		return phase
	approach_done = true
	tide_index = 0
	phase = Phase.TIDE
	return phase


func finish_outro() -> Phase:
	if phase != Phase.OUTRO:
		return phase
	phase = Phase.SUMMARY
	return phase


## Encounter for the current tide. Counts are the authored mix (`exact_mix`).
## A tide whose id resolves to a boss uses that boss's phases. The other ids
## on that tide are the stand-in mix, used only when the id falls back to a
## monster that is not a boss.
func current_encounter() -> EncounterData:
	var tide := current_tide()
	var node := current_node()
	var enc := EncounterData.new()
	if tide == null:
		enc.id = &"tide"
		return enc
	enc.id = tide.id
	enc.display_name = tide.display_name
	enc.elite = null
	enc.elites_by_players = PackedInt32Array([0, 0, 0, 0, 0, 0])
	var arena: ArenaData = node.arena if node != null and node.arena != null else content.catalog.fallback_arena()
	if arena != null:
		var arenas: Array[ArenaData] = []
		arenas.append(arena)
		enc.arenas = arenas
	var roster: Array[EnemyData] = []
	var counts := PackedInt32Array()
	var boss_enemy: EnemyData = null
	for i: int in tide.enemy_ids.size():
		var resolved: EnemyData = content.resolve_enemy(StringName(tide.enemy_ids[i]))
		if resolved == null:
			continue
		if resolved.boss:
			boss_enemy = resolved
			continue
		roster.append(resolved)
		counts.append(tide.counts[i] if i < tide.counts.size() else 1)
	if boss_enemy != null:
		enc.boss = boss_enemy
		enc.add_threat_percent = _boss_add_percent(boss_enemy)
		enc.exact_mix = false
		return enc
	enc.exact_mix = true
	enc.enemies = roster
	enc.counts = counts
	enc.max_bells = tide.max_bells if tide != null else 0
	enc.next_waves = _later_waves()
	return enc


## Tides after the opening one, as waves of this same fight.
func _later_waves() -> Array[WaveData]:
	var out: Array[WaveData] = []
	var tides: Array[TideData] = node_tides()
	for i: int in range(1, tides.size()):
		out.append(_wave_from(tides[i]))
	return out


func _wave_from(tide: TideData) -> WaveData:
	var wave := WaveData.new()
	wave.id = tide.id
	wave.max_bells = tide.max_bells
	var roster: Array[EnemyData] = []
	var counts := PackedInt32Array()
	for i: int in tide.enemy_ids.size():
		var resolved: EnemyData = content.resolve_enemy(StringName(tide.enemy_ids[i]))
		if resolved == null or resolved.boss:
			continue
		roster.append(resolved)
		counts.append(tide.counts[i] if i < tide.counts.size() else 1)
	wave.enemies = roster
	wave.counts = counts
	return wave


## Add share authored on `data/encounters/<id>.tres`, or 50 when that file
## does not name one.
func _boss_add_percent(boss_enemy: EnemyData) -> int:
	var path := "res://data/encounters/%s.tres" % String(boss_enemy.id)
	if ResourceLoader.exists(path):
		var authored := load(path) as EncounterData
		if authored != null and authored.add_threat_percent > 0:
			return authored.add_threat_percent
	return 50


## Rules for the next fight. A Brass Metronome widens the Volley window.
func adjusted_rules(rules: RulesData) -> RulesData:
	if rules == null:
		return null
	var window: float = rules.volley_window_seconds
	for relic: RelicData in relics:
		if relic.effect == &"volley_window_seconds" and relic.seconds > 0.0:
			window = relic.seconds
	if window == rules.volley_window_seconds:
		return rules
	var copy := rules.duplicate() as RulesData
	copy.volley_window_seconds = window
	return copy


func prepare_offers(deck: RunDeck, card_pool: Array[CardData], dice_pool: Array[DiceData]) -> void:
	if phase != Phase.REWARD or offers_ready or deck == null:
		return
	offers_ready = true
	var band: RewardBandData = content.night.rewards.band_after(fights_cleared)
	if band == null:
		return
	if band.cards and band.card_choices > 0:
		pending_cards = deck.draft_offer(card_pool, rng, band.card_choices)
	if band.dice and band.dice_choices > 0:
		pending_dice = _pick_dice(dice_pool, band.dice_choices)
	if band.etchings and band.etching_choices > 0:
		pending_etchings = _pick_etchings(deck, band.etching_choices)
	if band.relics and band.relic_choices > 0:
		pending_relics = _pick_relics(band.relic_choices)


func apply_card(card: CardData, deck: RunDeck) -> bool:
	if not _can_take() or card == null or not pending_cards.has(card):
		return false
	if not deck.add_card(card):
		return false
	_taken(card.id)
	return true


func apply_die(die: DiceData, die_index: int, deck: RunDeck) -> bool:
	if not _can_take() or die == null or not pending_dice.has(die):
		return false
	if not deck.swap_satchel_die(die_index, die):
		return false
	_taken(die.id)
	return true


func apply_etching(etching: EtchingData, die_index: int, deck: RunDeck) -> bool:
	if not _can_take() or etching == null or not pending_etchings.has(etching):
		return false
	if deck.satchel == null:
		return false
	var index := die_index
	if index < 0 or index >= deck.satchel.dice.size() or not etching.fits(deck.satchel.dice[index]):
		index = _first_fit(etching, deck)
	if index < 0:
		return false
	var die: DiceData = deck.satchel.dice[index]
	var copy := die.duplicate(true) as DiceData
	var faces := copy.faces.duplicate()
	var at: int = etching.face_index(copy)
	if at < 0:
		return false
	faces[at] = etching.add_face
	copy.faces = faces
	var old_atts: Array[StringName] = deck.satchel.attunements.duplicate()
	deck.satchel.dice[index] = copy
	if etching.add_face == "X":
		var atts: Array[StringName] = deck.satchel.attunements.duplicate()
		while atts.size() < deck.satchel.dice.size():
			atts.append(&"")
		atts[index] = _class_element(deck)
		deck.satchel.attunements = atts
	if not BagPrice.legal(deck.rules, deck.satchel.dice, deck.satchel.attunements):
		deck.satchel.dice[index] = die
		deck.satchel.attunements = old_atts
		return false
	_taken(etching.id)
	return true


func apply_relic(relic: RelicData) -> bool:
	if not _can_take() or relic == null or not pending_relics.has(relic):
		return false
	if relic.party_only and party_size < 2:
		return false
	relics.append(relic)
	_taken(relic.id)
	return true


func skip_reward() -> void:
	if phase != Phase.REWARD or reward_resolved:
		return
	_taken(&"skip")


## Patch Up: no card, die, etching or relic. The night run heals the hero.
func take_patch_up() -> void:
	if phase != Phase.REWARD or reward_resolved:
		return
	_taken(&"patch_up")


func relic_candidates() -> Array[RelicData]:
	var out: Array[RelicData] = []
	if content == null or content.night == null or content.night.rewards == null:
		return out
	for relic: RelicData in content.night.rewards.relics:
		if relic.party_only and party_size < 2:
			continue
		if _owns(relic.id):
			continue
		out.append(relic)
	return out


func _can_take() -> bool:
	return phase == Phase.REWARD and not reward_resolved


func _taken(id: StringName) -> void:
	last_reward_id = id
	reward_resolved = true


func _owns(id: StringName) -> bool:
	for relic: RelicData in relics:
		if relic.id == id:
			return true
	return false


func _clear_offers() -> void:
	pending_cards.clear()
	pending_dice.clear()
	pending_etchings.clear()
	pending_relics.clear()


func _pick_dice(pool: Array[DiceData], count: int) -> Array[DiceData]:
	var candidates: Array[DiceData] = []
	for die: DiceData in pool:
		if die != null and not candidates.has(die):
			candidates.append(die)
	var offer: Array[DiceData] = []
	for i: int in count:
		if candidates.is_empty():
			break
		offer.append(candidates.pop_at(rng.pick_index(candidates.size())))
	return offer


func _pick_etchings(deck: RunDeck, count: int) -> Array[EtchingData]:
	var candidates: Array[EtchingData] = []
	for etching: EtchingData in content.night.rewards.etchings:
		if _first_fit(etching, deck) >= 0:
			candidates.append(etching)
	var offer: Array[EtchingData] = []
	for i: int in count:
		if candidates.is_empty():
			break
		offer.append(candidates.pop_at(rng.pick_index(candidates.size())))
	return offer


func _pick_relics(count: int) -> Array[RelicData]:
	var candidates: Array[RelicData] = relic_candidates()
	var offer: Array[RelicData] = []
	for i: int in count:
		if candidates.is_empty():
			break
		offer.append(candidates.pop_at(rng.pick_index(candidates.size())))
	return offer


func _first_fit(etching: EtchingData, deck: RunDeck) -> int:
	if etching == null or deck.satchel == null:
		return -1
	for i: int in deck.satchel.dice.size():
		if etching.fits(deck.satchel.dice[i]):
			return i
	return -1


func _class_element(deck: RunDeck) -> StringName:
	var group: DiceGroupData = deck.class_data.class_dice if deck.class_data != null else null
	if group == null:
		return &""
	for element: StringName in group.attunements:
		if element != &"":
			return element
	return &""
