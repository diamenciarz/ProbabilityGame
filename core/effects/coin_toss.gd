class_name CoinToss
extends RefCounted
## The coin toss shared by Double or Nothing and Call the Coin: a fair 50%,
## tossed 1 + `extra` times, keeping heads if any toss lands heads.


## Tosses for `source` over `target` and emits COIN_TOSSED. True on heads.
static func toss(battle: Battle, source: Unit, target: Unit, extra: int = 0) -> bool:
	var heads: bool = false
	for k: int in 1 + maxi(extra, 0):
		if battle.rng.range_int(0, 1) == 1:
			heads = true
	battle._emit(battle.T.COIN_TOSSED, battle.credit_of(source), target.id if target != null else -1, 1 if heads else 0)
	return heads
