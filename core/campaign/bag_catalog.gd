class_name BagCatalog
extends RefCounted
## Every `BagData` under `data/bags/`, by id. A new .tres is found with no
## code change.

const DEFAULT_DIR: String = "res://data/bags"

var bags: Dictionary[StringName, BagData] = {}


static func scan(dir_path: String = DEFAULT_DIR) -> BagCatalog:
	var catalog: BagCatalog = BagCatalog.new()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return catalog
	for file: String in dir.get_files():
		var name: String = file.trim_suffix(".remap")
		if not name.ends_with(".tres"):
			continue
		var bag: BagData = load(dir_path.path_join(name)) as BagData
		if bag != null and bag.id != &"":
			catalog.bags[bag.id] = bag
	return catalog


func bag(id: StringName) -> BagData:
	return bags.get(id)


func has(id: StringName) -> bool:
	return bags.has(id)


func starter() -> BagData:
	return bags.get(BagData.STARTER_ID)


## Bags that come from the pool (everything but the starter), in id order.
func pool_bags() -> Array[BagData]:
	var out: Array[BagData] = []
	var ids: Array[StringName] = bags.keys()
	ids.sort()
	for id: StringName in ids:
		if id != BagData.STARTER_ID:
			out.append(bags[id])
	return out


func of_rarity(rarity: StringName) -> Array[BagData]:
	var out: Array[BagData] = []
	for b: BagData in pool_bags():
		if b.rarity == rarity:
			out.append(b)
	return out
