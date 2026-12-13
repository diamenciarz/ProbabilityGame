class_name CampaignSave
extends RefCounted
## One saved campaign (docs/rules/dice.md 8.7, docs/ui/menus.md): which Nights
## are cleared, the party's shared bag pool and each hero's bag loadout. Pure
## state with no Node. The host owns it and syncs `to_dict()` to clients
## (`LobbyRoom`); a client's copy is read-only.
##
## Loadouts are keyed by class id, because no class appears twice in a party.
## A loadout is up to 4 bag ids in belt order with no gaps: index 0 is bag 1
## on Q, then W, E and R. The starter bag never runs out; every other bag can
## be equipped only as many times as the pool holds it.

const FORMAT_VERSION: int = 1
const SLOTS: int = 3
const LOADOUT_MAX: int = 4
const BAG_KEYS: Array[String] = ["Q", "W", "E", "R"]

enum Status { NEW, LOADED, RECOVERED }

## Where a load ended: no file, a good file, or a file that could not be read
## (a fresh campaign was started instead).
var status: Status = Status.NEW
var catalog: BagCatalog
var nights: NightList
## Night number -> times cleared.
var clears: Dictionary[int, int] = {}
## Night number -> highest Fathom a clear was played at.
var best_fathom: Dictionary[int, int] = {}
## Bag id -> copies in the pool (never the starter bag).
var pool: Dictionary[StringName, int] = {}
## Class id -> bag ids in belt order.
var loadouts: Dictionary[StringName, PackedStringArray] = {}
## Every generated bag the pool holds, by id (`BagGenerator`). There is no file
## for these, so the save carries them.
var generated: Dictionary[StringName, BagData] = {}


static func slot_path(slot: int) -> String:
	return "user://campaign_slot_%d.json" % (slot + 1)


func _init(p_catalog: BagCatalog = null, p_nights: NightList = null) -> void:
	catalog = p_catalog if p_catalog != null else BagCatalog.scan()
	nights = p_nights if p_nights != null else NightList.load_default()


## The campaign in `path`, or a fresh one when the file is missing, is not
## JSON, has the wrong shape or comes from a newer format. Never crashes. A
## fresh campaign is not written until the next `save_to`.
static func load_or_new(path: String, p_catalog: BagCatalog = null, p_nights: NightList = null) -> CampaignSave:
	var fresh: CampaignSave = CampaignSave.new(p_catalog, p_nights)
	if not FileAccess.file_exists(path):
		return fresh
	var json: JSON = JSON.new()
	var parsed: Variant = null
	if json.parse(FileAccess.get_file_as_string(path)) == OK:
		parsed = json.data
	var loaded: CampaignSave = from_dict(parsed, fresh.catalog, fresh.nights)
	if loaded == null:
		fresh.status = Status.RECOVERED
		return fresh
	loaded.status = Status.LOADED
	return loaded


## Null when `data` is not a campaign dictionary of a supported format.
## Entries that name an unknown Night or bag are dropped, and the loadouts are
## made valid (`sanitize`).
static func from_dict(data: Variant, p_catalog: BagCatalog = null, p_nights: NightList = null) -> CampaignSave:
	if not (data is Dictionary):
		return null
	var d: Dictionary = data
	if not _is_whole(d.get("format_version", null)):
		return null
	var version: int = int(d["format_version"])
	if version < 1 or version > FORMAT_VERSION:
		return null
	var save: CampaignSave = CampaignSave.new(p_catalog, p_nights)
	save._read_counts(d.get("clears", {}), save.clears)
	save._read_counts(d.get("best_fathom", {}), save.best_fathom)
	var bags_in: Variant = d.get("bags", {})
	if bags_in is Dictionary:
		for k: Variant in (bags_in as Dictionary):
			var bag: BagData = BagData.from_dict((bags_in as Dictionary)[k])
			if bag != null and bag.id == StringName(str(k)) and bag.id != BagData.STARTER_ID:
				save.generated[bag.id] = bag
	var pool_in: Variant = d.get("pool", {})
	if pool_in is Dictionary:
		for k: Variant in (pool_in as Dictionary):
			var v: Variant = (pool_in as Dictionary)[k]
			if _is_whole(v) and int(v) > 0:
				save.pool[StringName(str(k))] = int(v)
	var loadouts_in: Variant = d.get("loadouts", {})
	if loadouts_in is Dictionary:
		for k: Variant in (loadouts_in as Dictionary):
			var rows: Variant = (loadouts_in as Dictionary)[k]
			if not (rows is Array):
				continue
			var ids: PackedStringArray = PackedStringArray()
			for item: Variant in rows as Array:
				if item is String:
					ids.append(item as String)
			save.loadouts[StringName(str(k))] = ids
	save.sanitize()
	return save


func to_dict() -> Dictionary:
	var out_clears: Dictionary = {}
	for n: int in clears:
		out_clears[str(n)] = clears[n]
	var out_fathom: Dictionary = {}
	for n: int in best_fathom:
		out_fathom[str(n)] = best_fathom[n]
	var out_pool: Dictionary = {}
	for id: StringName in pool:
		out_pool[String(id)] = pool[id]
	var out_loadouts: Dictionary = {}
	for class_id: StringName in loadouts:
		out_loadouts[String(class_id)] = Array(loadouts[class_id])
	var out_bags: Dictionary = {}
	for id: StringName in generated:
		out_bags[String(id)] = generated[id].to_dict()
	return {
		"format_version": FORMAT_VERSION,
		"clears": out_clears,
		"best_fathom": out_fathom,
		"bags": out_bags,
		"pool": out_pool,
		"loadouts": out_loadouts,
	}


## Writes the campaign to `path` through a temporary file, so a crash while
## saving cannot leave half a file behind.
func save_to(path: String) -> Error:
	var tmp: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(to_dict(), "\t", true))
	file.close()
	var dir: DirAccess = DirAccess.open(path.get_base_dir())
	if dir == null:
		return ERR_FILE_CANT_OPEN
	return dir.rename(tmp.get_file(), path.get_file())


func same_as(other: CampaignSave) -> bool:
	return other != null and to_dict() == other.to_dict()


# --- Nights ------------------------------------------------------------------

func is_cleared(night: int) -> bool:
	return int(clears.get(night, 0)) > 0


## Night 1 is always open; Night N opens when Night N-1 is cleared. A number
## the Night list does not have is never open.
func is_unlocked(night: int) -> bool:
	if nights.entry(night) == null:
		return false
	return night == 1 or is_cleared(night - 1)


func unlocked_count() -> int:
	var n: int = 0
	for e: NightList.Entry in nights.nights:
		if is_unlocked(e.number):
			n += 1
	return n


func times_cleared(night: int) -> int:
	return int(clears.get(night, 0))


## Records a won Night, a first clear or a replay. Refused for a Night that is
## still locked.
func record_clear(night: int, fathom: int = 0) -> bool:
	if not is_unlocked(night):
		return false
	clears[night] = times_cleared(night) + 1
	best_fathom[night] = maxi(int(best_fathom.get(night, 0)), fathom)
	return true


# --- Bag pool -----------------------------------------------------------------

## Copies of `bag_id` the party owns. The starter bag counts as unlimited.
func owned(bag_id: StringName) -> int:
	if bag_id == BagData.STARTER_ID:
		return 1 << 30
	return int(pool.get(bag_id, 0))


## Copies of `bag_id` in every loadout together.
func equipped(bag_id: StringName) -> int:
	var n: int = 0
	for class_id: StringName in loadouts:
		for id: String in loadouts[class_id]:
			if StringName(id) == bag_id:
				n += 1
	return n


## Copies of `bag_id` no hero has taken.
func free_copies(bag_id: StringName) -> int:
	return owned(bag_id) - equipped(bag_id)


## The bag with this id: the starter bag or a generated bag of the pool.
func bag(bag_id: StringName) -> BagData:
	if generated.has(bag_id):
		return generated[bag_id]
	return catalog.bag(bag_id)


func has_bag(bag_id: StringName) -> bool:
	return generated.has(bag_id) or catalog.has(bag_id)


## Adds bags to the pool. False for an unknown bag, the starter bag or a count
## under 1.
func award(bag_id: StringName, count: int = 1) -> bool:
	if count < 1 or bag_id == BagData.STARTER_ID or not has_bag(bag_id):
		return false
	pool[bag_id] = int(pool.get(bag_id, 0)) + count
	return true


## Puts a generated bag into the pool and returns its id. The same bag
## generated twice is one id with two copies. Null bags and the starter bag
## are refused (`&""`).
func award_bag(new_bag: BagData, count: int = 1) -> StringName:
	if new_bag == null or new_bag.id == &"" or new_bag.id == BagData.STARTER_ID or not new_bag.problems().is_empty():
		return &""
	if not generated.has(new_bag.id):
		generated[new_bag.id] = new_bag
	return new_bag.id if award(new_bag.id, count) else &""


## Pool bags of one rarity class, in id order.
func pool_bags_of(rarity: StringName) -> Array[BagData]:
	var ids: Array[StringName] = pool.keys()
	ids.sort()
	var out: Array[BagData] = []
	for id: StringName in ids:
		var b: BagData = bag(id)
		if b != null and b.rarity == rarity:
			out.append(b)
	return out


## Total bags in the pool, the starter bag excluded.
func pool_size() -> int:
	var n: int = 0
	for id: StringName in pool:
		n += pool[id]
	return n


## Name of the hero who has `bag_id` equipped, for the greyed pool tile: the
## first class id holding a copy, or &"" when none does.
func taken_by(bag_id: StringName) -> StringName:
	var names: PackedStringArray = PackedStringArray()
	for class_id: StringName in loadouts:
		if (loadouts[class_id] as PackedStringArray).has(String(bag_id)):
			names.append(String(class_id))
	names.sort()
	return StringName(names[0]) if not names.is_empty() else &""


# --- Loadouts -----------------------------------------------------------------

## The hero's bags in belt order. Empty for a hero that has none yet.
func loadout(class_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: String in loadouts.get(class_id, PackedStringArray()):
		out.append(StringName(id))
	return out


## Why `bag_id` cannot go into `slot` of the hero's loadout, or "" when it can.
## `slot` is a belt index 0 to 3 (Q to R); -1 or a slot past the end adds to the end.
func equip_problem(class_id: StringName, bag_id: StringName, slot: int = -1) -> String:
	if class_id == &"":
		return "No hero."
	if not has_bag(bag_id):
		return "Unknown bag."
	if slot < -1 or slot >= LOADOUT_MAX:
		return "No such slot."
	var current: Array[StringName] = loadout(class_id)
	var replaces: bool = slot >= 0 and slot < current.size()
	if not replaces and current.size() >= LOADOUT_MAX:
		return "All 4 slots are full."
	var free: int = free_copies(bag_id)
	if replaces and current[slot] == bag_id:
		return ""
	if free < 1:
		return "No copy of that bag is left in the pool."
	return ""


## Puts `bag_id` into the loadout. False (and no change) when `equip_problem`
## says why not.
func equip(class_id: StringName, bag_id: StringName, slot: int = -1) -> bool:
	if equip_problem(class_id, bag_id, slot) != "":
		return false
	var ids: PackedStringArray = loadouts.get(class_id, PackedStringArray())
	if slot >= 0 and slot < ids.size():
		ids[slot] = String(bag_id)
	else:
		ids.append(String(bag_id))
	loadouts[class_id] = ids
	return true


## Takes the bag in `slot` out; later bags move up a slot. False when the slot is empty.
func unequip(class_id: StringName, slot: int) -> bool:
	var ids: PackedStringArray = loadouts.get(class_id, PackedStringArray())
	if slot < 0 or slot >= ids.size():
		return false
	ids.remove_at(slot)
	loadouts[class_id] = ids
	return true


## The hero's loadout as bags, in belt order. A hero with none carries the
## starter bag. Does not change the save, so a client can read it.
func bags_for(class_id: StringName) -> Array[BagData]:
	var out: Array[BagData] = []
	for id: StringName in loadout(class_id):
		var held: BagData = bag(id)
		if held != null:
			out.append(held)
	if out.is_empty() and catalog.starter() != null:
		out.append(catalog.starter())
	return out


## `class_data` with the hero's bags in place of its own Satchel and extra bags,
## for the next fight.
func kit_for(class_data: ClassData) -> ClassData:
	var kit: ClassData = class_data.duplicate() as ClassData
	var groups: Array[DiceGroupData] = []
	for bag: BagData in bags_for(class_data.id):
		groups.append(bag.to_group())
	if groups.is_empty():
		return kit
	kit.satchel_dice = groups[0]
	kit.extra_bags = groups.slice(1)
	return kit


## A hero joining the campaign (at the lobby, or between two fights): the loadout
## they already have if it is valid, otherwise the starter bag. Always valid.
func drop_in(class_id: StringName) -> Array[StringName]:
	sanitize()
	if class_id != &"" and loadout(class_id).is_empty():
		loadouts[class_id] = PackedStringArray([String(BagData.STARTER_ID)])
	return loadout(class_id)


## A hero leaves: their bags go back to the pool.
func release(class_id: StringName) -> void:
	loadouts.erase(class_id)


## Every bag goes back to the pool: the end of a Night, won or lost.
func return_bags() -> void:
	loadouts.clear()


## Makes the save valid. Unknown Nights, unknown bags and the starter bag in the
## pool are dropped; a loadout is cut to 4 bags and to what the pool holds.
## A valid save is left as it is.
func sanitize() -> void:
	for n: int in clears.keys():
		if nights.entry(n) == null or clears[n] < 1:
			clears.erase(n)
	for n: int in best_fathom.keys():
		if not clears.has(n) or best_fathom[n] < 0:
			best_fathom.erase(n)
	for id: StringName in pool.keys():
		if id == BagData.STARTER_ID or not has_bag(id) or pool[id] < 1:
			pool.erase(id)
	for id: StringName in generated.keys():
		if not pool.has(id):
			generated.erase(id)
	var used: Dictionary[StringName, int] = {}
	var class_ids: Array[StringName] = loadouts.keys()
	class_ids.sort()
	for class_id: StringName in class_ids:
		var kept: PackedStringArray = PackedStringArray()
		for id: String in loadouts[class_id]:
			if kept.size() >= LOADOUT_MAX:
				break
			var key: StringName = StringName(id)
			if not has_bag(key):
				continue
			if key != BagData.STARTER_ID:
				if int(used.get(key, 0)) >= int(pool.get(key, 0)):
					continue
				used[key] = int(used.get(key, 0)) + 1
			kept.append(id)
		if class_id == &"" or kept.is_empty():
			loadouts.erase(class_id)
		else:
			loadouts[class_id] = kept


func _read_counts(source: Variant, into: Dictionary[int, int]) -> void:
	if not (source is Dictionary):
		return
	for k: Variant in (source as Dictionary):
		var v: Variant = (source as Dictionary)[k]
		if str(k).is_valid_int() and _is_whole(v):
			into[str(k).to_int()] = int(v)


static func _is_whole(v: Variant) -> bool:
	return (v is int) or ((v is float) and is_equal_approx(v as float, roundf(v as float)))
