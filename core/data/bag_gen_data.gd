class_name BagGenData
extends Resource
## Every number of bag generation (docs/rules/dice.md section 8), stored as
## `data/rules/bag_gen.tres`. `BagGenerator` reads it; nothing in code carries
## a generator number.

const PATH: String = "res://data/rules/bag_gen.tres"


## The shipped generator data, or null if the file is missing.
static func load_default() -> BagGenData:
	return load(PATH) as BagGenData if ResourceLoader.exists(PATH) else null


# --- Score curve ---
@export var score_sd: float = 300.0
## A draw under this is reflected above it.
@export var score_min: int = 1200
## A draw over this is clamped.
@export var score_max: int = 3400
@export var night_centre_base: float = 1350.0
@export var night_centre_per_night: float = 100.0
@export var long_night_centre_base: float = 1750.0
@export var long_night_centre_per_wave: float = 12.0
@export var long_night_centre_max: float = 2700.0
@export var fathom_centre_step: float = 50.0

# --- Score to value ---
@export var score_per_point: float = 10.0
@export var value_per_point: float = 0.01
@export var starter_score: int = 1310
## The anchor of the value curve: V(1000) is its value over 1.01 ^ 31.
@export var starter_bag: BagData

# --- Value model ---
@export var reference_seconds_per_face: float = 1.5
@export var blank_round_seconds: float = 1.0
@export var face_lifetime_seconds: float = 8.0
## Symbol id -> price. Worth in Force units is the price over Force's price.
@export var symbol_prices: Dictionary[StringName, float] = {
	&"force": 2.4, &"motion": 1.0, &"ward": 0.5, &"spring": 1.0,
	&"hook": 2.0, &"fork": 2.0, &"poppet": 1.5, &"key": 1.5,
}
@export var commons: Array[StringName] = [&"force", &"motion", &"ward", &"spring"]
@export var rares: Array[StringName] = [&"hook", &"fork", &"poppet", &"key"]
## A face with a rare symbol, or this many of one common, is bright.
@export var bright_count_min: int = 2

# --- Class shape: (score, value) points, straight lines between them ---
@export var blank_curve: Array[Vector2] = [Vector2(1200, 2.3), Vector2(2050, 0.0)]
@export var blank_jitter: float = 0.6
@export var cooldown_curve: Array[Vector2] = [Vector2(1200, 6.3), Vector2(2050, 4.0), Vector2(2800, 3.8)]
@export var cooldown_jitter: float = 0.22
@export var cooldown_fit: float = 0.15

# --- Caps ---
@export var cooldown_min: float = 2.5
@export var cooldown_max: float = 9.0
@export var cooldown_step: float = 0.1
@export var blank_max: int = 4
@export var face_count_max: int = 3
@export var rare_faces_max: int = 1

# --- Generator ---
## Weights of 1, 2 and 3 dice.
@export var dice_weights: PackedFloat32Array = PackedFloat32Array([0.3, 0.4, 0.3])
## Weights of the themes, in `commons` order.
@export var theme_weights: PackedFloat32Array = PackedFloat32Array([0.4, 0.2, 0.2, 0.2])
@export var mono_theme: float = 0.6
@export var die_focus_alpha: float = 1.2
## Symbol upgrade, extra common symbol.
@export var lever_weights: PackedFloat32Array = PackedFloat32Array([3.0, 1.0])
@export var rare_weight_low: float = 0.25
@export var rare_weight_high: float = 1.5
## Scores the rare lever weight rises between.
@export var rare_weight_from_score: float = 1300.0
@export var rare_weight_to_score: float = 2300.0
@export var tolerance: float = 0.004

# --- Classes, lowest first ---
@export var rarity_classes: Array[BagRarityData] = []


## The class for `score`: the last whose minimum it reaches.
func rarity_for_score(score: int) -> BagRarityData:
	var out: BagRarityData = null
	for r: BagRarityData in rarity_classes:
		if out == null or score >= r.min_score:
			out = r
	return out


func rarity(id: StringName) -> BagRarityData:
	for r: BagRarityData in rarity_classes:
		if r.id == id:
			return r
	return null


## Centre of the score curve for a campaign Night, at a Fathom level.
func night_centre(night: int, fathom: int = 0) -> float:
	return night_centre_base + night_centre_per_night * float(maxi(night, 1) - 1) + fathom_centre_step * float(maxi(fathom, 0))


## Centre of the score curve for a Long Night wave, at a Fathom level.
func long_night_centre(wave: int, fathom: int = 0) -> float:
	return minf(long_night_centre_base + long_night_centre_per_wave * float(wave), long_night_centre_max) + fathom_centre_step * float(maxi(fathom, 0))
