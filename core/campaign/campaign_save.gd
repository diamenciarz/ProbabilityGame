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

const FORMAT_VERSION: int = 2
## Oldest format `from_dict` still reads. Format 1 has no progress, seed,
## difficulty or player slots; they load as their defaults.
const MIN_FORMAT_VERSION: int = 1
## A format 2 save written before the campaign kept unlocks has no "unlocks"
## block. It loads with none, then `sync_unlocks` opens what its cleared Nights
## earned, so no progress is lost.
const SLOTS: int = 3
## Player slots a campaign keeps, present or away.
const PLAYER_SLOTS: int = 6
const LOADOUT_MAX: int = 4
const BAG_KEYS: Array[String] = ["Q", "W", "E", "R"]

enum Status { NEW, LOADED, RECOVERED }


## One seat of the party. A slot outlives its player's connection: it keeps the
## class (and so the loadout, `loadouts[class_id]`) until the player returns.
class PlayerSlot extends RefCounted:
	## Stable id the player's machine sends when it joins, so a return finds the seat.
	var key: String = ""
	var display_name: String = ""
	var class_id: StringName = &""
	## True while the player is connected.
	var present: bool = false

	func to_dict() -> Dictionary:
		return {"key": key, "name": display_name, "class_id": String(class_id)}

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
## Position of the Night the party is on in the Night list (0 is Night 1). The
## Nights are a fixed sequence: a clear moves this to the next one.
var night_index: int = 0
## Fight nodes cleared in the current Night, and the node the party stands at.
## A load resumes at the between-fight screen of this node.
var fights_cleared: int = 0
var node_index: int = 0
## Seed every fight's seed derives from (`fight_seed`). 0 until the campaign starts.
var rng_seed: int = 0
## Difficulty settings the next fight is built with.
var fathom: int = 0
var omens: PackedStringArray = PackedStringArray()
var easings: PackedStringArray = PackedStringArray()
## Skip lessons, set by the host in the lobby (menus.md): the Night plays its
## standard tide mixes with no lesson hints. Synced to clients with the rest.
var skip_lessons: bool = false
## The party's seats, in the order they were taken. At most `PLAYER_SLOTS`.
var slots: Array[PlayerSlot] = []
## Class ids this campaign has opened by winning Nights (class overview,
## Campaign roster). The classes open from the start are not listed here
## (`StarterUnlocks`).
var classes_unlocked: PackedStringArray = PackedStringArray()
## Codex keys the campaign's story has shown before they are playable, such as
## the Half-Drowned on Night 1. Each is at least Seen in the Codex.
var codex_seen: PackedStringArray = PackedStringArray()
## True once the party has failed a Night: the retry screen and the lobby offer
## the Easings from then on (core rules 12.3).
var easings_unlocked: bool = false
## Nights failed, in total.
var nights_failed: int = 0
## In-progress Long Night, or empty. Optional so older saves stay the same.
var long_night: Dictionary = {}
## Party size -> {score, wave} best Long Night records.
var long_night_best: Dictionary = {}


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
	if version < MIN_FORMAT_VERSION or version > FORMAT_VERSION:
		return null
	var save: CampaignSave = CampaignSave.new(p_catalog, p_nights)
	save._read_progress(d.get("progress", {}))
	save._read_difficulty(d.get("difficulty", {}))
	save._read_slots(d.get("slots", []))
	save._read_counts(d.get("clears", {}), save.clears)
	save._read_counts(d.get("best_fathom", {}), save.best_fathom)
	save._read_unlocks(d.get("unlocks", {}))
	save._read_long_night(d)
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
	save.sync_unlocks()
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
	var out_slots: Array = []
	for slot: PlayerSlot in slots:
		out_slots.append(slot.to_dict())
	var out: Dictionary = {
		"format_version": FORMAT_VERSION,
		"progress": {
			"night_index": night_index,
			"node_index": node_index,
			"fights_cleared": fights_cleared,
			"rng_seed": rng_seed,
		},
		"difficulty": {"fathom": fathom, "omens": Array(omens), "easings": Array(easings), "skip_lessons": skip_lessons},
		"slots": out_slots,
		"clears": out_clears,
		"best_fathom": out_fathom,
		"bags": out_bags,
		"pool": out_pool,
		"loadouts": out_loadouts,
		"unlocks": {
			"classes": Array(classes_unlocked),
			"codex_seen": Array(codex_seen),
			"easings": easings_unlocked,
			"nights_failed": nights_failed,
		},
	}
	if not long_night.is_empty():
		out["long_night"] = long_night.duplicate(true)
	if not long_night_best.is_empty():
		out["long_night_best"] = long_night_best.duplicate(true)
	return out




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
	grant_night_unlocks(night)
	return true


# --- Unlocks ------------------------------------------------------------------

## Opens what winning `night` earns (`NightList.Entry`): its classes and its
## Codex Seen entries. Returns the Codex keys that are new to this campaign,
## for the night summary: "class/<id>" for a class, the key itself for a Seen
## entry.
func grant_night_unlocks(night: int) -> PackedStringArray:
	var gained: PackedStringArray = PackedStringArray()
	var e: NightList.Entry = nights.entry(night)
	if e == null:
		return gained
	for class_id: String in e.unlock_classes:
		if not classes_unlocked.has(class_id):
			classes_unlocked.append(class_id)
			gained.append("class/" + class_id)
	for key: String in e.codex_seen:
		if not codex_seen.has(key):
			codex_seen.append(key)
			gained.append(key)
	return gained


## What every cleared Night earns, for a save written before it kept unlocks
## (or before a Night gained one). Already open entries stay as they are.
func sync_unlocks() -> void:
	var cleared: Array[int] = clears.keys()
	cleared.sort()
	for n: int in cleared:
		grant_night_unlocks(n)


func is_class_unlocked(class_id: StringName) -> bool:
	return classes_unlocked.has(String(class_id))


## The party lost a fight, which fails the Night: the Easings unlock.
func record_failure() -> void:
	nights_failed += 1
	easings_unlocked = true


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


# --- Progress, seed and difficulty ----------------------------------------------

## Number (1-based) of the Night the party is on.
func night_number() -> int:
	return night_index + 1


## Seed of the next fight: a fixed function of the campaign seed and how far
## the party has come, so a reloaded campaign rolls the same fight.
func fight_seed() -> int:
	var total: int = night_index * 1000 + fights_cleared
	return ("%d/%d/%d" % [rng_seed, night_index, total]).hash() & 0x7fffffff


## The party won a fight node: stand at the next node.
func fight_cleared() -> void:
	fights_cleared += 1
	node_index += 1


## The party stands at `node` of `night` with `cleared` fights won (a
## `CampaignRun`'s position). Moves the Night index to `night` when it is a Night of the list.
func set_position(night: int, node: int, cleared: int) -> void:
	if nights.entry(night) != null:
		night_index = night - 1
	node_index = maxi(node, 0)
	fights_cleared = maxi(cleared, 0)


## A Night was won (or lost): the next Night in the sequence is the one the
## party is on, at its first node. After the last Night the party stays on it.
func finish_night(night: int, won: bool, p_fathom: int = 0) -> void:
	if won:
		record_clear(night, p_fathom)
		night_index = mini(night, maxi(nights.count() - 1, 0))
	node_index = 0
	fights_cleared = 0


func set_difficulty(p_fathom: int, p_omens: Array[StringName], p_easings: Array[StringName]) -> void:
	fathom = maxi(p_fathom, 0)
	omens = _names(p_omens)
	easings = _names(p_easings)


# --- Player slots ---------------------------------------------------------------

func slot_for_key(key: String) -> PlayerSlot:
	for slot: PlayerSlot in slots:
		if slot.key == key:
			return slot
	return null


func present_count() -> int:
	var n: int = 0
	for slot: PlayerSlot in slots:
		if slot.present:
			n += 1
	return n


## A player sits down: their own seat when `key` has one (class and loadout come
## back), else a new one. Null when all `PLAYER_SLOTS` seats belong to other players.
func claim_slot(key: String, display_name: String) -> PlayerSlot:
	if key == "":
		return null
	var slot: PlayerSlot = slot_for_key(key)
	if slot == null:
		if slots.size() >= PLAYER_SLOTS:
			return null
		slot = PlayerSlot.new()
		slot.key = key
		slots.append(slot)
	slot.display_name = display_name
	slot.present = true
	if slot.class_id != &"":
		drop_in(slot.class_id)
	return slot


## The player picks a class. The class they leave returns its bags to the pool;
## the new one gets its loadout or the starter bag. False when no such seat, or
## when the class is held by another seat (a player who left keeps theirs).
func set_slot_class(key: String, class_id: StringName) -> bool:
	var slot: PlayerSlot = slot_for_key(key)
	if slot == null or class_id_held_by_other(class_id, key):
		return false
	if slot.class_id != class_id:
		if slot.class_id != &"":
			release(slot.class_id)
		slot.class_id = class_id
	if class_id != &"":
		drop_in(class_id)
	return true


## True when another seat already holds `class_id`.
func class_id_held_by_other(class_id: StringName, key: String) -> bool:
	if class_id == &"":
		return false
	for slot: PlayerSlot in slots:
		if slot.key != key and slot.class_id == class_id:
			return true
	return false


## The player leaves between fights (or drops mid-fight). The seat keeps its class
## and loadout for their return; a seat that never picked a class is dropped.
func leave_slot(key: String) -> void:
	var slot: PlayerSlot = slot_for_key(key)
	if slot == null:
		return
	if slot.class_id == &"":
		slots.erase(slot)
	else:
		slot.present = false


## Every connection is gone (the host quit or loaded the save): nobody is present.
func clear_presence() -> void:
	for slot: PlayerSlot in slots:
		slot.present = false


func _read_progress(source: Variant) -> void:
	if not (source is Dictionary):
		return
	var d: Dictionary = source
	night_index = clampi(_whole(d.get("night_index", 0)), 0, maxi(nights.count() - 1, 0))
	node_index = maxi(_whole(d.get("node_index", 0)), 0)
	fights_cleared = maxi(_whole(d.get("fights_cleared", 0)), 0)
	rng_seed = maxi(_whole(d.get("rng_seed", 0)), 0)


func _read_difficulty(source: Variant) -> void:
	if not (source is Dictionary):
		return
	var d: Dictionary = source
	fathom = clampi(_whole(d.get("fathom", 0)), 0, 8)
	omens = _strings(d.get("omens", []))
	easings = _strings(d.get("easings", []))
	skip_lessons = d.get("skip_lessons", false) == true


func _read_unlocks(source: Variant) -> void:
	if not (source is Dictionary):
		return
	var d: Dictionary = source
	for id: String in _strings(d.get("classes", [])):
		if id != "" and not classes_unlocked.has(id):
			classes_unlocked.append(id)
	for key: String in _strings(d.get("codex_seen", [])):
		if key != "" and not codex_seen.has(key):
			codex_seen.append(key)
	easings_unlocked = d.get("easings", false) is bool and bool(d.get("easings", false))
	nights_failed = maxi(_whole(d.get("nights_failed", 0)), 0)
	if nights_failed > 0:
		easings_unlocked = true


func _read_long_night(d: Dictionary) -> void:
	var run: Variant = d.get("long_night", {})
	if run is Dictionary:
		long_night = (run as Dictionary).duplicate(true)
	var best: Variant = d.get("long_night_best", {})
	if best is Dictionary:
		long_night_best = (best as Dictionary).duplicate(true)


## Banks a finished Long Night: best score and furthest wave for this party size.
func bank_long_night(party_size: int, run_score: int, furthest_wave: int) -> void:
	var key: String = str(clampi(party_size, 1, 6))
	var row: Dictionary = long_night_best.get(key, {})
	if not (row is Dictionary):
		row = {}
	row["score"] = maxi(int(row.get("score", 0)), run_score)
	row["wave"] = maxi(int(row.get("wave", 0)), furthest_wave)
	long_night_best[key] = row
	long_night = {}


func _read_slots(source: Variant) -> void:
	if not (source is Array):
		return
	for item: Variant in source as Array:
		if not (item is Dictionary) or slots.size() >= PLAYER_SLOTS:
			continue
		var d: Dictionary = item
		var key: String = str(d.get("key", ""))
		if key == "" or slot_for_key(key) != null:
			continue
		var slot: PlayerSlot = PlayerSlot.new()
		slot.key = key
		slot.display_name = str(d.get("name", ""))
		slot.class_id = StringName(str(d.get("class_id", "")))
		if slot.class_id != &"" and class_id_held_by_other(slot.class_id, key):
			slot.class_id = &""
		slots.append(slot)


static func _whole(v: Variant) -> int:
	return int(v) if _is_whole(v) else 0


static func _strings(v: Variant) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if v is Array:
		for item: Variant in v as Array:
			if item is String:
				out.append(item as String)
	return out


static func _names(ids: Array[StringName]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for id: StringName in ids:
		out.append(String(id))
	return out


func _read_counts(source: Variant, into: Dictionary[int, int]) -> void:
	if not (source is Dictionary):
		return
	for k: Variant in (source as Dictionary):
		var v: Variant = (source as Dictionary)[k]
		if str(k).is_valid_int() and _is_whole(v):
			into[str(k).to_int()] = int(v)


static func _is_whole(v: Variant) -> bool:
	return (v is int) or ((v is float) and is_equal_approx(v as float, roundf(v as float)))
