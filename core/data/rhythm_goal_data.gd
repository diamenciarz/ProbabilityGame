class_name RhythmGoalData
extends Resource
## Finale rhythm goal (Night 5): the Choir's song, clean opening Bells,
## the Slumber meter, and the win "boss beaten and meter full".

## Song table: parallel arrays of offset seconds and weights (percent).
@export var song_offsets: PackedFloat32Array = PackedFloat32Array([-1.5, -1.0, -0.5, 0.0, 0.5, 1.0, 1.5])
@export var song_weights: PackedInt32Array = PackedInt32Array([15, 20, 10, 10, 10, 20, 15])
## Opening Bells that stay in tune before the song starts.
@export var clean_bells: int = 4
## Slumber meter size (lids) and how many start closed.
@export var meter_size: int = 8
@export var meter_start: int = 2
## Offset (seconds) at or below which a Bell is in tune.
@export var in_tune_seconds: float = 0.5
## Offset (seconds) at or above which a Bell is badly out.
@export var badly_out_seconds: float = 1.5
## How many notes the stave shows.
@export var stave_notes: int = 4
