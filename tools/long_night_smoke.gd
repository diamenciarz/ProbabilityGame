extends SceneTree
## Headless Long Night smoke: waves 1 to 5, the Bell wave, and the Rest into
## Watch 2. Exit 0 when the run advances without a crash or a stall.

func _initialize() -> void:
	var failed: int = 0
	var run: LongNightRun = LongNightRun.start(1, 0, 42, PackedInt32Array([1]))
	run.finish_intro()
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	for step: int in 5:
		if run.phase != LongNightRun.Phase.PREVIEW:
			push_error("expected preview at wave %d, phase %d" % [run.wave, int(run.phase)])
			failed += 1
			break
		var enc: EncounterData = run.current_encounter()
		if enc == null:
			push_error("wave %d has no encounter" % run.wave)
			failed += 1
			break
		var setup := BattleSetup.new()
		setup.rules = load("res://data/rules/core_rules.tres") as RulesData
		setup.encounter = enc
		setup.rng_seed = run.fight_seed()
		setup.add_hero(load("res://data/classes/stoker.tres") as ClassData, 0)
		var battle := Battle.new(setup)
		if battle.units.is_empty():
			push_error("wave %d spawned nobody" % run.wave)
			failed += 1
			break
		for i: int in 45:
			battle.step()
		run.begin_fight()
		var result: Dictionary = battle.result()
		result["heroes"] = [{"answers": 0, "times_downed": 0, "end_hp": 20, "max_hp": 20, "player": 0}]
		run.on_wave_won(result, battle.events, {"citizens": 0}, save)
	if run.phase != LongNightRun.Phase.REST:
		push_error("wave 5 should open the Rest, phase %d" % int(run.phase))
		failed += 1
	else:
		run.finish_rest()
		if run.wave != 6 or run.watch != 2 or run.phase != LongNightRun.Phase.PREVIEW:
			push_error("Rest should open Watch 2 wave 6")
			failed += 1
		elif run.current_encounter() == null:
			push_error("Watch 2 has no encounter")
			failed += 1
	print("Long Night smoke: %s" % ("ok" if failed == 0 else "failed"))
	quit(1 if failed > 0 else 0)
