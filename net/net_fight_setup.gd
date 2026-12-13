class_name NetFightSetup
extends RefCounted
## Builds the Battle every peer starts from: one hero per player, in roster
## order, with the same rules, encounter and seed. Hero i is player i. The
## host (player 0) may pause.


## Null when `class_ids` is empty or longer than NetSession.MAX_PEERS. A class
## id that is empty or unknown becomes the first registered class. With a
## campaign `save`, each hero carries the bags of their loadout (the starter
## bag when they have none) instead of the class's own Satchel.
static func build(class_ids: Array[StringName], rng_seed: int, save: CampaignSave = null) -> Battle:
	if class_ids.is_empty() or class_ids.size() > NetSession.MAX_PEERS:
		return null
	var registry: Array[ClassData] = FightRunner.class_registry()
	if registry.is_empty():
		return null
	var setup: BattleSetup = BattleSetup.new()
	setup.rules = load(FightRunner.RULES_PATH) as RulesData
	setup.encounter = load(FightRunner.ENCOUNTER_PATH) as EncounterData
	setup.rng_seed = rng_seed
	setup.host_player_id = 0
	for class_id: StringName in class_ids:
		var kit: ClassData = _find(registry, class_id)
		if save != null:
			kit = save.kit_for(kit)
		setup.add_hero(kit, setup.heroes.size())
	return Battle.new(setup)


static func _find(registry: Array[ClassData], class_id: StringName) -> ClassData:
	for class_data: ClassData in registry:
		if class_data.id == class_id:
			return class_data
	return registry[0]
