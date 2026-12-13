class_name GameSpeed
extends RefCounted
## Game speed (docs/design/game-speed.md): how many simulated seconds pass
## per real second, as a percent from RulesData.game_speed_steps.
##
## The simulation never reads this. It counts ticks, and every cooldown,
## telegraph, Bell, Tray face and duration is measured in ticks, so slowing
## the real-time feed of ticks scales all of them together. Only the code
## that turns real time into ticks (FightSession.advance) applies it.

const FULL: int = 100


## Simulated seconds produced by `real_seconds` of real time at `percent`.
static func sim_seconds(real_seconds: float, percent: int) -> float:
	return real_seconds * float(percent) / float(FULL)


## Real seconds a span of `sim_secs` simulated seconds takes at `percent`.
static func real_seconds(sim_secs: float, percent: int) -> float:
	return sim_secs * float(FULL) / float(percent)


## Index of `percent` in `steps`, or -1 if it is not a step.
static func step_index(steps: PackedInt32Array, percent: int) -> int:
	return steps.find(percent)


## True if `percent` is one of the steps.
static func is_step(steps: PackedInt32Array, percent: int) -> bool:
	return steps.has(percent)


## The step one notch slower than `percent` (or the slowest step).
static func slower(steps: PackedInt32Array, percent: int) -> int:
	var i: int = step_index(steps, percent)
	return steps[mini(i + 1, steps.size() - 1)] if i >= 0 else steps[steps.size() - 1]


## The step one notch faster than `percent` (or the fastest step).
static func faster(steps: PackedInt32Array, percent: int) -> int:
	var i: int = step_index(steps, percent)
	return steps[maxi(i - 1, 0)] if i >= 0 else steps[0]


## The starting speed from every player's lobby vote: the median vote, taken
## over step positions, rounded towards the slower step. Votes that are not
## steps are ignored; with no valid votes the speed is the fastest step.
static func lobby_result(steps: PackedInt32Array, votes: Array[int]) -> int:
	var idx: Array[int] = []
	for v: int in votes:
		var i: int = step_index(steps, v)
		if i >= 0:
			idx.append(i)
	if idx.is_empty():
		return steps[0]
	idx.sort()
	var n: int = idx.size()
	if n % 2 == 1:
		return steps[idx[n / 2]]
	# Even count: the midpoint of the two middle positions, rounded up
	# (a higher index is a slower step).
	var lo: int = idx[n / 2 - 1]
	var hi: int = idx[n / 2]
	return steps[(lo + hi + 1) / 2]


## A mid-game vote passes on a simple majority of all players in the game:
## more than half must vote yes. Ties fail; players who did not vote count as no.
static func vote_passes(yes_votes: int, players: int) -> bool:
	return players > 0 and yes_votes * 2 > players


## Whether a player whose last call was at `last_call_s` (real seconds, or a
## negative number for never) may call a new vote at `now_s`.
static func can_call_vote(last_call_s: float, now_s: float, cooldown_s: float) -> bool:
	return last_call_s < 0.0 or now_s - last_call_s >= cooldown_s
