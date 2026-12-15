class_name RoadBook
extends RefCounted
## Every Road at Dusk stretch under data/roads/ (one RoadData per file), and
## the rules for who walks what (onboarding.md 2). Pure: it reads an
## UnlockState and never writes it.

const DATA_DIR: String = "res://data/roads"
## The class select's offer outside a campaign (onboarding.md 2).
const OFFER_TEXT: String = "Walk the %s's road first? About %d minutes."


## One stretch to walk: the road and the first beat not yet done.
class Leg:
	var road: RoadData
	var from_beat: int = 1


var roads: Array[RoadData] = []


static func load_default(dir: String = DATA_DIR) -> RoadBook:
	var book: RoadBook = RoadBook.new()
	for f: String in ResourceLoader.list_directory(dir):
		if not f.ends_with(".tres"):
			continue
		var r: RoadData = load(dir.path_join(f)) as RoadData
		if r != null:
			book.roads.append(r)
	book.roads.sort_custom(func(a: RoadData, b: RoadData) -> bool:
		return a.is_out_the_door() or (not b.is_out_the_door() and String(a.class_id) < String(b.class_id)))
	return book


func out_the_door() -> RoadData:
	for r: RoadData in roads:
		if r.is_out_the_door():
			return r
	return null


## The hero's Across Town, or null when that hero has no road yet.
func across_town(class_id: StringName) -> RoadData:
	for r: RoadData in roads:
		if r.class_id == class_id and class_id != &"":
			return r
	return null


func find(road_id: StringName) -> RoadData:
	for r: RoadData in roads:
		if r.id == road_id:
			return r
	return null


## First beat of `road` the profile has not done, or 0 when every beat is.
static func first_open(road: RoadData, profile: UnlockState) -> int:
	for b: RoadBeatData in road.beats:
		if not profile.beat_done(road.id, b.index):
			return b.index
	return 0


## What picking `class_id` plays (onboarding.md 2): nothing when the hero has
## no road or the profile has walked it; Out the Door first when the profile
## has walked no Out the Door and this hero has a kit for it; then Across
## Town, each from its first beat not yet done.
func plan(profile: UnlockState, class_id: StringName) -> Array[Leg]:
	var out: Array[Leg] = []
	var at: RoadData = across_town(class_id)
	if at == null or profile.road_walked(class_id):
		return out
	var otd: RoadData = out_the_door()
	if otd != null and not profile.out_the_door_done and otd.kit_for(class_id) != null:
		var from: int = first_open(otd, profile)
		if from > 0:
			out.append(_leg(otd, from))
	var from_at: int = first_open(at, profile)
	if from_at > 0:
		out.append(_leg(at, from_at))
	return out


static func _leg(r: RoadData, from: int) -> Leg:
	var l: Leg = Leg.new()
	l.road = r
	l.from_beat = from
	return l


## The lobby's road line for this profile and hero (onboarding.md 3.2):
## road (Out the Door, then Across Town), across (Across Town only) or known.
func plan_kind(profile: UnlockState, class_id: StringName) -> String:
	var legs: Array[Leg] = plan(profile, class_id)
	if legs.is_empty():
		return "known"
	for l: Leg in legs:
		if l.road.is_out_the_door():
			return "road"
	return "across"


## Beats the plan walks, Out the Door and Across Town together.
static func plan_beats(legs: Array[Leg]) -> int:
	var n: int = 0
	for l: Leg in legs:
		for b: RoadBeatData in l.road.beats:
			if b.index >= l.from_beat:
				n += 1
	return n


## Rounded minutes the plan takes (the offer's "About 5 minutes").
static func plan_minutes(legs: Array[Leg]) -> int:
	var secs: float = 0.0
	for l: Leg in legs:
		secs += l.road.estimate_seconds()
	return maxi(1, roundi(secs / 60.0))


## Outside a campaign, class select offers an unwalked road once per hero.
func offers(profile: UnlockState, class_id: StringName) -> bool:
	return not plan(profile, class_id).is_empty() and not profile.road_offered.has(String(class_id))


## Records a finished stretch on the profile: Out the Door, or the hero's road.
static func mark_walked(profile: UnlockState, road: RoadData, class_id: StringName) -> void:
	if road.is_out_the_door():
		profile.mark_out_the_door(class_id)
	else:
		profile.mark_road_walked(road.class_id)


## Marks Out the Door and every hero's road walked: for harnesses and tests
## that check what comes after the roads (Night 1 and multiplayer flows).
func mark_all_walked(profile: UnlockState) -> void:
	profile.out_the_door_done = true
	for r: RoadData in roads:
		if not r.is_out_the_door():
			profile.mark_road_walked(r.class_id)


## The Codex notes the profile has been shown for `class_id`: its own road's,
## and Out the Door's when it walked Out the Door with that hero. Each is
## [title, note].
func codex_notes(profile: UnlockState, class_id: StringName) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	var list: Array[RoadData] = []
	var otd: RoadData = out_the_door()
	if otd != null and profile.out_the_door_class == String(class_id):
		list.append(otd)
	var at: RoadData = across_town(class_id)
	if at != null:
		list.append(at)
	for r: RoadData in list:
		for b: RoadBeatData in r.beats:
			if b.codex_note != "" and profile.note_seen(r.id, b.index):
				out.append(PackedStringArray([b.codex_title, b.codex_note]))
	return out
