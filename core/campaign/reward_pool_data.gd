class_name RewardPoolData
extends Resource
## A night's reward kinds, relics and face etchings.

@export var id: StringName = &""
@export var bands: Array[RewardBandData] = []
@export var relics: Array[RelicData] = []
@export var etchings: Array[EtchingData] = []


func band_after(fight_number: int) -> RewardBandData:
	for band: RewardBandData in bands:
		if band.after_fight == fight_number:
			return band
	return null


func relic(relic_id: StringName) -> RelicData:
	for item: RelicData in relics:
		if item.id == relic_id:
			return item
	return null


func etching(etching_id: StringName) -> EtchingData:
	for item: EtchingData in etchings:
		if item.id == etching_id:
			return item
	return null
