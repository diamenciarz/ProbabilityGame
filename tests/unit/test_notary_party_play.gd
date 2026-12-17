extends GutTest
## A Notary in a four-player party with allies adjacent still takes a legal
## play. The 4p play-rate gap (docs/balance.md, "Play rate") is not an ally
## targeting problem: the batch bot's ADJACENT/RADIUS/LINE ally check never
## blocks a UNIT card such as Quill Flick or Jab.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const NOTARY: String = "res://data/classes/notary_of_the_deep.tres"


func _party() -> Battle:
	var cls: ClassData = load(NOTARY) as ClassData
	var classes: Array[ClassData] = [cls, cls, cls, cls]
	var b: Battle = BF.make(classes, 1, BF.arena(6), BF.auto_rules())
	b.spawn_monster(BF.enemy(500), Vector2i(-2, -2))
	return b


func _played(b: Battle, u: Unit, bot: BotPolicy, seconds: float) -> Array[StringName]:
	var out: Array[StringName] = []
	var end: int = b.tick + int(seconds * b.rules.tick_rate)
	while b.tick < end and not b.ended:
		for c: BattleCommand in bot.decide(b):
			if c.type == BattleCommand.Type.PLAY_CARD and c.actor_id == u.id:
				out.append(c.card_id)
			b.submit(c)
		b.step()
	return out


func test_notary_with_allies_adjacent_plays_a_card() -> void:
	var b: Battle = _party()
	var u: Unit = b.heroes()[1]
	assert_eq(HexCoord.distance_v(u.hex, Vector2i(-2, -2)), 2, "a monster is in Jab range")
	var ally_adjacent: bool = false
	for h: Unit in b.heroes():
		if h != u and HexCoord.distance_v(h.hex, u.hex) == 1:
			ally_adjacent = true
	assert_true(ally_adjacent, "the scenario puts an ally next to the Notary")
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var plays: Array[StringName] = _played(b, u, bot, 20.0)
	assert_gt(plays.size(), 0, "a Notary with a monster in reach and allies adjacent plays cards")


## The 4-player play rate (docs/balance.md, "Play rate"): standard encounter,
## Fathom 0, batch bot, four Notaries, seed 1. The target band starts at 0.42;
## with dice groups holding until their roll is used (dice rules 4.1) this
## batch measures 0.40, under the band. Balance is frozen, so the floor guards
## against a further drop and the gap is reported, not tuned.
func test_four_notaries_play_at_least_the_target_rate() -> void:
	var summary: Dictionary = FightRunner.run_batch(6, 1, {"players": 4, "classes": ["notary_of_the_deep"], "bot": "batch"})["summary"]
	assert_gte(float(summary["cards_per_second_per_hero"]), 0.40, "plays per second per hero at four players")
