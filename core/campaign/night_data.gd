class_name NightData
extends Resource
## One campaign night: the map, the tide list and the story
## sequences. Loaded from data/campaign/. Nothing in here is hardcoded
## in the state machine.

@export var id: StringName = &""
@export var display_name: String = ""
@export var map: DistrictMapData
@export var tides: TideListData
@export var intro: StorySequenceData
@export var outro: StorySequenceData
@export var approach: StorySequenceData
## Night 5 fights before the finale run the Leviathan Surge.
@export var leviathan_surge: bool = false
## Night 5: every fight uses the Bell's rhythm and the Tuning Weights.
@export var rhythm: bool = false
