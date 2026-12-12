class_name FightRunner
extends RefCounted
## Runs fights headlessly through a SimClock and SimRng.
##
## No combat rules exist yet: an "empty" fight just ticks the clock for a
## fixed simulated duration and draws one RNG value per tick, so batch output
## proves the plumbing is deterministic. Real fights will replace _run_one.

const EMPTY_FIGHT_SECONDS: float = 10.0


## Runs `count` fights from `seed` and returns a JSON-serialisable summary.
static func run_batch(count: int, batch_seed: int, tick_rate: int = SimClock.DEFAULT_TICK_RATE) -> Dictionary:
	var master: SimRng = SimRng.new(batch_seed)
	var fights: Array[Dictionary] = []
	for i: int in count:
		fights.append(_run_one(i, master.fork(), SimClock.new(tick_rate)))
	return {
		"seed": batch_seed,
		"fights": count,
		"tick_rate": tick_rate,
		"results": fights,
	}


static func _run_one(index: int, rng: SimRng, clock: SimClock) -> Dictionary:
	var end_tick: int = clock.seconds_to_ticks(EMPTY_FIGHT_SECONDS)
	var checksum: int = 0
	while clock.tick < end_tick:
		clock.step()
		# Keep the checksum in 31 bits so it stays exact in JSON numbers.
		checksum = (checksum * 31 + rng.range_int(0, 0x7fffffff)) & 0x7fffffff
	return {
		"index": index,
		"seed": rng.get_seed(),
		"ticks": clock.tick,
		"seconds": clock.time_seconds(),
		"checksum": checksum,
		"outcome": "empty",
	}
