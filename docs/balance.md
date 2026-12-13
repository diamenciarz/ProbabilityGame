# Balance (current state)

Measured with the Godot `sim_runner` (pinned Godot 4.8-stable) on this branch, rebased on main 65d06a3. Standard encounter, seed 42, Bell every four seconds. These tables were measured at a four-second Bell, not the current five, and stay as measured until Playtest reruns them. Solo cells are 50 fights per class; 4-player cells are ten windows of four consecutive classes (alphabetical, wrapping) at 10 fights each; 6-player cells are ten windows of six at 5 fights each. 50 fights is a smoke-level sample: about ±14 points on a win rate; 10-fight windows are coarser. `batch` is the paced bot (section 16.3 of the core rules), `asap` plays every card and die the moment it is ready. Clear time is the mean over won fights; HP lost is damage taken per hero.

## Targets

| Measure | Target |
|---|---|
| Solo win, Fathom 1 (batch) | 55-80% for every class |
| Pacing gap, Fathom 1 | batch wins 10-15 points more than asap |
| Solo clear, Fathom 0 | 60 s (55-65 s) |
| 4-player clear | 70-95 s |
| HP lost, solo | 15-25 |
| Cards per second | 0.7-0.9 |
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

- **Solo is too easy for most classes.** At Fathom 1, Bellringer, Kitchen Witch, Lockkeeper, Stoker and Half-Drowned win 100%, and every class is at 84% or more, so eight classes sit above the 80% ceiling and none is below 55%.
- **Pacing barely matters for most classes.** The mean batch−asap gap is 7.4 points against 10-15. Bellringer, Kitchen Witch, Lamplighter, Stoker and Half-Drowned have gaps of 0-2, and Affineur and Scrap Shepherd do better under asap (-2, -4). Only Notary (+48), Underwriter (+14) and Lockkeeper (+12) show a clear gap. Grip holds any card played inside a Dread telegraph. Summoners and support-heavy heroes lose little by spamming.
- **Too safe and too slow to act.** Solo HP lost is under 15 for Affineur, Bellringer, Kitchen Witch, Lamplighter (F0), Lockkeeper and Stoker. Cards/s is 0.26-0.65 solo and about 0.3 per hero in parties, against 0.7-0.9.
- **Clear times.** Solo F0 clears run 64-97 s against 55-65 s; Lockkeeper (97 s) and Underwriter (84 s) are the slowest. 4-player means are inside 70-95 s, but two F0 windows clear in 68 s and the Lamplighter and Half-Drowned windows at F1 take 97 and 99 s. 6-player parties average 96 s.
- **Timeouts.** Solo F0 Affineur does not time out (0 of 50).

## Old Gloam's Gloam Bell

The encounter tables above do not include the Gloam Bell (core rules section 2.3). Compare `old_gloam` with it on and off, at the four-second Bell. p is the players alive at fight start: Toll Ring rings are 1 / 2 / 3 / 4 for p = 1 / 2 or 3 / 4 or 5 / 6; each Clapper Swing hits ceil(p/2) heroes; each toll spawns 1, 2, 4, 7, 8, 10 adds for p = 1 to 6, at most 4 + 4p alive, and those adds have +0 / 0 / 150 / 300 / 350 / 400% HP; adds reach their attention threshold floor((p − 1) / 2) Bells sooner than at 1 player.

| Setting | Runs |
|---|---|
| Party | Solo for each class; 4 players in the ten mixed windows above; p = 1 through 6 for the scaling table |
| Fathom | 0 and 1 |
| Bots | `batch` and `asap` |
| Gloam Bell | off; on with `min_warning_bells` 0.5; on with 0 |
| Fights | 50 per cell, 300 s cap, same seeds for on and off |

**Measure:** win rate, fight length (median and 90th percentile, won fights), HP lost, Downs, Staggers, monster intents resolved per minute (15 off and 16.875 per monster on), the share of hero damage taken from intents resolved on a Gloam toll, Toll Ring ring count, heroes hit per Clapper Swing, adds surfaced per toll, and how many Bells sooner adds reach their attention threshold.

**Expected from the timing alone:** each monster lands about 12.5% more hits (16.875 a minute against 15), so monster damage rises by about the same share; with the floor off the rise is up to 37.5%. A 115 s solo fight has 11 tolls and an 80 s four-player fight 8.

**Targets:** with the Gloam Bell on, the `batch` bot's win rate drops by no more than 10 points solo and stays at 85% or more with 4 players at Fathom 0; fights lengthen by under 10%, and solo HP lost rises by no more than 5. The `asap` bot should lose more than `batch` does, since the irregular turns reward reading the bell heart. If the drop is bigger, lower boss damage or the add budget, not the period.

## Utility card value per play

50 solo fights per class, seed 61, from `tools/balance/card_credit.py`.

| Card | Value per play | Status |
|---|---|---|
| Spore Bloom | 2.47 damage | useful |
| Let It In | 2.25 heal | useful |
| Early Bell | Bell pulled forward on 86% of plays, 1.32 s per play | useful |
| Flocking | 2.73 Bump damage avoided | useful |
| Banked Coals | 1 less on a hit that is not the holder's; a hero within 1 hex takes that 1 and the Stoker takes it | ally guard |
| Keen Eye | +0.60 damage | useful |
| Change Ringing | 7.82 s cooldown refunded | useful |

Banked Coals is the ally-guard rite: 1 less from each hit that is not the holder's, and a hero within 1 hex takes that 1 while the Stoker takes it. Its row is that rule.

## Open issues

1. **Above the 80% ceiling at Fathom 1:** Bellringer, Kitchen Witch, Lockkeeper, Stoker and Half-Drowned at 100%, Affineur 94%, Scrap Shepherd and Underwriter 90%.
2. **Pacing gap under 10 points** for 7 of 10 classes; negative for Affineur and Scrap Shepherd.
3. **Lockkeeper clear time** (97 s solo F0) is outside the 55-65 s goal.
4. **Cards/s** is far below 0.7-0.9 for every class.

## Dice bags

Model and sim: `tools/balance/dice/` (see its README). Charts: `docs/balance/bag_hoarding.png`, `docs/balance/bag_reload_sinks.png`.

### Price and budget

Bag price = sum over its dice of the weighted mean face price, plus a Doubles/Jackpot term for each bag with more than one die. The real price is the sim's exact Doubles pricing (pair and triple odds), which the example dice table below uses. 7.2·Σ_{pips v≥3}(w_v/Σw)² is a quick estimate of that term, accurate to about ±0.2; e.g. the plain d6 comes out at 4.78 against 4.83. Weights are whole numbers per face.

| Face | Pips 1 | 2 | 3 | 4 | 5 | 6 | Essence | Motion | Ward | Star | Blank | Crack |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Price | 1.2 | 2.2 | 3.4 | 4.7 | 5.7 | 6.7 | 1.9 | 1.0 | 0.5 | 7.8 | 0 | −1.5 |

- Per-bag budget: 6.0. A bag is legal when its price is at most 6.0.
- 1-die bags get the same 6.0 budget, with no 4.83 cap, so a 1-die bag can hold a strong special die up to about 1.4 pips ahead of a plain d6. This is intended. "Tuned dice are never strictly better" compares dice at the same price, and it doesn't apply across bag sizes. A 1-die bag pays for its special die by not feeding sinks and by reloading at ×1.0.
- Baseline die: plain d6 [1,2,3,4,5,6], price 4.83.

### Rules

- A Jackpot cooldown reset happens at most once per Bell per bag.
- Each bag after the first makes card cooldowns 10% slower, additive.
- Reload multipliers: 1.0, 0.93 and 0.85 for 1, 2 and 3 dice.
- A sink card pays its base 3 plus 0.5× the summed face value. Target sink share: about 1 in 8 cards.

### Example dice

Prices are the real prices from the sim's exact Doubles pricing.

| Die | Weights | Price | Status |
|---|---|---|---|
| [1,2,3,4,5,6] | [1,1,1,1,1,1] | 4.83 | baseline |
| [1,2,3,4,5,6] | [2,1,1,1,1,1] | 4.22 | legal |
| [1,2,3,4,5,6] | [2,2,1,1,1,1] | 3.90 | legal |
| [1,1,2,4,5,6] | flat | 4.26 | legal |
| [2,3,4,5,6,6] | flat | 6.35 | over budget |
| [1,2,3,4,5,6] | [1,1,1,1,1,2] | 5.45 | over baseline, under budget |
| [3,4] | [2,4] | 8.16 | illegal |
| [1,6] | [1,1] | 5.75 | over baseline, under budget |
| [3,5] | [3,1] | 8.29 | illegal |
| [4,5,6] (1-die special) | [1,3,3] | 5.98 | legal |
| [1,2,3,E] (plain, three to a bag) | [2,2,1,1] | 2.04 | plain |
| [1,1,2,2,3,E] (plain, three to a bag) | flat | 2.04 | plain |

"Over baseline" means the die costs more than the plain d6 (4.83); "over budget" means it costs more than 6.0.

### Current results

- With Doubles priced, no die priced at or below 4.83 beats the plain d6 by more than 0.27 pips in any class.
- At a 10% penalty per extra bag, 6 bags reach 0.96 and 8 bags 0.87 of the best DPS; the best is 4 bags.
- A plain 3-dice bag matches a 1-die special only at about 0.8 dice/s spent, and is 4-10% behind at 0.1-0.4 dice/s.
- With sinks at 1 in 8, a partly spent bag stays locked for a median of 1.5 s and a p90 of about 4.8 s.

Model limits: Doubles are only priced, not simulated, and Answer refunds, combos and the Bell are not modelled.
