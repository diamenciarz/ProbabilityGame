# Balance (current state)

Measured with the Godot `sim_runner` (pinned Godot 4.8-stable) on this branch, rebased on main 65d06a3. Standard encounter, seed 42, Bell every four seconds. These tables predate the current rules (the 5 s Bell, the current card and monster set, and each class's dedicated deck) and stay as measured until the playtest reruns them. The playtest covers the Kitchen Witch and the Stoker first. Solo cells are 50 fights per class; 4-player cells are ten windows of four consecutive classes (alphabetical, wrapping) at 10 fights each; 6-player cells are ten windows of six at 5 fights each. 50 fights is a smoke-level sample: about ±14 points on a win rate; 10-fight windows are coarser. `batch` is the paced bot (section 16.3 of the core rules), `asap` plays every card and die the moment it is ready. Clear time is the mean over won fights; HP lost is damage taken per hero. The [Default difficulty](#default-difficulty) and [Play rate](#play-rate) sections are measured on the current rules and data.

## Targets

| Measure | Target |
|---|---|
| Default difficulty | Fathom 0 with nothing switched on feels right for a new party: solo clear and HP lost inside the targets below |
| Solo win, Fathom 1 (batch) | 85% or more for every class |
| Firing on ready, Fathom 1 (asap) | loses most standard fights or ends them under 25% HP (core rules 16.8) |
| Default difficulty win rate (`batch`, Fathom 0, standard encounter) | 85% solo, 80% at 4 players, 75% at 6 players (Stoker and Half-Drowned excluded) |
| Clear, Fathom 0, every party size | 55-65 s |
| Enemy warnings | every monster attack due at least 2.5 s after it is declared (tested) |
| HP lost, solo | 15-25 |
| Plays per second per hero (`batch`, 5 s Bell, solo and 4 players) | 0.42-0.52 |
| DPS | within ±15% of the class goal (core rules 16.8) |
| Old Gloam win rate, solo | about 85% |
| Old Gloam win rate, 4 players | about 80% |
| Old Gloam win rate, 6 players | about 75% |

## Solo

| Class | F0 batch win | F0 clear (s, won) | F0 HP lost | F0 cards/s | F1 batch win | F1 asap win | Gap | F1 clear (s, won) | F1 HP lost | F1 cards/s |
|---|---|---|---|---|---|---|---|---|---|---|
| affineur | 96% | 69 | 6.1 | 0.43 | 94% | 96% | -2 | 75 | 13.4 | 0.43 |
| bellringer | 100% | 66 | 2.3 | 0.58 | 100% | 100% | +0 | 65 | 3.1 | 0.56 |
| kitchen witch | 100% | 73 | 4.9 | 0.33 | 100% | 100% | +0 | 73 | 6.1 | 0.34 |
| lamplighter | 100% | 74 | 13.9 | 0.34 | 84% | 82% | +2 | 71 | 18.5 | 0.36 |
| lockkeeper | 100% | 97 | 6.0 | 0.26 | 100% | 88% | +12 | 95 | 7.9 | 0.26 |
| notary of the deep | 96% | 74 | 17.4 | 0.33 | 84% | 36% | +48 | 70 | 17.9 | 0.34 |
| scrap shepherd | 90% | 64 | 14.7 | 0.63 | 90% | 94% | -4 | 68 | 17.9 | 0.65 |
| stoker | 100% | 64 | 9.4 | 0.31 | 100% | 98% | +2 | 64 | 8.7 | 0.31 |
| the half drowned | 100% | 64 | 23.7 | 0.31 | 100% | 98% | +2 | 64 | 28.6 | 0.32 |
| underwriter | 92% | 84 | 19.7 | 0.45 | 90% | 76% | +14 | 83 | 19.3 | 0.47 |

All classes together: F0 batch 96% wins, F1 batch 94%, F1 asap 87%. Mean pacing gap 7.4 points. No F1 fight times out. Solo F0 Affineur does not time out (0 of 50; 48 wins and 2 losses).

## 4 and 6 players

Party threat is the solo threat × N. Parties win 100% of Fathom 0 fights at 4 and 6 players, and 98% at Fathom 1 with 4 players.

| Window (first class) | 4p F0 clear (s, won) | 4p F1 clear (s, won) | 6p F0 clear (s, won) |
|---|---|---|---|
| affineur | 68 | 81 | 91 |
| bellringer | 68 | 76 | 87 |
| kitchen witch | 84 | 89 | 92 |
| lamplighter | 85 | 97 | 110 |
| lockkeeper | 79 | 90 | 109 |
| notary of the deep | 77 | 85 | 111 |
| scrap shepherd | 83 | 83 (80% wins) | 91 |
| stoker | 91 | 91 | 85 |
| the half drowned | 84 | 99 | 88 |
| underwriter | 74 | 83 | 97 |

Mean clear: 4 players 79 s at Fathom 0 and 88 s at Fathom 1; 6 players 96 s at Fathom 0. Cards/s per hero is 0.31-0.32 in parties.

## Default difficulty

Measured with `tools/sim_runner.gd`, `batch` bot, standard encounter, Fathom 0, 5 s Bell, seed 1, 60 fights per cell; parties are 4 or 6 heroes of the same class. "off" marks a win rate more than 0.10 from its target. The Stoker and the Half-Drowned are outside the targets while their own fixes are pending; their rows are reported only. The settings are in core rules [11.2 and 11.3](rules/core-rules.md#112-default-difficulty): monster HP 75 / 75 / 65 / 55 / 50 / 45% and intent damage 300% at 1 to 6 players, 45% of the threat present at Bell 0 with the rest over Bells 1 to 10, and the rising tide from Bell 7, 10, 11, 11, 12, 12.

| Class | Players | Win (target) | Clear (s, won) | HP lost per hero | Plays per second |
|---|---|---|---|---|---|
| Affineur | 1 | 98% (85%) **off** | 54 | 9.9 | 0.53 |
| Affineur | 4 | 90% (80%) | 69 | 8.1 | 0.38 |
| Affineur | 6 | 97% (75%) **off** | 74 | 7.5 | 0.31 |
| Bellringer | 1 | 85% (85%) | 56 | 22.9 | 0.54 |
| Bellringer | 4 | 93% (80%) **off** | 52 | 12.9 | 0.48 |
| Bellringer | 6 | 90% (75%) **off** | 52 | 13.0 | 0.45 |
| Kitchen Witch | 1 | 100% (85%) **off** | 49 | 4.9 | 0.47 |
| Kitchen Witch | 4 | 100% (80%) **off** | 66 | 1.6 | 0.35 |
| Kitchen Witch | 6 | 100% (75%) **off** | 71 | 3.1 | 0.27 |
| Lamplighter | 1 | 87% (85%) | 52 | 16.4 | 0.49 |
| Lamplighter | 4 | 83% (80%) | 68 | 15.2 | 0.41 |
| Lamplighter | 6 | 77% (75%) | 75 | 17.9 | 0.35 |
| Lockkeeper | 1 | 80% (85%) | 61 | 25.5 | 0.49 |
| Lockkeeper | 4 | 73% (80%) | 70 | 20.2 | 0.39 |
| Lockkeeper | 6 | 53% (75%) **off** | 75 | 23.2 | 0.33 |
| Notary of the Deep | 1 | 92% (85%) | 52 | 18.7 | 0.51 |
| Notary of the Deep | 4 | 97% (80%) **off** | 71 | 15.7 | 0.45 |
| Notary of the Deep | 6 | 97% (75%) **off** | 78 | 17.0 | 0.36 |
| Scrap Shepherd | 1 | 65% (85%) **off** | 58 | 26.0 | 0.51 |
| Scrap Shepherd | 4 | 82% (80%) | 73 | 20.2 | 0.47 |
| Scrap Shepherd | 6 | 68% (75%) | 78 | 22.7 | 0.44 |
| Stoker (out of scope) | 1 | 97% (85%) **off** | 49 | 14.3 | 0.42 |
| Stoker (out of scope) | 4 | 28% (80%) **off** | 71 | 34.1 | 0.31 |
| Stoker (out of scope) | 6 | 28% (75%) **off** | 76 | 37.1 | 0.25 |
| The Half-Drowned (out of scope) | 1 | 13% (85%) **off** | 52 | 36.7 | 0.25 |
| The Half-Drowned (out of scope) | 4 | 0% (80%) **off** | - | 30.0 | 0.14 |
| The Half-Drowned (out of scope) | 6 | 0% (75%) **off** | - | 31.0 | 0.08 |
| Underwriter | 1 | 85% (85%) | 62 | 22.3 | 0.55 |
| Underwriter | 4 | 78% (80%) | 73 | 17.3 | 0.49 |
| Underwriter | 6 | 92% (75%) **off** | 76 | 15.6 | 0.49 |

Mean over the eight classes in scope: **85% solo, 80% at 4 players, 74% at 6 players**; clears 57 s solo, 70 s at 4 players and 75 s at 6 players.

**Why the rising tide.** The `batch` bot steps out of a telegraph 1.0 s after it appears (`bot_aim_seconds`), so with every warning at 2.5 s or more monsters land almost nothing on it: at authored damage, monster damage per solo fight is 0.3 to 7 HP for most classes, and at 4 players downed heroes are revived. Raising monster damage alone therefore barely moves win rates. Measured at 20 fights with the same HP, damage and wave size:

| Option | Solo win | 4p win | 6p win | Clear solo / 4p / 6p (s) |
|---|---|---|---|---|
| A: monster HP, damage and wave size only | 98% | 98% | 100% | 59 / 72 / 79 |
| B: A plus the rising tide | 93% | 75% | 66% | 58 / 69 / 75 |

Option A would need monster damage high enough that a single hit downs a hero before it moved the bot's win rate, which would make the rare hit a human takes far too punishing. The rising tide (B) turns time into the threat instead: a party that clears inside the target takes little of it, a slow party takes a lot, and it needs no shorter warning. The final settings above move the tide one Bell earlier solo and cut party monster HP further from the 20-fight run.

**Reading it.**

- **Fast, self-healing classes are untouched.** The Kitchen Witch wins every fight at every size and clears before the tide bites; the Affineur and the Bellringer are close. They are the classes to tune next (more monster pressure that does not depend on time, or more multi-Bell routines that corner a hero).
- **Slow classes carry the losses.** The Lockkeeper at 6 players clears late, so the tide reaches it in full. The Notary now wins 97% at 4 and 6 players (6 players: 30 fights), above its targets: its reach cards (Subpoena, Substitution out to 8) end fights before the tide matters.
- **Party clears are long.** 4 and 6 players clear in 70 and 75 s on average, above the 55-65 s target, even at 45% monster HP: surfacing and walking, not monster HP, set most of a party fight's length.
- **Plays per second** stays in the 0.42-0.52 band solo except the Bellringer (0.54) and the Underwriter (0.55). In parties several classes drop below it (Kitchen Witch 0.35 and Affineur 0.38 at 4 players), because downed time counts against the rate and more heroes go down.

## Old Gloam (Night 1 boss)

Same columns, `old_gloam` encounter; 300 s cap.

| Class | Solo F0 win | Solo F1 win | 4p F0 win | 4p F1 win | 6p F0 win | Solo clear (s, won) | Solo HP lost | Cards/s | Solo DPS (goal, diff) |
|---|---|---|---|---|---|---|---|---|---|
| affineur | 28% | 0% | 85% | 85% | 90% | 76 | 35.2 | 0.54 | 1.49 (1.75, -15%) |
| bellringer | 66% | 80% | 100% | 95% | 93% | 113 | 12.8 | 0.43 | 0.81 (1.65, -51%) |
| kitchen witch | 88% | 78% | 90% | 85% | 93% | 113 | 20.6 | 0.33 | 1.00 (1.90, -47%) |
| lamplighter | 90% | 84% | 90% | 70% | 93% | 121 | 17.8 | 0.34 | 0.90 (1.85, -51%) |
| lockkeeper | 48% | 12% | 85% | 45% | 93% | 203 | 30.8 | 0.28 | 0.54 (1.90, -72%) |
| notary of the deep | 0% | 0% | 80% | 35% | 90% | - | 31.0 | 0.44 | 1.21 (1.70, -29%) |
| scrap shepherd | 10% | 0% | 90% | 45% | 90% | 164 | 26.9 | 0.26 | 0.56 (1.90, -70%) |
| stoker | 22% | 50% | 75% | 55% | 90% | 180 | 22.6 | 0.12 | 0.32 (1.90, -83%) |
| the half drowned | 100% | 90% | 80% | 80% | 93% | 65 | 16.5 | 0.37 | 1.48 (1.85, -20%) |
| underwriter | 38% | 40% | 85% | 85% | 93% | 132 | 28.8 | 0.51 | 0.81 (1.65, -51%) |


**Boss tuning.** Old Gloam stays at 90 HP (solo base). Each Gloam toll's big hit warns for 70% of its normal telegraph (`gloam_toll_warning_percent`) and resolves on that tick. Adds attack. Win-rate targets: solo about 85%, 4 players about 80%, 6 players about 75%.

**Current on main 3c87e2a** (200 fights each, 90 HP):

| Party | Win | Median fight (s) |
|---|---|---|
| Solo Stoker | 100% | 88 |
| Solo Kitchen Witch | 98.5% | 91 |
| 4 players | 98.5% | 68 |
| 6 players | 95.5% | 71 |

These fights are too easy. A rerun is pending the Gloam timer and monster routines.

Charts: `docs/balance/dps_vs_goal.png`, `ttk_distribution.png`, `win_rates.png`.

## Swarms

Swarms and boss adds: at most 4 + 2 × players alive at once, and at most 6 per player surfacing in one fight (6, 24 and 36 at 1, 4 and 6 players).

Current Brinebloat swarm on main, which breaks the cap:

| Party | Peak alive | Total surfaced | Cap alive / surfaced | Win rate |
|---|---|---|---|---|
| 1 player | 11 | 6 | 6 / 6 | Solo Stoker 33%, solo Kitchen Witch 96% |
| 4 players | 20 | 48 | 12 / 24 | 27% |
| 6 players | 26 | 169 | 16 / 36 | 78% |

## Reading it

- **Firing on ready still wins.** At Fathom 1 the `asap` bot wins 87% of solo fights overall, against a target of losing most of them; only the Notary (36%) falls below half. The `batch` bot is at 84% or more for every class, so the Lamplighter and Notary (84%) sit just under the 85% target.
- **Pacing barely matters for most classes.** The mean batch−asap gap is 7.4 points. Bellringer, Kitchen Witch, Lamplighter, Stoker and Half-Drowned have gaps of 0-2, and Affineur and Scrap Shepherd do better under asap (-2, -4). Only Notary (+48), Underwriter (+14) and Lockkeeper (+12) show a clear gap. Summoners and support-heavy heroes lose little by spamming.
- **Too safe and too slow to act.** Solo HP lost is under 15 for Affineur, Bellringer, Kitchen Witch, Lamplighter (F0), Lockkeeper and Stoker. Cards/s is 0.26-0.65 solo and about 0.3 per hero in parties, against 0.7-0.9.
- **Clear times.** Solo F0 clears run 64-97 s against 55-65 s; Lockkeeper (97 s) and Underwriter (84 s) are the slowest. 4-player means are inside 70-95 s, but two F0 windows clear in 68 s and the Lamplighter and Half-Drowned windows at F1 take 97 and 99 s. 6-player parties average 96 s.
- **Timeouts.** Solo F0 Affineur does not time out (0 of 50).

## Old Gloam's Gloam Bell

The encounter tables above do not include the Gloam Bell (core rules section 2.3). Compare `old_gloam` with it on and off, at the 5 s Bell. p is the players alive at fight start: Toll Ring rings are 1 / 2 / 3 / 4 for p = 1 / 2 or 3 / 4 or 5 / 6; each Clapper Swing hits ceil(p/2) heroes; each toll spawns 1, 2, 4, 7, 8, 10 adds for p = 1 to 6, at most 4 + 4p alive, and those adds have +0 / 0 / 150 / 300 / 350 / 400% HP; adds reach their attention threshold floor((p − 1) / 2) Bells sooner than at 1 player.

| Setting | Runs |
|---|---|
| Party | Solo for each class; 4 players in the ten mixed windows above; p = 1 through 6 for the scaling table |
| Fathom | 0 and 1 |
| Bots | `batch` and `asap` |
| Gloam Bell | off; on with `min_warning_bells` 0.5; on with 0 |
| Fights | 50 per cell, 300 s cap, same seeds for on and off |

**Measure:** win rate, fight length (median and 90th percentile, won fights), HP lost, Downs, monster intents resolved per minute (15 off and 16.875 per monster on), the share of hero damage taken from intents resolved on a Gloam toll, Toll Ring ring count, heroes hit per Clapper Swing, adds surfaced per toll, and how many Bells sooner adds reach their attention threshold.

**Expected from the timing alone:** each monster lands about 12.5% more hits (16.875 a minute against 15), so monster damage rises by about the same share; with the floor off the rise is up to 37.5%. A 115 s solo fight has 11 tolls and an 80 s four-player fight 8.

**Targets:** with the Gloam Bell on, the `batch` bot's win rate drops by no more than 10 points solo and stays at 85% or more with 4 players at Fathom 0; fights lengthen by under 10%, and solo HP lost rises by no more than 5. The `asap` bot should lose more than `batch` does, since the irregular turns reward reading the bell heart. If the drop is bigger, lower boss damage or the add budget, not the period.

## Utility card value per play

50 solo fights per class, seed 61, from `tools/balance/card_credit.py`.

| Card | Value per play | Status |
|---|---|---|
| Spore Bloom | 3.85 damage | useful |
| Let It In | 5.8 Proving applied | useful |
| Early Bell | Bell pulled forward on 86% of plays, 1.32 s per play | useful |
| Flocking | 2.73 Bump damage avoided | useful |
| Banked Coals | 1 less on a hit that is not the holder's; a hero within 1 hex takes that 1 and the Stoker takes it | ally guard |
| Keen Eye | +1.76 damage | useful |
| Change Ringing | 7.82 s cooldown refunded | useful |

Banked Coals is the ally-guard rite: 1 less from each hit that is not the holder's, and a hero within 1 hex takes that 1 while the Stoker takes it. Its row is that rule.

## Play rate

Plays per second per hero is `cards_per_second_per_hero` in the `FightRunner.run_batch` summary: card plays divided by hero-seconds, so time spent downed or as a ghost counts. Measured with `tools/sim_runner.gd`, `batch` bot, standard encounter, Fathom 0, 5 s Bell, seed 1, 60 fights per cell; 4-player cells are four heroes of the same class. Solo / 4 players.

| Class | Plays per second | Win rate | HP lost per hero |
|---|---|---|---|
| Affineur | 0.53 / 0.38 | 98% / 90% | 9.9 / 8.1 |
| Bellringer | 0.54 / 0.48 | 85% / 93% | 22.9 / 12.9 |
| Kitchen Witch | 0.47 / 0.35 | 100% / 100% | 4.9 / 1.6 |
| Lamplighter | 0.49 / 0.41 | 87% / 83% | 16.4 / 15.2 |
| Lockkeeper | 0.49 / 0.39 | 80% / 73% | 25.5 / 20.2 |
| Notary of the Deep | 0.51 / 0.45 | 92% / 97% | 18.7 / 15.7 |
| Scrap Shepherd | 0.51 / 0.47 | 65% / 82% | 26.0 / 20.2 |
| Stoker | 0.52 / 0.41 | 98% / 100% | 9.2 / 13.7 |
| The Half-Drowned | 0.52 / 0.44 | 100% / 98% | 12.1 / 16.0 |
| Underwriter | 0.55 / 0.49 | 85% / 78% | 22.3 / 17.3 |

Cooldowns set the rate for most classes. The Stoker and the Half-Drowned are set by their cards, hand and Move instead (below). Jab, Lunge, Brace, Construct and Heavy Swing sit in several decks, so each class is tuned through its own cards and its class dice group. A Rite's cooldown is never shorter than its duration: replaying a running Rite refreshes it, so a shorter cooldown would let a player keep it up all fight.

Why the classes outside the band stay there:

- **Notary at 4 players.** The gap was reach: in an all-Notary party about two thirds of the idle ticks had no aimable target (Notary, 4 players, `batch` bot, seed 1, 20 fights, share of active hero-ticks, on main before the rework: no target 76.7%, batch wait 18.5%, drawback hold 3.6%, cooldown 0.6%, ally in the way 0.0%, played 0.6%; 0.24 plays per second). Allies adjacent, the bot and the Substitution ally rule were measured and are not the cause (`tests/unit/test_notary_party_play.gd` pins that allies do not stop a play). The monsters stay 4-6 hexes from heroes that cannot walk, while Jab and Lunge reached 2 and Quill Flick 3. The Notary now has Subpoena (range 5, pulls 2), one hex more on Quill Flick, Jab, Lunge, Amend the Clause and Binding Contract, a Substitution that reaches 8 (a monster within 6), and Witness (an ally, or itself alone, loads the next class-dice roll). Same measurement after the rework: no target 33.9%, batch wait 54.9%, drawback hold 5.7%, cooldown 4.1%, ally in the way 0.0%, played 1.3%; 0.45 plays per second (60 fights; 0.451 in the 20-fight probe). Of what is left, a third is cards that cannot aim (Binding Contract needs two monsters, Countersigned an F and an M face) and a third is the Move on cooldown. To rerun it: `godot --headless -s tools/balance/stall_probe.gd -- --class notary_of_the_deep --players 4 --fights 20 --seed 1`.
  Win rates with the Notary Jab still at 1 damage, Old Gloam, 40 fights, seed 7, solo / 4 / 6 players: 90% / 88% / 75% (main: 75% / 83% / 43%). The standard-encounter win rates are in the default difficulty table. Lowering the Notary Jab's own damage to 0 (its [F] bonus stays) brought the solo win rate to 92%; Subpoena's damage stays at 1.
- **Affineur and Kitchen Witch.** Their solo and 4-player rates differ by about 0.10 to 0.15, so one set of cooldowns puts one size outside the band. In parties, default difficulty puts more heroes down, and downed time counts against the rate.
- **Bellringer and Underwriter solo** (0.54 and 0.55) sit just above the band: solo fights are shorter at default difficulty, so less of the fight is spent before the first monsters are in reach.

How the Stoker and the Half-Drowned sit in the band, with their losses coming from monsters:

- **Stoker.** His keepsakes carry no drawback, so the `batch` bot never holds them, and his hand has 5 slots. Overheat damage never fills a Boiler, so in an all-Stoker party one Overheat cannot set off the next. The Boiler fills from hits taken and Overheat still hits every unit beside him, so the bot reads a Boiler within 4 of full like a telegraph: allies keep out of the hexes beside that Stoker and he keeps out of the hexes beside them. Overheat then costs allies 1.3 HP per hero per fight at 4 players. The bot never Steam Dashes through an ally and fires Blow the Valve beside an ally only with a Ward face in its [W] socket, which spares them. Blow the Valve still needs Boiler 4+ and is played about once a fight. At 4 players his rate (0.41) is held by reach: melee cards wait for a monster in range, as for the other classes whose 4-player rate fell with default difficulty.
- **The Half-Drowned.** Only Let It In feeds Corruption among her cards, with Drag Under; Spore Bloom spends it all, so drain costs 1.4 HP a fight solo and 4.8 at 4 players. Spore Bloom is a marked patch (Fuse 3, Set): the bot aims it where no hero stands and steps out before it bursts, so it costs her and her allies under 0.5 HP a fight. Ferment's death burst when a Proving monster dies beside a hero costs 1.6 HP solo and 1.1 at 4 players. The rest, 9.1 HP solo and 9.8 at 4 players, is monster hits. Drag Under can surface beside any monster, so at 4 players she reaches the fight instead of waiting by the canal.

## Open issues

1. **`asap` wins most solo fights at Fathom 1** for 9 of 10 classes (76% to 100%); only the Notary is below half.
2. **Pacing gap under 10 points** for 7 of 10 classes; negative for Affineur and Scrap Shepherd.
3. **Party clears** run 70 s at 4 players and 75 s at 6 players, above the 55-65 s target (see [Default difficulty](#default-difficulty)).
4. **Plays per second** sits outside 0.42-0.52 for the Affineur, the Kitchen Witch, the Lockkeeper and the Stoker (0.41) at 4 players, and just above it for the Bellringer and the Underwriter solo (see [Play rate](#play-rate)).
5. **Blow the Valve** is a near-dead keepsake now that Overheats do not chain: at Boiler 4+ it is played about once a fight. Its gate or its Boiler sources are the lever, measured against the Stoker's play-rate band.
6. **Win-rate spread between classes.** Kitchen Witch, Affineur and Bellringer parties win 90-100%, the Notary 97%; the class mean is on target but 12 of 24 in-scope cells are more than 0.10 off.
7. **Old Gloam and the Night 1 tides** are not remeasured: their non-boss monsters take the default-difficulty HP and damage rows, while the boss and the rising tide do not apply, so the Old Gloam tables above predate them. A solo Kitchen Witch still clears Night 1 in the flow test.

## Backlog

Tuning ideas not applied. Each line is the value now, then the proposed value. Applying any of them reruns the anti-spam and Night 1 checks.

- Rite cooldown rule: a Rite's cooldown is at least its duration plus one Bell; the Rite lines below apply it.
- Banked Coals (Stoker, 3 Bells): cooldown 10.0 s, proposed 20.0 s.
- Binding Contract (Notary, 2 Bells): cooldown 10.0 s, proposed 15.0 s.
- Flocking (Scrap Shepherd, 4 Bells): cooldown 14.0 s, proposed 25.0 s.
- High Water (Lockkeeper, 3 Bells): cooldown 12.0 s, proposed 20.0 s.
- Keen Eye (Stoker, 2 Bells): cooldown 10.0 s, proposed 15.0 s.
- Let It In (Half-Drowned, 2 Bells): cooldown 6.0 s, proposed 15.0 s.
- Pilot Flame (Lamplighter, 2 Bells): cooldown 8.0 s, proposed 15.0 s.
- Policy (Underwriter, 3 Bells): cooldown 14.0 s, proposed 20.0 s.
- Second Wind (shared, 2 Bells): cooldown 8.0 s, proposed 15.0 s.
- Simmer (Kitchen Witch, 3 Bells): cooldown 11.5 s, proposed 20.0 s.
- Hand size (`hand_size_max`): 4 to 6 slots, proposed 4 to 5; Bellringer and Underwriter go from 6 to 5 slots.
- Tray face life (`face_lifetime_seconds`): 8.0 s, proposed 10.0 s (2 Bells).
- Long Tray easing (modifier): 12.0 s, proposed 15.0 s (3 Bells).
- Final-warning pulse (view): last 1.0 s, proposed last 1.0 real s.
- Resume countdown (`resume_countdown_seconds`): 1.0 s, proposed 1.0 real s.
- Bot aim time (`bot_aim_seconds`): 1.0 s, proposed 2.0 s (a practised dodge; sims only).
- Bot drawback wait (`bot_drawback_wait_seconds`): 4.0 s, proposed 5.0 s (one Bell; sims only).

## Dice symbols

Exact enumeration: `tools/balance/dice/symbols.py` (no data reads; prints every table in this section). Faces and prices are in [dice](rules/dice.md). Every die has six equally likely faces. Dice carry no elements: cards apply their own.

### Per die

Avg Force is per face that lands (a Blank waits and rerolls until it lands one).

| Die | Avg Force | P(Force) | P(Force 2+) | P(Motion) | P(Ward) | P(Spring) | P(rare) | P(Blank) | Price alone | Price in a bag of 2-3 |
|---|---|---|---|---|---|---|---|---|---|---|
| plain | 1.67 | 100% | 50% | 0% | 0% | 0% | 0% | 0% | 4.00 | 4.73 |
| cog | 0.40 | 33% | 0% | 17% | 17% | 17% | 0% | 17% | 1.41 | 1.41 |
| brass | 0.60 | 33% | 17% | 17% | 17% | 17% | 0% | 17% | 1.88 | 2.01 |
| copper | 0.67 | 50% | 17% | 17% | 17% | 17% | 0% | 0% | 2.02 | 2.15 |
| witchbone | 1.25 | 33% | 33% | 17% | 17% | 0% | 0% | 33% | 3.11 | 3.45 |
| moon | 0.50 | 33% | 17% | 33% | 33% | 0% | 0% | 0% | 1.70 | 1.83 |
| bent_coin | 1.00 | 50% | 0% | 0% | 0% | 0% | 0% | 50% | 2.07 | 2.07 |
| clockwork | 0.33 | 33% | 0% | 17% | 17% | 33% | 0% | 0% | 1.38 | 1.38 |
| grapnel | 0.50 | 50% | 0% | 17% | 17% | 17% | 17% | 0% | 1.95 | 2.07 |
| fork | 0.80 | 50% | 17% | 17% | 17% | 0% | 17% | 17% | 2.54 | 2.79 |
| poppet | 0.40 | 33% | 0% | 0% | 33% | 17% | 17% | 17% | 1.61 | 1.66 |
| lockpick | 1.80 | 83% | 50% | 0% | 0% | 0% | 17% | 17% | 4.47 | 5.31 |

### Chance to fill the common cards

The Tray holds one roll of the class group and one roll of the starter bag (2 Cog), as they first land, before any Blank rerolls; each socket takes the best face for it. "+2 per Force" is the bonus of a single [F] socket (Jab, Lunge, Heavy Swing, Shovel, Bowl, Quill Flick, Grasp of the Deep, Arc the Wick per unit). "[F] 2+" is the threshold socket (Toll, High Water, Amend the Clause, Hot Coal in the Pocket). "[F] + [M] + [W]" is the Three-Course Supper recipe.

| Class group | [F] filled | Expected bonus, +2 per Force | [F] 2+ | [M] | [W] | [S] | [F] + [M] + [W] |
|---|---|---|---|---|---|---|---|
| Kitchen Witch, Pantry | 87% | 2.58 | 42% | 79% | 79% | 31% | 49% |
| Lamplighter, Wick | 90% | 2.65 | 42% | 60% | 60% | 52% | 27% |
| Lockkeeper, Sluice | 94% | 2.50 | 31% | 60% | 60% | 60% | 29% |
| Notary, Seal | 87% | 2.58 | 42% | 74% | 74% | 42% | 41% |
| Bellringer, Carillon | 91% | 2.67 | 42% | 67% | 67% | 73% | 36% |
| Stoker, Firebox | 87% | 3.46 | 56% | 60% | 60% | 42% | 25% |
| Affineur, Cellar | 93% | 2.46 | 31% | 52% | 68% | 60% | 28% |
| Scrap Shepherd, Flock | 93% | 2.20 | 17% | 67% | 67% | 67% | 37% |
| Underwriter, Ledger | 93% | 2.19 | 17% | 54% | 54% | 31% | 19% |
| Half-Drowned, Undertow | 90% | 3.52 | 56% | 52% | 52% | 31% | 19% |

Per class group roll:

| Group | Avg Force | P(1+ Motion) | P(1+ Ward) | P(1+ Spring) | P(1+ rare) | P(1+ Blank) | P(Doubles) | P(Jackpot) |
|---|---|---|---|---|---|---|---|---|
| Starter bag: 2 Cog | 0.80 | 36% | 36% | 36% | 0% | 31% | 0.0% | 0.00% |
| Kitchen Witch, Pantry | 1.50 | 70% | 70% | 0% | 0% | 0% | 7.4% | 0.46% |
| Lamplighter, Wick | 2.00 | 49% | 49% | 36% | 20% | 42% | 7.4% | 0.46% |
| Lockkeeper, Sluice | 1.83 | 42% | 42% | 42% | 17% | 0% | 2.8% | 0.00% |
| Notary, Seal | 1.60 | 64% | 64% | 20% | 0% | 17% | 7.4% | 0.46% |
| Bellringer, Carillon | 2.13 | 57% | 57% | 66% | 0% | 42% | 7.4% | 0.46% |
| Stoker, Firebox | 2.90 | 55% | 55% | 20% | 0% | 63% | 5.6% | 0.00% |
| Affineur, Cellar | 1.73 | 31% | 58% | 44% | 20% | 17% | 2.8% | 0.00% |
| Scrap Shepherd, Flock | 1.87 | 57% | 57% | 57% | 0% | 42% | 0.0% | 0.00% |
| Underwriter, Ledger | 2.50 | 33% | 33% | 0% | 0% | 75% | 0.0% | 0.00% |
| Half-Drowned, Undertow | 3.50 | 44% | 44% | 0% | 0% | 78% | 5.6% | 0.00% |

- A filled [F] socket is worth 2.2 to 3.5 damage. The Stoker and the Half-Drowned hit hardest through it, the Scrap Shepherd and Underwriter least.
- [F] fills on 87 to 94% of first landings; the misses are Trays whose only Force faces are still waiting as Blanks, and they fill once those reroll.
- Every class can fill every common socket from its own Tray: [M] and [W] on 52 to 79%, [S] on 31 to 73% (the starter bag carries the Spring for classes whose group has none).
- Every class group stays under 8% Doubles and 0.5% Jackpot (vision: rare events stay rare). Only bright faces match.
- The Three-Course Supper recipe lands on 49% of Kitchen Witch Trays, 22% from the Pantry alone.
- These are best-face numbers from a fresh Tray. In a fight, other cards spend faces first; the fill rates for Fuse open sockets in [design/fuse.md](design/fuse.md#5-open-sockets-fill-rates) include that.

## Dice bags

Model and sim: `tools/balance/dice/` (see its README). Charts: `docs/balance/bag_hoarding.png`, `docs/balance/bag_reload_sinks.png`.

### Value and cooldowns

A bag's value is its useful symbols per second, in Force units ([dice 3.1](rules/dice.md#31-value-model)): symbol worth = price / 2.4, a die gives one landed face per roll (Blanks reroll), and a cycle takes the bag's cooldown, plus τ per face spent, plus 1.0 s per Blank reroll round, less weld and Jackpot savings. Each bag has its own cooldown, 2.5 to 9.0 s, with a median that falls with rarity class (about 6 s for Hedge to 4 s for Aetherbound); the starter bag (2 Cog) has 3.7 s and is worth 0.172 Force per second at the reference playstyle (τ = 1.5 s per face).

| Symbol | `force` | `motion` | `ward` | `spring` | `hook` | `fork` | `poppet` | `key` | `blank` |
|---|---|---|---|---|---|---|---|---|---|
| Price per count | 2.4 | 1.0 | 0.5 | 1.0 | 2.0 | 2.0 | 1.5 | 1.5 | 0 |

- A Blank costs one 1.0 s round each time it lands, never a face, so it costs more in a bag that cycles fast and in a 1-die bag (no other face to spend while it waits).
- Rare symbols are priced at about the damage they add on an average play: a Hook or Fork at 2.0, a Poppet or Key at 1.5. They are first estimates.

### Rules

- A Jackpot cooldown reset happens at most once per Bell per bag.
- Each bag after the first makes card cooldowns 10% slower, additive.
- A sink card deals its base 3 plus 1 per Force on the faces it takes. Target sink share: about 1 in 8 cards.

### Current results

- At a 10% penalty per extra bag the best is 4 bags, which is also the most a hero may carry; 6 bags would reach 0.96 and 8 bags 0.87 of the best DPS.
- A plain 3-dice bag matches a 1-die special only at about 0.8 dice/s spent, and is 4-10% behind at 0.1-0.4 dice/s.
- With sinks at 1 in 8, a partly spent bag stays locked for a median of 1.5 s and a p90 of about 4.8 s.

Model limits: these three results come from the bag timing sim (`sim.py` and the `exp_*` sweeps), which still rolls numbered faces with no Blanks and gives every bag a fixed reload of four seconds × 1.0 / 0.93 / 0.85 by size, not its own cooldown; they depend mostly on spending and reload timing, and are due a rerun on six-faced symbol dice with waiting Blanks. Welds are only priced, not simulated, and Answer refunds, rare symbols, basic uses and the Bell are not modelled.

## Bag rarity

Model and sim: `tools/balance/dice/bag_gen.py` and `bag_rarity_sim.py` (see the README); rules in [dice section 8](rules/dice.md#8-bag-generation-and-rarity). Charts: `docs/balance/bag_value_score.png`, `docs/balance/bag_rarity_drift.png`. Numbers below are from `bag_rarity_sim.py --seed 7` (20,000 bags, 300 random playstyles).

**Playstyles.** The sim's random playstyle multiplies each common symbol's worth by a lognormal factor (sd 0.5), all rares by one shared lognormal taste (sd 0.6) with a little spread each, and draws τ (seconds per face spent) log-uniform from 0.7 to 3.0 s.

### Targets

| Check | Target | Result |
|---|---|---|
| Value rises with score, smoothly | monotonic; 10 score = +1% | every 200-score bin rises; reference value within 1% of target for over 99.5% of bags, worst 1.2% |
| Holds under other playstyles | high rank correlation | Spearman of value with score: median 0.974, lowest 0.876 |
| One class up beats one class down | 60% or more | 83% to 95% |
| Two classes up | 85% or more | 96% to 100% |
| No higher-class bag strictly worse | none | 0 of 3,000 random pairs per class step is worse for every playstyle; each class's median beats the class below for every playstyle |
| Starter bag against Hedge drops | starter at least the median Hedge | median Night 1 Hedge drop = 0.985 of the starter bag (p10 0.914, p90 1.070) |
| No dominant split at equal score | no split best for most playstyles | best for at most 39% of playstyles |
| Every bag legal | 0 illegal | 0 of 20,000 |
| Analytic value matches the timed sim | close | timed / analytic median 0.994, p10 0.926, p90 1.033; rank correlation 0.997 |

### Classes

Drop share by Night, and what each class's bags look like (Night 3 drops). Blanks and the cooldown follow the class curves (Blanks 2.3 per die at 1200 to 0 at 2050; median cooldown 6.3 s at 1200 to 4.0 s at 2050 and 3.8 s at 2800).

| Class | Score | Night 1 | Night 2 | Night 3 | Night 4 | Night 5 | Median cooldown (p10 to p90) | Blanks per die | Bags with a rare | Value vs Hedge, reference | Random playstyles p10 / median / p90 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Hedge | under 1400 | 44% | 36% | 28% | 19% | 11% | 5.9 s (4.4 to 7.8) | 2.0 | 29% | 1.00 | 1.00 |
| Tinkered | 1400 to 1649 | 38% | 37% | 35% | 31% | 25% | 5.4 s (4.0 to 7.0) | 1.3 | 56% | 1.24 | 1.21 / 1.24 / 1.29 |
| Hexed | 1650 to 1849 | 13% | 17% | 21% | 25% | 26% | 4.8 s (3.6 to 6.7) | 0.8 | 79% | 1.53 | 1.47 / 1.54 / 1.64 |
| Gilded | 1850 to 2049 | 4% | 7% | 11% | 16% | 21% | 4.3 s (3.2 to 5.8) | 0.4 | 88% | 1.85 | 1.74 / 1.87 / 2.02 |
| Aetherbound | 2050 to 2399 | 1% | 2% | 5% | 9% | 15% | 4.0 s (3.0 to 5.3) | 0 | 97% | 2.27 | 2.11 / 2.32 / 2.57 |
| Eldritch | 2400 and up | under 1% | under 1% | under 1% | 1% | 1% | 3.8 s (2.9 to 4.9) | 0 | 100% | 3.14 | 2.85 / 3.22 / 3.62 |

### Value against score

| Score | 1200-1399 | 1400-1599 | 1600-1799 | 1800-1999 | 2000-2199 | 2200-2399 | 2400-2599 | 2600-2799 | 2800-2999 |
|---|---|---|---|---|---|---|---|---|---|
| Value / starter bag, reference | 0.99 | 1.21 | 1.48 | 1.80 | 2.20 | 2.68 | 3.27 | 4.00 | 4.88 |
| Value / starter bag, random playstyles (median) | 0.97 | 1.20 | 1.45 | 1.78 | 2.19 | 2.68 | 3.29 | 4.05 | 4.81 |

### Higher class against lower class

P(a random bag of the row's class gives more value than a random bag of the column's class), same random playstyle, Night 3 scores within each band:

| Higher \ lower | Hedge | Tinkered | Hexed | Gilded | Aetherbound |
|---|---|---|---|---|---|
| Tinkered | 84% | | | | |
| Hexed | 96% | 84% | | | |
| Gilded | 99% | 96% | 83% | | |
| Aetherbound | 100% | 99% | 97% | 86% | |
| Eldritch | 100% | 100% | 100% | 99% | 95% |

How much the class gap depends on how different playstyles are (symbol worth sd):

| Worth sd | One class up, lowest | mean | Two classes up, lowest | mean |
|---|---|---|---|---|
| 0.3 | 89% | 91% | 98% | 99% |
| 0.5 | 81% | 85% | 95% | 96% |
| 0.8 | 76% | 80% | 89% | 91% |
| 1.1 | 70% | 74% | 83% | 86% |

**Trading.** For a random bag and a party of 4 random playstyles, the bag is worth (against each player's own starter bag) a median 1.30× as much to the player it suits best as to the one it suits least (p90 1.82×).

### Splits at equal score

Score 1800, bags grouped by dice count and cooldown (tempo under 4 s, steady 4 to 6 s, burst 6 s and over). Value is against the mean of all bags at that score for the same playstyle; "fast" players spend a face in under 1.45 s.

| Split | Reference | Random p10 | median | p90 | Fast players | Slow players | Best for |
|---|---|---|---|---|---|---|---|
| 1 die, steady | 1.00 | 0.81 | 0.97 | 1.18 | 0.91 | 1.05 | 38% |
| 1 die, tempo | 1.00 | 0.88 | 0.98 | 1.11 | 0.94 | 1.03 | 0% |
| 2 dice, burst | 1.00 | 0.94 | 1.00 | 1.06 | 0.96 | 1.03 | 4% |
| 2 dice, steady | 1.00 | 0.97 | 1.00 | 1.04 | 1.00 | 1.00 | 3% |
| 2 dice, tempo | 1.00 | 0.95 | 1.00 | 1.06 | 1.03 | 0.98 | 7% |
| 3 dice, burst | 1.00 | 0.96 | 1.01 | 1.05 | 1.01 | 1.00 | 16% |
| 3 dice, steady | 1.00 | 0.96 | 1.00 | 1.04 | 1.03 | 0.98 | 0% |
| 3 dice, tempo | 1.00 | 0.92 | 1.00 | 1.09 | 1.06 | 0.95 | 30% |

At 1400 and 2200 the picture is the same: no split is best for more than 39% of playstyles, and 1-die bags swing furthest either way.

### Drift

| Stage | Curve centre | Hedge | Tinkered | Hexed | Gilded | Aetherbound | Eldritch | Median value / starter |
|---|---|---|---|---|---|---|---|---|
| Night 1 | 1350 | 44% | 38% | 13% | 4% | 1% | under 1% | 1.13 |
| Night 2 | 1450 | 36% | 37% | 17% | 7% | 2% | under 1% | 1.19 |
| Night 3 | 1550 | 28% | 35% | 21% | 11% | 5% | under 1% | 1.28 |
| Night 4 | 1650 | 19% | 31% | 25% | 16% | 9% | 1% | 1.41 |
| Night 5 | 1750 | 11% | 25% | 26% | 21% | 15% | 1% | 1.55 |
| Long Night wave 10 | 1870 | 6% | 17% | 25% | 25% | 23% | 4% | 1.75 |
| Long Night wave 20 | 1990 | 2% | 10% | 19% | 26% | 34% | 9% | 1.97 |
| Long Night wave 40 | 2230 | under 1% | 2% | 7% | 17% | 44% | 29% | 2.51 |
| Long Night wave 80 | 2700 | 0% | under 1% | under 1% | 1% | 14% | 84% | 3.99 |

### Model limits

- The value model counts symbols, not fights. It does not know which cards a hero holds, so a playstyle is only a set of symbol worths and a spending speed; the class-gap numbers move with how different those are (table above).
- The extra-bag card cooldown penalty (+10% per bag) is not in a bag's value. A Hedge bag near the 1200 floor (0.90 of the starter bag) may not pay for that penalty for every hero; the bag timing sim should check this once it uses per-bag cooldowns.
- At the Long Night's cap (centre 2700) Eldritch is 84% of drops; the hidden score still sets each bag's strength, but the class says less that deep.

## Rule G check

`tools/balance/rule_g_check.gd` checks [core rules 5.11](rules/core-rules.md#511-a-die-on-a-card-beats-the-die-alone): for every card with sockets in each class's deck and keepsakes, it compares a face spent on the card with that face's best basic use ([dice 1.1](rules/dice.md#11-symbols)) in one unit, damage-equivalent. It reads the real card, Move and dice resources and changes nothing.

```
godot --headless --path . -s tools/balance/rule_g_check.gd -- [--class stoker] [--config f.cfg] --out rule_g.json
```

It writes `rule_g.json` (every row, counts and the five worst fails) and `rule_g.md` (a table), and prints the counts. The test is `tests/unit/test_rule_g_check.gd`.

**Rates.** The conversion rates (Ward, Rind, Move hex, range, push, pull, status, a second of cooldown, a Bell, a hex of radius, a Bump stack, a shared hit, a spared ally, an extra toss, a guard stripped and so on) and the model's assumptions (units hit by an area card, heroes within 1, units a dash passes) are in `tools/balance/rule_g_rates.cfg`, one comment per value. Change them there.

**What is compared.**

- Charge counts on the same card: +1 of the card's main number per Force, up to +3, on every unit the card hits.
- Step is the class Move with the face in its [M] socket, valued as hexes moved, path damage and status, the cost it skips, and the Move's extra from the rates file.
- Cover is 2 Ward per Ward, Wind is 1 s per Spring, and the rares' basic uses are Haul, Spark, Stand-in and Pick.
- A socket that gives a Step (dice 1.2) adds Step's full value to the card, so only its own rider counts in the margin. A socket that waives the card's drawbacks adds the Recoil it saves as HP not paid.
- Fixed faces `x1`, `x2` and `x3` are compared one by one, but only up to the most of that symbol one face of any die in `data/dice/` carries (`face_counts_from_dice`): no die rolls Spring, Motion or Ward ×2, so those sockets are checked at `x1`. A threshold such as "[F] 2+" is checked on `x2` and `x3` only. The socket's verdict uses its worst face. A [Any] socket on a card that hands the face on (Second Helping) is valued as that face's basic use one symbol bigger, and `launch_after_step` as `launch_after_step_range` hexes of reach.
- Every card with sockets also gets one row per rare (Hook, Fork, Poppet, Key) for its rare slot. Fork's rider is half the first damage, rounded up, and at least `fork_min_damage` (2). The rares in `rare_slot_basic_use` (Hook, Poppet, Key) add their basic use to their rider.
- The expected margin is the average over the faces of the class's dice group that fit the socket, with the share of faces that fit. The group is read from the class's `DiceGroupData` and `DiceData`, each face counted once per its weight (`dice_source` is `data`). A pre-symbol face is read through `[legacy_faces]` in the rates file: a Pips value is that much Force by the rules' `pips_force` (1 to 3 are x1, 4 and 5 are x2, 6 is x3, as on the Plain die), Motion and Ward are x1, and Essence, Star and Crack fit no socket. Only a class with no dice group falls back to `[fallback_dice]` (`dice_source` is `fallback`).

**Verdicts.**

| Verdict | Meaning |
|---|---|
| pass | The card beats the basic use on every face checked. |
| equal | The card ties the basic use on its worst face. This breaks rule G. |
| fail | The card loses to the basic use on at least one face. |
| borderline | The pass or fail flips when any one rate moves by 25% either way; `base_verdict` and `flips_on` name the result and the rates. |
| manual | Part of the socket has no rate (a Move socket that waives the Move's cost) and the valued part does not pass on its own. A person judges it. |

**Reading current data.** A Pips socket's `damage_per_force` is damage per Force, and one that adds the face's value to damage is read as +1 damage per Force, which ties Charge. A Pips threshold is the Force of that value: "[P] 4+" is "[F] 2+", checked on x2 and x3, and its bonus counts once while damage per Force still counts per Force. Its unvalued parts (more area, a wider rotation, a second face) are listed in the notes; the verdict comes from the valued part. The engine reads `damage_per_force` on a Pips face through the same `pips_force` table. Essence, Star and Crack sockets are left out of the counts and listed under `skipped`, so the tool runs unchanged on decks that no longer have them. Sockets in the symbol schema (`damage_per_force`, `min_force`, `ward_per_ward`, `spring_seconds`, `grants_step`, `waives_drawbacks`) are read directly.

**Current results.** 308 sockets, all pass: 52 card sockets (27 Essence sockets skipped) and 256 rare-slot rows. The classes overview has the table.
