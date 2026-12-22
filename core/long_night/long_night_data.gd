class_name LongNightData
extends Resource
## Tunable Long Night numbers (docs/campaign/long-night.md). The generator
## and the run read these; they do not change campaign fight numbers.

const PATH: String = "res://data/long_night/long_night.tres"

@export var watch_length: int = 5
@export var elite_wave_index: int = 4
@export var deepening_start: int = 11
@export var deepening_step: int = 5
@export var surfacing_bells_early: int = 8
@export var surfacing_bells_late: int = 12
@export var start_threat_percent: int = 35
@export var fodder_floor_min_percent: int = 20
@export var fodder_floor_max_percent: int = 30
@export var mover_max_percent: int = 30
@export var artillery_max_percent: int = 25
@export var attention_reroll_percent: int = 60
@export var guest_max_percent: int = 25
@export var distinct_types_max: int = 5
@export var unfamiliar_types_max: int = 2
@export var unfamiliar_sightings: int = 3
@export var mix_rerolls: int = 24
@export var deeper_boss_hp_percent: int = 15
@export var deeper_add_threat_percent: int = 10
@export var boss_score_threat: int = 30
@export var score_per_threat: int = 10
@export var feat_turnabout: int = 20
@export var feat_detune: int = 5
@export var feat_answer: int = 3
@export var feat_building: int = 15
@export var feat_citizen: int = 10
@export var nobody_down_percent: int = 10
## g(w) for waves 1 to 10. Index 0 is unused. Wave 5 is a Bell wave (0).
@export var curve: PackedFloat32Array = PackedFloat32Array([0.0, 0.70, 0.78, 0.86, 0.94, 0.0, 1.10, 1.18, 1.26, 1.34, 1.40])
@export var curve_hold: float = 1.40
@export var boss_ids: PackedStringArray = PackedStringArray(["old_gloam", "vat_mother", "auditor", "the_unrung", "precentor"])
@export var district_ids: PackedStringArray = PackedStringArray(["tallow_reach", "brewery_wharves", "chancery_cut", "foundry_locks", "the_constant"])
@export var district_nights: PackedInt32Array = PackedInt32Array([1, 2, 3, 4, 5])


static func load_default() -> LongNightData:
	if ResourceLoader.exists(PATH):
		return load(PATH) as LongNightData
	return LongNightData.new()


func g(wave: int) -> float:
	if wave <= 0:
		return 0.0
	if wave < curve.size():
		return curve[wave]
	return curve_hold


func is_bell_wave(wave: int) -> bool:
	return wave >= watch_length and wave % watch_length == 0


func is_elite_wave(wave: int) -> bool:
	return wave >= elite_wave_index and wave % watch_length == elite_wave_index


func deepening_at(wave: int) -> int:
	if wave < deepening_start or deepening_step <= 0:
		return 0
	return 1 + (wave - deepening_start) / deepening_step


func surfacing_bells_for(wave: int) -> int:
	if is_bell_wave(wave):
		return surfacing_bells_late
	return surfacing_bells_early if g(wave) < 1.0 else surfacing_bells_late


func watch_of(wave: int) -> int:
	return maxi(1, (maxi(wave, 1) - 1) / watch_length + 1)
