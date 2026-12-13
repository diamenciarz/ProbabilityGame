class_name BagAwards
extends RefCounted
## The bags a cleared Night or a Long Night Bell wave puts into the pool: one
## per hero in the party (docs/rules/dice.md 8.7). Every bag is generated
## (`BagGenerator`) at the curve centre of the Night, or of the wave, with
## `BagGenData.fathom_centre_step` added per Fathom level. The host draws with
## the run's `SimRng`, so one seed gives one set of bags.


## Bags for `party_size` heroes after a clear of campaign Night `night`.
## Empty for a Night the list does not have.
static func for_night(cfg: BagGenData, night: int, party_size: int, fathom: int, rng: SimRng) -> Array[BagData]:
	var out: Array[BagData] = []
	if cfg == null or rng == null or night < 1:
		return out
	var gen: BagGenerator = BagGenerator.new(cfg, rng)
	for i: int in maxi(party_size, 0):
		out.append(gen.for_night(night, fathom, i))
	return out


## Bags for `party_size` heroes after Long Night wave `wave` (a Bell wave,
## every 5th).
static func for_long_night(cfg: BagGenData, wave: int, party_size: int, fathom: int, rng: SimRng) -> Array[BagData]:
	var out: Array[BagData] = []
	if cfg == null or rng == null or wave < 1:
		return out
	var gen: BagGenerator = BagGenerator.new(cfg, rng)
	for i: int in maxi(party_size, 0):
		out.append(gen.for_long_night(wave, fathom, i))
	return out


## Puts `bags` into the save's pool and returns their ids, in order.
static func put_in_pool(save: CampaignSave, bags: Array[BagData]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for b: BagData in bags:
		var id: StringName = save.award_bag(b)
		if id != &"":
			ids.append(id)
	return ids
