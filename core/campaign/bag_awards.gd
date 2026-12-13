class_name BagAwards
extends RefCounted
## The bags a cleared Night puts into the pool: one per hero in the party
## (docs/rules/dice.md 8.7). The rarity is drawn from the Night's weights
## (`nights.json`, dice 8.5 Night 1, 3 and 5), tilted up by `FATHOM_TILT` per
## Fathom level and per rarity step, so a higher Fathom raises the odds of the
## better bags. The bag is then drawn from the hand-written bags of that
## rarity; a rarity with none falls back to the nearest one below, then above.

## Extra weight per Fathom level for each step above Hedge (0.1 = +10%).
const FATHOM_TILT: float = 0.1


## Bag ids for `party_size` heroes, drawn with `rng`. Empty for a Night the
## list does not have or a catalog with no pool bags.
static func draw(catalog: BagCatalog, entry: NightList.Entry, party_size: int, fathom: int, rng: SimRng) -> Array[StringName]:
	var out: Array[StringName] = []
	if entry == null or rng == null or catalog.pool_bags().is_empty():
		return out
	for i: int in maxi(party_size, 0):
		var rarity: StringName = _draw_rarity(entry, fathom, rng)
		var bag: BagData = _draw_bag(catalog, rarity, rng)
		if bag != null:
			out.append(bag.id)
	return out


static func _draw_rarity(entry: NightList.Entry, fathom: int, rng: SimRng) -> StringName:
	var weights: Array[float] = []
	var total: float = 0.0
	for i: int in BagData.RARITIES.size():
		var w: float = float(entry.award_weights.get(BagData.RARITIES[i], 0))
		w *= 1.0 + FATHOM_TILT * float(maxi(fathom, 0)) * float(i)
		weights.append(w)
		total += w
	if total <= 0.0:
		return BagData.RARITIES[0]
	var roll: float = rng.next_float() * total
	for i: int in weights.size():
		roll -= weights[i]
		if roll < 0.0 and weights[i] > 0.0:
			return BagData.RARITIES[i]
	return BagData.RARITIES[BagData.RARITIES.size() - 1]


static func _draw_bag(catalog: BagCatalog, rarity: StringName, rng: SimRng) -> BagData:
	var at: int = BagData.RARITIES.find(rarity)
	var order: Array[int] = [at]
	for step: int in range(1, BagData.RARITIES.size()):
		if at - step >= 0:
			order.append(at - step)
	for step: int in range(1, BagData.RARITIES.size()):
		if at + step < BagData.RARITIES.size():
			order.append(at + step)
	for i: int in order:
		var options: Array[BagData] = catalog.of_rarity(BagData.RARITIES[i])
		if not options.is_empty():
			return options[rng.pick_index(options.size())]
	return null
