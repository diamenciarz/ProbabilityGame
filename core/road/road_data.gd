class_name RoadData
extends Resource
## One stretch of the Road at Dusk (onboarding.md 7): Out the Door (shared,
## `class_id` empty, with a kit per hero) or one hero's Across Town. One
## resource per stretch in data/roads/; RoadBook loads them all.

## The walk to the next corner after a beat succeeds (README section 3).
const WALK_SECONDS: float = 4.0
## Each night's meeting spot, as the arrival line names it (README section 1).
const MEETING_SPOTS: PackedStringArray = [
	"The bridge above Lamp Quay. The others are waiting.",
	"The timber wharf at the Brewery Wharves. The others are waiting.",
	"The Chancery Cut, under the clerks' lit windows. The others are waiting.",
	"The Foundry Locks, under the glowing chimneys. The others are waiting.",
	"The foot of the Constant. The others are waiting.",
]

## Each night's meeting spot, short, for the lobby line.
const MEETING_NAMES: PackedStringArray = ["the bridge", "the timber wharf", "the Chancery Cut", "the Foundry Locks", "the foot of the Constant"]
## The lobby line once every hero is confirmed (onboarding.md 3.2).
const LOBBY_LINE: String = "Everyone walks their own road at dusk. You'll meet at %s."

@export var id: StringName = &""
## The hero, or empty for the shared Out the Door.
@export var class_id: StringName = &""
@export var display_name: String = ""
## Opening shot (Out the Door) or arrival line (Across Town).
@export var opening: String = ""
@export var opening_seconds: float = 0.0
@export var arrival: String = ""
## The night whose meeting spot the stretch ends at (Across Town only): the
## night the hero is first brought, 1 for the six open heroes, the night after
## the one that unlocks a later hero (README section 1).
@export var meeting_night: int = 1
@export var arrival_seconds: float = 0.0
@export var beats: Array[RoadBeatData] = []
## Out the Door only: one kit per hero who can walk it.
@export var kits: Array[RoadKitData] = []
## Lines spectators can send while voicing an enemy (README section 6).
@export var heckles: PackedStringArray = PackedStringArray()


func is_out_the_door() -> bool:
	return class_id == &""


func kit_for(hero: StringName) -> RoadKitData:
	for k: RoadKitData in kits:
		if k.class_id == hero:
			return k
	return null


func beat(index: int) -> RoadBeatData:
	for b: RoadBeatData in beats:
		if b.index == index:
			return b
	return null


## Seconds the stretch takes a first-time player (README section 7): each
## beat's Bells at 5 s plus a 4 s walk to the next corner, the opening shot,
## and the arrival in place of the last walk when the stretch ends at the
## meeting spot.
func estimate_seconds(bell_seconds: float = 5.0) -> float:
	var t: float = opening_seconds + arrival_seconds
	for i: int in beats.size():
		t += float(beats[i].bells) * bell_seconds
		if i < beats.size() - 1 or arrival_seconds <= 0.0:
			t += WALK_SECONDS
	return t
