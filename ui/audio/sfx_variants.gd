class_name SfxVariants
extends RefCounted
## Recorded variants behind a fight sound name (art guide section 37). The
## Bell picks one of four church bells and a dice roll one of five recorded
## rolls, at random and never the same one twice in a row. The sound keeps its
## own name everywhere else (sounds_played, GameFeel's sound layers), and
## falls back to its single file (bell_toll.wav, dice_tumble.wav) when no
## variant is on disk.

## Sound name -> variant count.
const SETS: Dictionary[String, int] = {
	"bell_toll": AssetLookup.BELL_TOLL_VARIANTS,
	"dice_tumble": AssetLookup.DICE_ROLL_VARIANTS,
	"dice_roll": AssetLookup.DICE_ROLL_VARIANTS,
}
## Sounds that play on their own bus (its slider in Settings). Others stay on Master.
const BUSES: Dictionary[String, StringName] = {"bell_toll": &"Bell"}

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Variant picked last, by sound name (tests read this).
var last: Dictionary[String, int] = {}


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()


static func has_variants(file: String) -> bool:
	return SETS.has(file)


static func bus_for(file: String) -> StringName:
	return BUSES.get(file, &"Master")


## A variant number from 1 to the set's count, not the one picked last time
## (when the set has more than one). 0 for a sound without variants.
func pick(file: String) -> int:
	if not SETS.has(file):
		return 0
	var count: int = SETS[file]
	var prev: int = last.get(file, 0)
	var v: int
	if count > 1 and prev > 0:
		v = rng.randi_range(1, count - 1)
		if v >= prev:
			v += 1
	else:
		v = rng.randi_range(1, count)
	last[file] = v
	return v


## The stream to play for `file`: a fresh variant when it has a set, else (or
## when the variant is missing) its own file, else null.
func stream(file: String) -> AudioStream:
	var v: int = pick(file)
	if v > 0:
		var s: AudioStream = AssetLookup.bell_toll_variant(v) if file == "bell_toll" else AssetLookup.dice_roll_variant(v)
		if s != null:
			return s
	return AssetLookup.sfx(file)
