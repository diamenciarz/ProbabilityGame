class_name StorySequenceData
extends Resource
## Ordered story panels (an intro, an approach, or an outro).

@export var id: StringName = &""
@export var display_name: String = ""
@export var panels: Array[StoryPanelData] = []
## The Road at Dusk (onboarding.md 3.1): each player who has a road to walk
## walks it before this panel (0-based) shows; -1 for a sequence with no roads.
@export var road_before_panel: int = -1


## Seconds the timed panels add up to (panels with 0 wait for Continue).
func total_seconds() -> float:
	var t: float = 0.0
	for p: StoryPanelData in panels:
		t += p.seconds
	return t


## The narration: every panel's caption, in order.
func narration() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for p: StoryPanelData in panels:
		out.append(p.caption)
	return out
