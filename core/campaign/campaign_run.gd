class_name CampaignRun
extends RefCounted
## The host's campaign night. Pure state: no Node, no scene tree, no input.
## Screens call these methods and render the phase. Solo play is a host with
## no clients, so the same run drives a solo night.
##
## A won fight opens the next one on the Night's chart; nothing is picked
## between fights.

enum Phase { INTRO, MAP, TIDE, APPROACH, OUTRO, SUMMARY, DEFEATED }

var content: NightContent
var rng: SimRng
var phase: Phase = Phase.INTRO
var node_index: int = 0
var tide_index: int = 0
## Fight nodes cleared (Lamp Quay is 1).
var fights_cleared: int = 0
var buildings_saved: int = 0
var approach_done: bool = false
var party_size: int = 1
## Times this Night has been retried after a loss. A retry plays the same
## fights (same seed) with new dice and draws (`hero_seed`).
var retries: int = 0
## Skip lessons (menus.md, Lobby): the host chose it for this Night, so every
## tide fights its standard mix and no lesson hint shows. Only Night 1 has
## lessons; see `skip_lessons_available`.
var skip_lessons: bool = false
## Night 5: Brass Weight makes the next Bell earlier. Drawn at night start.
var brass_early: bool = true
var weight_signs_set: bool = false


static func start(p_content: NightContent, p_rng: SimRng) -> CampaignRun:
	var run := CampaignRun.new()
	run.content = p_content
	run.rng = p_rng if p_rng != null else SimRng.new(1)
	run.phase = Phase.INTRO
	if run.content != null and run.content.night != null and run.content.night.rhythm:
		run.brass_early = run.rng.range_int(0, 1) == 0
		run.weight_signs_set = true
	return run


## Whether the lobby offers Skip lessons: only Night 1 has lessons, and every
## player's profile must have cleared Night 1 (`cleared`, one flag per player).
static func skip_lessons_available(night: int, cleared: Array[bool]) -> bool:
	if night != 1 or cleared.is_empty():
		return false
	return not cleared.has(false)


## True when this Night's fights teach: lesson mixes and lesson hints.
func lessons_on() -> bool:
	return not skip_lessons


## A saved campaign loaded mid-Night: stand at the between-fight map at `node`
## with `cleared` fights won. Nothing is replayed.
func resume_at(node: int, cleared: int) -> void:
	var count: int = 0
	if content != null and content.night != null and content.night.map != null:
		count = content.night.map.nodes.size()
	node_index = clampi(node, 0, maxi(count - 1, 0))
	fights_cleared = maxi(cleared, 0)
	tide_index = 0
	phase = Phase.MAP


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


## From the map, enter the current node: the boss approach or a tide.
func begin_from_map() -> Phase:
	if phase != Phase.MAP:
		return phase
	var node := current_node()
	if node == null:
		phase = Phase.OUTRO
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
	node_index += 1
	tide_index = 0
	phase = Phase.MAP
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


## A lost fight fails the Night (core rules section 10): the party starts it
## again from its first fight, at the chart. The story intro is not replayed;
## the boss approach is.
func restart_night() -> Phase:
	if phase != Phase.DEFEATED:
		return phase
	node_index = 0
	tide_index = 0
	fights_cleared = 0
	buildings_saved = 0
	approach_done = false
	retries += 1
	phase = Phase.MAP
	return phase


## Seed of the heroes' dice rolls and card draws for a fight seeded
## `fight_seed` on attempt `retry` (0 is the first). A fixed function, so a
## test or replay of the same retry deals the same dice; each retry differs.
static func hero_seed(fight_seed: int, retry: int) -> int:
	return ("%d/draws/%d" % [fight_seed, retry]).hash() & 0x7fffffff


func abandon() -> Phase:
	phase = Phase.SUMMARY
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


## Encounter for the current tide. Counts are the authored mix (`exact_mix`):
## the lesson mix, or the standard mix when `skip_lessons`.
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
	var ids: PackedStringArray = tide.mix_ids(skip_lessons)
	var written: PackedInt32Array = tide.mix_counts(skip_lessons)
	for i: int in ids.size():
		var resolved: EnemyData = content.resolve_enemy(StringName(ids[i]))
		if resolved == null:
			continue
		if resolved.boss:
			boss_enemy = resolved
			continue
		roster.append(resolved)
		counts.append(written[i] if i < written.size() else 1)
	if node != null:
		enc.objective = node.objective
		if node.building == "" and enc.objective == EncounterData.Objective.DEFEND:
			enc.objective = EncounterData.Objective.CLEAR
	if boss_enemy != null:
		enc.boss = boss_enemy
		enc.add_threat_percent = _boss_add_percent(boss_enemy)
		enc.exact_mix = false
		_copy_night5(enc, node)
		return enc
	enc.exact_mix = true
	enc.enemies = roster
	enc.counts = counts
	enc.max_bells = tide.max_bells if tide != null else 0
	enc.next_waves = _later_waves()
	_copy_night5(enc, node)
	return enc


## Night 5 fight fields. Other nights leave them at their defaults.
func _copy_night5(enc: EncounterData, node: MapNodeData) -> void:
	var night: NightData = content.night if content != null else null
	if night == null or not night.rhythm:
		return
	enc.rhythm = true
	enc.leviathan_surge = night.leviathan_surge and enc.boss == null
	enc.brass_early = brass_early
	enc.weight_signs_set = weight_signs_set
	if node != null:
		enc.citizen_count = node.citizen_count
		enc.destroy_hp = node.destroy_hp
		enc.destroy_bells = node.destroy_bells
		enc.destroy_elite = node.destroy_elite
	if enc.boss != null:
		enc.rhythm_goal = load("res://data/campaign/night5_rhythm.tres") as RhythmGoalData
		enc.off_board = load("res://data/enemies/leviathan.tres") as EnemyData
		enc.leviathan_surge = false
	elif night.leviathan_surge:
		enc.off_board = load("res://data/enemies/leviathan.tres") as EnemyData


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
	var ids: PackedStringArray = tide.mix_ids(skip_lessons)
	var written: PackedInt32Array = tide.mix_counts(skip_lessons)
	for i: int in ids.size():
		var resolved: EnemyData = content.resolve_enemy(StringName(ids[i]))
		if resolved == null or resolved.boss:
			continue
		roster.append(resolved)
		counts.append(written[i] if i < written.size() else 1)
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
