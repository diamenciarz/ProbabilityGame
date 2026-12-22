class_name NetFightSetup
extends RefCounted
## Builds the Battle every peer starts from: one hero per player, in roster
## order, with the same rules, encounter and seed. Hero i is player i. The
## host (player 0) may pause.


## Null when `class_ids` is empty or longer than NetSession.MAX_PEERS. A class
## id that is empty or unknown becomes the first registered class. With a
## campaign `save`, each hero carries the bags of their loadout (the starter
## bag when they have none) instead of the class's own Satchel.
## With a campaign `save` and a `node` of 0 or more, the fight is that fight node of
## the Night the save is on (the same encounter `CampaignRun` gives the sim), and
## `start_hp` (one entry per hero, -1 for full HP) carries HP between a Night's
## fights. A Night with no content falls back to the standard encounter. A
## save with `skip_lessons` builds the tides' standard mixes.
## `night` picks which Night `node` is on (0 or less: the save's current Night),
## so a replayed Night builds its own fights. `fathom` is the difficulty and
## `modifier_ids` the fight's modifiers (the host's Easings), by id from
## `data/modifiers/`; an unknown id is skipped.
static func build(class_ids: Array[StringName], rng_seed: int, save: CampaignSave = null, node: int = -1, start_hp: Array = [], night: int = -1, fathom: int = 0, modifier_ids: Array = [], encounter_pack: Dictionary = {}) -> Battle:
	if class_ids.is_empty() or class_ids.size() > NetSession.MAX_PEERS:
		return null
	var registry: Array[ClassData] = FightRunner.class_registry()
	if registry.is_empty():
		return null
	var setup: BattleSetup = BattleSetup.new()
	setup.rules = load(FightRunner.RULES_PATH) as RulesData
	setup.encounter = LongNightEncounter.unpack(encounter_pack) if not encounter_pack.is_empty() else _encounter(save, node, rng_seed, night)
	setup.rng_seed = rng_seed
	setup.fathom = fathom
	if setup.encounter != null and setup.encounter.rhythm:
		setup.max_seconds = 480.0
		setup.brass_early = setup.encounter.brass_early
		setup.weight_signs_set = setup.encounter.weight_signs_set
	for id: Variant in modifier_ids:
		var m: ModifierData = modifier(StringName(str(id)))
		if m != null:
			setup.modifiers.append(m)
	setup.host_player_id = 0
	for class_id: StringName in class_ids:
		var kit: ClassData = _find(registry, class_id)
		if save != null:
			kit = save.kit_for(kit)
		var hero: HeroSetup = setup.add_hero(kit, setup.heroes.size())
		if hero.player_id < start_hp.size():
			hero.start_hp = int(start_hp[hero.player_id])
	return Battle.new(setup)


const MODIFIER_DIR: String = "res://data/modifiers"


## The modifier with `id` in `data/modifiers/`, or null.
static func modifier(id: StringName) -> ModifierData:
	var dir: DirAccess = DirAccess.open(MODIFIER_DIR)
	if dir == null:
		return null
	for file: String in dir.get_files():
		var path: String = MODIFIER_DIR.path_join(file.trim_suffix(".remap"))
		if not path.ends_with(".tres"):
			continue
		var m: ModifierData = load(path) as ModifierData
		if m != null and m.id == id:
			return m
	return null


static func _encounter(save: CampaignSave, node: int, rng_seed: int, night: int = -1) -> EncounterData:
	var standard: EncounterData = load(FightRunner.ENCOUNTER_PATH) as EncounterData
	if save == null or node < 0:
		return standard
	var entry: NightList.Entry = save.nights.entry(night if night > 0 else save.night_number())
	if entry == null or not entry.has_content():
		return standard
	var run: CampaignRun = CampaignRun.start(NightContent.load_night(entry.resource_path), SimRng.new(rng_seed))
	run.node_index = node
	run.skip_lessons = save.skip_lessons
	if run.current_node() == null:
		return standard
	return run.current_encounter()


static func _find(registry: Array[ClassData], class_id: StringName) -> ClassData:
	for class_data: ClassData in registry:
		if class_data.id == class_id:
			return class_data
	return registry[0]
