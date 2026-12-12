# Balance (current state)

Numbers come from the Godot `sim_runner` on main **55bc246** (PR 15 nine classes, PR 16 anti-spam rules, drawbacks and Moves, PR 18 Kitchen Witch), pinned Godot 4.8-stable, Fathom 0. Fight counts: solo 500 per class per bot mode (batch, keep1, asap), seed 101; 4 players 200 per class for batch and asap, seed 104. The 4-player runs use four copies of one class (`--classes x,x,x,x`), so they do not represent mixed parties. DPS is credited own damage divided by fight seconds. "Clear time" is the mean over won fights.

Several class mechanics are still stubs or approximations in core (see PR 15 notes): Lamplighter Lamp Network and Pilot Flame, Notary Binding Contract, Scrap Shepherd Flock and Whistle, Underwriter Bad Debt, Half-Drowned Corruption and Let It In, Lockkeeper High Water, Bellringer Early Bell. Cards that only work through those mechanics show 0 damage below.

## Targets (core rules 16.8)

Solo clear about 60 s (55-65 s); 4 players about 81 s (70-95 s); HP lost per solo fight 15-25 (Stoker up to 30); bot 0.7-0.9 cards per second per hero; class own DPS within +-15% of goal; a planned batch beats firing everything as soon as ready (asap) by 11-13%. Goals, solo / 4p own DPS: Kitchen Witch 1.9 / 1.5, Lamplighter 1.85 / 1.8, Lockkeeper 1.9 / 1.9, Notary 1.7 / 1.9, Bellringer 1.65 / 1.4, Stoker 1.9 / 2.1, Affineur 1.75 / 1.7, Scrap Shepherd 1.9 / 1.9, Underwriter 1.65 / 1.3, Half-Drowned 1.85 / 2.1.

## Per-class table

| Class | Cards/s solo batch / keep1 / asap | Solo batch DPS (goal) | Result | Solo clear s | Solo HP lost | 4p batch DPS (goal) | Result | 4p clear s |
|---|---|---|---|---|---|---|---|---|
| Kitchen Witch | 0.45 / 0.49 / 0.58 | 1.24 (1.9) | fail -35% | 63.2 | 2.5 | 1.24 (1.5) | fail -18% | 102.5 |
| Lamplighter | 0.45 / 0.47 / 0.57 | 0.86 (1.85) | fail -54% | 68.4 | 7.0 | 0.75 (1.8) | fail -58% | 119.4 |
| Lockkeeper | 0.50 / 0.53 / 0.55 | 0.84 (1.9) | fail -56% | 70.6 | 5.6 | 0.83 (1.9) | fail -57% | 118.0 |
| Notary of the Deep | 0.45 / 0.55 / 0.66 | 0.87 (1.7) | fail -49% | 70.0 | 4.7 | 0.82 (1.9) | fail -57% | 113.4 |
| Bellringer | 0.73 / 0.67 / 0.87 | 1.30 (1.65) | fail -21% | 58.7 | 0.9 | 1.28 (1.4) | pass -9% | 99.6 |
| Stoker | 0.43 / 0.39 / 0.42 | 1.24 (1.9) | fail -35% | 58.6 | 1.3 | 1.12 (2.1) | fail -47% | 107.6 |
| Affineur | 0.57 / 0.55 / 0.62 | 1.23 (1.75) | fail -30% | 57.9 | 1.2 | 1.03 (1.7) | fail -39% | 102.5 |
| Scrap Shepherd | 0.67 / 0.60 / 0.87 | 0.85 (1.9) | fail -55% | 69.0 | 6.8 | 0.64 (1.9) | fail -67% | 124.4 |
| Underwriter | 0.63 / 0.50 / 0.77 | 0.62 (1.65) | fail -62% | 74.8 | 11.7 | 0.51 (1.3) | fail -61% | 128.5 |
| The Half-Drowned | 0.43 / 0.43 / 0.56 | 0.84 (1.85) | fail -54% | 67.1 | 10.1 | 0.81 (2.1) | fail -61% | 110.6 |

Win rates with the batch bot are 95-100% solo, except Scrap Shepherd and Underwriter at 4 players (84%). Solo clear times of 58-75 s are near the 60 s target for the stronger classes; 4-player clears are 97-129 s, above the 70-95 s target. Solo HP lost is 0.9-11.7, below the 15-25 target for every class.

## Volley gain: batch vs asap (own DPS)

| Class | Solo | 4 players |
|---|---|---|
| Kitchen Witch | -18.1% | -11.9% |
| Lamplighter | -20.3% | -10.6% |
| Lockkeeper | -7.2% | +5.5% |
| Notary of the Deep | -11.2% | -6.2% |
| Bellringer | -8.5% | -9.4% |
| Stoker | +11.4% | +14.0% |
| Affineur | -7.2% | +6.1% |
| Scrap Shepherd | -7.3% | -3.8% |
| Underwriter | -20.3% | -25.6% |
| The Half-Drowned | -19.6% | -18.5% |

Only the Stoker shows the expected +11-13%; Affineur and Lockkeeper gain a little at 4 players. For the other classes asap beats batch, so the batch rule costs DPS at Fathom 0. The docs expect the anti-spam rules to punish asap at Fathom 1 and above; that was not run here.

## Cards (batch bot, solo, plays / damage per fight)

- **Dominant:** Stoker Shovel (keepsake) 11.1 / 44.0, about 60% of the Stoker's damage. Bellringer Toll 9.0 / 38.8. Underwriter Jab (generic filler) 10.1 / 30.7 is its main damage source.
- **Played often with 0 damage, effectless or stubbed:** Scrap Shepherd Whistle (keepsake, stub) 12.9; Notary Amend the Clause (keepsake) 9.8 (redirect damage not credited or not dealt); Underwriter Adjust the Odds 10.0 and Double or Nothing 10.0 (support or approximated); Bellringer Early Bell 8.4 (no effect implemented); Lockkeeper High Water 6.4 and Rusted Lock Gate 4.6; Lamplighter Light a Lamp (keepsake) 5.8 and Pilot Flame 5.1; Affineur Aged Rind 6.3 (support) and Roll Out a Wheel (keepsake) 2.9; Half-Drowned Let It In 6.2 and Spore Bloom 4.9; Scrap Shepherd Flocking 5.9.
- **Generic filler:** Jab, Lunge, Heavy Swing, Brace and Construct are in most decks. Jab is played 2.4-10.1 times per fight and does 8-31 damage.

## Kitchen Witch (PR 18)

Solo batch: 5.45 Simmer plays (heals), 4.75 Ladle Lob (11.4 damage), 3.13 Three-Course Supper (17.8 damage) per fight. Combos fired 0.55 per fight, fizzled 0.34 per fight (38% of combo attempts fizzle). Moves (Butter Glide) 17.5 per fight, skids 2.5 per fight, Jams 6.2 and faces spoiled 11.5 per fight. Solo asap: 0.38 combos and 16.5 Moves per fight. 4 players batch: 1.30 combos and 0.50 fizzles per hero per fight, 25.9 Moves per hero.

## Timeouts and crashes

No crash and no error in any run log. Across all 19000 fights: 23 timeouts (300 s cap), all in solo keep1 or asap runs of Stoker, Affineur and Lamplighter (2-4 each per 500), and 505 losses.

## Open issues

1. Solo HP lost is 0.9-11.7 against 15-25. Suggested: raise Spawnling intent damage from 3 to 4 and Drowned Citizen from 5 to 6, then recheck; also check whether heroes dodge nearly every intent.
2. Every class but 4-player Bellringer is 18-67% below its DPS goal, and 4-player clears take 97-129 s against 70-95 s. Suggested: raise Jab from 1 to 2 damage and Lunge from 2 to 3, and finish the stubbed class cards (Whistle, Early Bell, High Water, Flocking, Let It In, Pilot Flame) which do no damage.
3. Cards per second is 0.43-0.67 for most classes with batch, below 0.7-0.9. Suggested: lower the batch hold threshold from 3 ready cards to 2, or cut Jab and Lunge cooldowns by 1 s.
4. Batch loses to asap at Fathom 0 for 9 of 10 classes. Check Fathom 1 before changing the batch rule.

## Charts

[dps_vs_goal.png](balance/dps_vs_goal.png), [policy_comparison.png](balance/policy_comparison.png), [ttk_distribution.png](balance/ttk_distribution.png).

## How to rerun

    godot --headless --import --path .
    godot --headless --path . -s tools/sim_runner.gd -- --fights 500 --seed 101 --players 1 --classes stoker --bot batch --out out.json
    godot --headless --path . -s tools/sim_runner.gd -- --fights 200 --seed 104 --players 4 --classes stoker,stoker,stoker,stoker --bot batch --out out4.json

Use only the pinned Godot 4.8-stable. Runs are deterministic for a given seed and commit. `tools/balance/legacy/` holds an old Python Monte Carlo that is not maintained.
