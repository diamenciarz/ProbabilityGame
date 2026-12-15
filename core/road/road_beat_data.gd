class_name RoadBeatData
extends Resource
## One beat of a Road at Dusk stretch (onboarding.md 7; README section 3):
## a short street fight that teaches one idea. Everything a beat does is here,
## so a new road is data only. RoadRunner plays it.

## Order on the road, from 1.
@export var index: int = 1
@export var title: String = ""
## The `lessons_done` ids the beat writes when it succeeds.
@export var teaches: Array[StringName] = []
@export var arena: ArenaData
@export var hero_hex: Vector2i = Vector2i.ZERO
## Out the Door: the hand is the walker's kit (RoadKitData), not the lists below.
@export var use_kit: bool = false
@export var keepsakes: Array[CardData] = []
## Drawn cards, top first. Unshuffled unless `shuffle` (the final fight).
@export var deck_order: Array[CardData] = []
@export var shuffle: bool = false
## Starting HP and gauge (-1 = full HP, the class's starting gauge).
@export var start_hp: int = -1
@export var start_gauge: int = -1
## Faces already in the Tray, oldest first ("force_1", "motion_1").
@export var tray: PackedStringArray = PackedStringArray()
## Out the Door: the Tray starts with the kit's `socket_faces`.
@export var kit_tray: bool = false
@export var rolls: Array[RoadRollData] = []
@export var waves: Array[RoadWaveData] = []
## The hero's own objects already on the board (a lamp, a wheel, lambs).
@export var objects: Array[RoadObjectData] = []
## Work spots (wall hexes) the hero must stand beside (counter `spots`).
@export var spots: Array[Vector2i] = []
## The neighbour (an ally that never attacks): it walks one hex per Bell along
## `ally_path`; the last hex is their door.
@export var ally: SummonData
@export var ally_path: Array[Vector2i] = []
## At most 8 words, shown at the edge from the start of the beat.
@export var street_line: String = ""
## The beat's one edge hint. Its `trigger` is one of RoadRunner.HINT_TRIGGERS.
@export var edge_hint: HintData
## The card the hint's aim_card and card_played triggers watch.
@export var hint_card: StringName = &""
## At most 20 words, written to the hero's Codex page when the beat starts.
@export var codex_title: String = ""
@export var codex_note: String = ""
@export var win: Array[RoadGoalData] = []
## The beat fails when this Bell rings (0 = no limit).
@export var fail_bell: int = 0
@export var gold: Array[RoadGoalData] = []
## Bells a first-time player takes (README section 7).
@export var bells: int = 0
@export var target_seconds: float = 0.0
