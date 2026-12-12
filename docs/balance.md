# Balance (current state)

Numbers come from the Godot `sim_runner` on main **d8fc3bf** (PR 20: real effects for the 13 stubbed signature cards, Spawnling damage 3 to 4, Drowned Citizen 5 to 6), pinned Godot 4.8-stable, Fathom 0. Fight counts: solo 500 per class per bot mode (batch, keep1, asap), seed 101; 4 players 200 per class for batch and asap, seed 104. The 4-player runs use four copies of one class (`--classes x,x,x,x`), so they do not represent mixed parties. DPS is credited own damage divided by fight seconds. "Clear time" is the mean over won fights.

Jab, Lunge, Shovel, 4-player HP scaling and the batch threshold are on hold until the rest of PR 16's Dread, Guards and drawbacks land, so the suggestions below do not touch them.

## Targets (core rules 16.8)

Solo clear about 60 s (55-65 s); 4 players about 81 s (70-95 s); HP lost per solo fight 15-25 (Stoker up to 30); bot 0.7-0.9 cards per second per hero; class own DPS within +-15% of goal; a planned batch beats firing everything as soon as ready (asap) by 11-13%. Goals, solo / 4p own DPS: Kitchen Witch 1.9 / 1.5, Lamplighter 1.85 / 1.8, Lockkeeper 1.9 / 1.9, Notary 1.7 / 1.9, Bellringer 1.65 / 1.4, Stoker 1.9 / 2.1, Affineur 1.75 / 1.7, Scrap Shepherd 1.9 / 1.9, Underwriter 1.65 / 1.3, Half-Drowned 1.85 / 2.1.

## Per-class table

| Class | Cards/s solo batch / keep1 / asap | Solo batch DPS (goal) | Result | Solo clear s | Solo HP lost | 4p batch DPS (goal) | Result | 4p clear s |
|---|---|---|---|---|---|---|---|---|
| Kitchen Witch | 0.45 / 0.49 / 0.58 | 1.20 (1.9) | fail -37% | 63.0 | 2.5 | 1.22 (1.5) | fail -18% | 102.1 |
| Lamplighter | 0.46 / 0.46 / 0.56 | 1.04 (1.85) | fail -44% | 61.6 | 8.9 | 0.94 (1.8) | fail -48% | 109.2 |
| Lockkeeper | 0.37 / 0.40 / 0.45 | 0.77 (1.9) | fail -60% | 72.8 | 6.8 | 0.80 (1.9) | fail -58% | 121.9 |
| Notary of the Deep | 0.45 / 0.55 / 0.66 | 0.86 (1.7) | fail -49% | 68.8 | 4.8 | 0.78 (1.9) | fail -59% | 114.5 |
| Bellringer | 0.72 / 0.68 / 0.86 | 1.29 (1.65) | fail -22% | 55.6 | 0.8 | 1.36 (1.4) | pass -3% | 89.4 |
| Stoker | 0.42 / 0.39 / 0.42 | 1.19 (1.9) | fail -37% | 59.0 | 1.5 | 1.11 (2.1) | fail -47% | 106.8 |
| Affineur | 0.58 / 0.55 / 0.62 | 1.25 (1.75) | fail -28% | 57.3 | 1.3 | 1.04 (1.7) | fail -39% | 101.4 |
| Scrap Shepherd | 0.32 / 0.38 / 0.44 | 0.64 (1.9) | fail -66% | 75.4 | 8.9 | 0.47 (1.9) | fail -75% | 133.2 |
| Underwriter | 0.59 / 0.54 / 0.64 | 0.79 (1.65) | fail -52% | 68.9 | 13.3 | 0.62 (1.3) | fail -53% | 121.1 |
| The Half-Drowned | 0.37 / 0.40 / 0.50 | 0.79 (1.85) | fail -57% | 60.1 | 21.7 | 0.62 (2.1) | fail -70% | 116.4 |

Batch win rates: solo 90-100% (Scrap Shepherd 90%, Half-Drowned 92%). 4 players: Half-Drowned 30%, Underwriter 69%, Scrap Shepherd 82%, the others 96-100%.

## Change against the previous run (main 55bc246, batch bot)

| Class | Solo DPS before -> now | Solo clear s | Solo HP lost | 4p DPS before -> now | 4p clear s | Volley gain solo (4p) before -> now |
|---|---|---|---|---|---|---|
| Kitchen Witch | 1.24 -> 1.20 | 63.2 -> 63.0 | 2.5 -> 2.5 | 1.24 -> 1.22 | 102.5 -> 102.1 | -18.1% (-11.9%) -> -19.6% (-12.3%) |
| Lamplighter | 0.86 -> 1.04 | 68.4 -> 61.6 | 7.0 -> 8.9 | 0.75 -> 0.94 | 119.4 -> 109.2 | -20.3% (-10.6%) -> -15.6% (-6.8%) |
| Lockkeeper | 0.84 -> 0.77 | 70.6 -> 72.8 | 5.6 -> 6.8 | 0.83 -> 0.80 | 118.0 -> 121.9 | -7.2% (+5.5%) -> -9.8% (+7.6%) |
| Notary of the Deep | 0.87 -> 0.86 | 70.0 -> 68.8 | 4.7 -> 4.8 | 0.82 -> 0.78 | 113.4 -> 114.5 | -11.2% (-6.2%) -> -16.3% (-12.9%) |
| Bellringer | 1.30 -> 1.29 | 58.7 -> 55.6 | 0.9 -> 0.8 | 1.28 -> 1.36 | 99.6 -> 89.4 | -8.5% (-9.4%) -> -7.7% (-10.1%) |
| Stoker | 1.24 -> 1.19 | 58.6 -> 59.0 | 1.3 -> 1.5 | 1.12 -> 1.11 | 107.6 -> 106.8 | +11.4% (+14.0%) -> +9.4% (+13.7%) |
| Affineur | 1.23 -> 1.25 | 57.9 -> 57.3 | 1.2 -> 1.3 | 1.03 -> 1.04 | 102.5 -> 101.4 | -7.2% (+6.1%) -> -6.5% (+8.3%) |
| Scrap Shepherd | 0.85 -> 0.64 | 69.0 -> 75.4 | 6.8 -> 8.9 | 0.64 -> 0.47 | 124.4 -> 133.2 | -7.3% (-3.8%) -> -21.6% (-24.0%) |
| Underwriter | 0.62 -> 0.79 | 74.8 -> 68.9 | 11.7 -> 13.3 | 0.51 -> 0.62 | 128.5 -> 121.1 | -20.3% (-25.6%) -> -7.2% (-15.1%) |
| The Half-Drowned | 0.84 -> 0.79 | 67.1 -> 60.1 | 10.1 -> 21.7 | 0.81 -> 0.62 | 110.6 -> 116.4 | -19.6% (-18.5%) -> -30.2% (-24.5%) |

Volley gain is batch DPS relative to asap DPS. Only the Stoker is near the expected +11-13%; Affineur and Lockkeeper gain a little at 4 players; everyone else does worse with batch.

## The 13 previously effectless cards (batch bot, solo, plays / damage credited to the card per fight)

| Card | Before | Now | Reading |
|---|---|---|---|
| Roll Out a Wheel | 2.9 / 0 | 3.13 / 3.22 | works (landing damage) |
| High Water | 6.4 / 0 | 1.08 / 3.2 | works (drowning), played far less |
| Whistle | 12.9 / 0 | 1.70 / 1.78 | works (Bump damage), played far less |
| Double or Nothing | 10.0 / 0 | 4.28 / 5.13 | works |
| Adjust the Odds | 10.0 / 0 | 9.91 / 0.05 | almost no damage credited |
| Spore Bloom | 4.9 / 0 | 4.02 / 0.06 | almost no damage credited |
| Light a Lamp | 5.8 / 0 | 5.01 / 0 | no direct damage; Exposed bonus may be credited elsewhere |
| Pilot Flame | 5.1 / 0 | 4.24 / 0 | Pressure damage may be credited elsewhere |
| Early Bell | 8.4 / 0 | 7.36 / 0 | tempo card, deals no damage by design |
| Amend the Clause | 9.8 / 0 | 9.48 / 0 | redirect damage not credited to the card |
| Binding Contract | 4.6 / 0 | 4.49 / 0 | shared damage not credited to the card |
| Rusted Lock Gate | 4.6 / 0 | 4.77 / 0 | Bump damage not credited to the card |
| Let It In | 6.2 / 0 | 5.02 / 0 | buff, deals no damage by design |
| Flocking | 5.9 / 0 | 0.01 / 0 | still 0 effect and now almost never played |

Cards with 0 credited damage are not necessarily effectless: the per-card stats only count damage the card deals itself.

## Dominant cards (batch bot, solo)

- Stoker Shovel (keepsake): 11.1 plays, 42.9 damage, about 60% of the Stoker's damage.
- Bellringer Toll: 8.5 plays, 35.4 damage.
- Underwriter Jab (generic filler): 10.5 plays, 30.9 damage, its main damage source.
- Affineur Bowl: 6.0 plays, 25.1 damage.

## Timeouts and crashes

No crash and no error in any run log. Across all 19000 fights: 45 timeouts (300 s cap) and 1019 losses, up from 23 timeouts and 505 losses before. Timeouts are mostly Affineur keep1 (14 of 500) and asap (7 of 500).

## Open issues

1. Half-Drowned loses 70% of 4-player fights (win rate 30%) and loses 21.7 HP solo, above the 15-25 band's middle but with a 92% solo win rate. Her Corruption takes hold at 10 and she then hits anyone, including allies. Suggested: raise the take-hold threshold from 10 to 12, or make the take-hold intent skip allies.
2. Scrap Shepherd is the weakest class: solo DPS 0.64 (-66%), 4-player DPS 0.47 (-75%), cards/s 0.32. Flocking is played 0.01 times per fight. Suggested: let Flocking trigger with 2 lambs instead of 3 adjacent lambs, and give Whistle 1 damage on each lamb Bump.
3. Solo HP lost is still below 15 for 8 of 10 classes (0.8-13.3) even after Spawnling 4 and Citizen 6. Suggested: raise Lamprey intent damage by 1 and Choir Singer by 1, or check whether heroes dodge nearly every intent.
4. Batch loses to asap at Fathom 0 for 9 of 10 classes. Check Fathom 1 before changing the batch rule (on hold).

## Charts

[dps_vs_goal.png](balance/dps_vs_goal.png), [policy_comparison.png](balance/policy_comparison.png), [ttk_distribution.png](balance/ttk_distribution.png).

## How to rerun

    godot --headless --import --path .
    godot --headless --path . -s tools/sim_runner.gd -- --fights 500 --seed 101 --players 1 --classes stoker --bot batch --out out.json
    godot --headless --path . -s tools/sim_runner.gd -- --fights 200 --seed 104 --players 4 --classes stoker,stoker,stoker,stoker --bot batch --out out4.json

Import the project once before running sim_runner in a fresh checkout. Use only the pinned Godot 4.8-stable. Runs are deterministic for a given seed and commit. `tools/balance/legacy/` holds an old Python Monte Carlo that is not maintained.
