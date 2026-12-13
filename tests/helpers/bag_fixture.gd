extends RefCounted
## Test bags: generated bags kept under readable ids, so a test can name the
## bag it equips. Each id has a fixed score (so a fixed class) and a fixed seed.

const SCORES: Dictionary[StringName, int] = {
	&"tallow_pouch": 1250, &"rope_and_tallow": 1280, &"brine_thimble": 1300,
	&"wet_pennies": 1450, &"gaffers_pocket": 1520, &"lock_night_tally": 1560,
	&"cellar_dust": 1700, &"lantern_lint": 1760, &"gloam_coin": 1900, &"old_ladle": 2100,
}


static func cfg() -> BagGenData:
	return load(BagGenData.PATH) as BagGenData


## The test bag `id`: always the same bag.
static func bag(id: StringName) -> BagData:
	var rng: SimRng = SimRng.new(String(id).hash())
	var b: BagData = BagGenerator.new(cfg(), rng).generate(int(SCORES.get(id, 1500)))
	b.id = id
	return b


## Puts `count` copies of test bag `id` into the save's pool.
static func award(save: CampaignSave, id: StringName, count: int = 1) -> bool:
	return save.award_bag(bag(id), count) == id
