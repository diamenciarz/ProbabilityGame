class_name NightData
extends Resource
## One campaign night: the map, the tide list, the reward pool and the
## story sequences. Loaded from data/campaign/. Nothing in here is hardcoded
## in the state machine.

@export var id: StringName = &""
@export var display_name: String = ""
@export var map: DistrictMapData
@export var tides: TideListData
@export var rewards: RewardPoolData
@export var intro: StorySequenceData
@export var outro: StorySequenceData
@export var approach: StorySequenceData
