# Balance (current state)

Numbers come from the Godot `sim_runner` (pinned Godot 4.8-stable) with the `--bot batch|keep1|asap` option. Batch is the default and follows the section 16.3 play rule. Two runs are reported:

- **main efa2f83 (PR 14 merged: PR 9 numbers, Volley, bot modes, per-card stats).** Only the Stoker exists in core. 1000 solo and 300 four-player fights per bot mode, seeds 101 and 104.
- **core/classes-v1 ee2975a (PR 15, open, branch run, partial).** Adds the other nine classes, several of them stubbed: Kitchen Witch recipes, Lamplighter Lamp Network, Notary Fine Print, Bellringer Resonance, Scrap Shepherd Flock, Underwriter Bad Debt, Half-Drowned Corruption, several Rite statuses and Early Bell / Whistle have no effect yet. Only the classes and modes listed below finished before this page was written; the rest were still running.

The 4-player runs use four copies of one class (`--classes x,x,x,x`), so they do not represent mixed parties.

## Targets (core rules 16.8)

Solo clear 56-65 s (target 60 s); 4 players about 81 s (target 70-95 s); HP lost per solo fight 15-25 (estimate about 16, Stoker up to 30); bot 0.7-0.9 cards per second per hero; class own DPS within +-15% of goal; a planned batch with Volley beats firing everything as soon as ready (asap) by about 11-13%.

Class goals, solo / 4p own DPS: Kitchen Witch 1.9 / 1.5, Lamplighter 1.85 / 1.8, Lockkeeper 1.9 / 1.9, Notary 1.7 / 1.9, Bellringer 1.65 / 1.4, Stoker 1.9 / 2.1, Affineur 1.75 / 1.7, Scrap Shepherd 1.9 / 1.9, Underwriter 1.65 / 1.3, Half-Drowned 1.85 / 2.1.

## Current numbers, batch bot

| Run | Class | Players | Own DPS mean (p10-p90) | Goal | Result | Clear time, wins (p10-p90) | HP lost per hero | Cards/s | Win rate |
|---|---|---|---|---|---|---|---|---|---|
| main | Stoker | 1 | 1.25 (1.03-1.49) | 1.9 | LOW -34% | 58.6 s (51-68) | 1.3 | 0.43 | 99% |
| main | Stoker x4 | 4 | 1.12 (0.83-1.42) | 2.1 | LOW -47% | 106.4 s (96-121) | 15.5 | 0.37 | 98% |
| PR 15 branch | Kitchen Witch | 1 | 1.22 (0.96-1.52) | 1.9 | LOW -36% | 60.1 s (50-71) | 5.0 | 0.46 | 100% |
| PR 15 branch | Lamplighter | 1 | 0.86 (0.67-1.07) | 1.85 | LOW -54% | 68.9 s (56-80) | 7.0 | 0.45 | 95% |
| PR 15 branch | Bellringer | 1 | 1.29 (1.03-1.58) | 1.65 | LOW -22% | 58.4 s (51-67) | 1.0 | 0.73 | 100% |
| PR 15 branch | Affineur | 1 | 1.24 (1.06-1.41) | 1.75 | LOW -29% | 57.7 s (52-64) | 1.2 | 0.58 | 100% |
| PR 15 branch | Bellringer x4 | 4 | 1.28 (0.98-1.59) | 1.4 | pass -9% | 99.7 s (96-105) | 1.7 | 0.67 | 100% |
| PR 15 branch | Affineur x4 | 4 | 1.01 (0.55-1.30) | 1.7 | LOW -41% | 102.8 s (96-110) | 2.3 | 0.46 | 100% |

Lockkeeper, Notary, Scrap Shepherd, Underwriter and Half-Drowned, and most 4-player runs of the branch, are not finished yet.

## Bot modes (own DPS, cards/s, solo unless marked)

| Class | batch DPS | keep1 DPS | asap DPS | batch vs asap | cards/s batch / keep1 / asap |
|---|---|---|---|---|---|
| Stoker (main, solo) | 1.25 | 1.11 | 1.13 | +9.9% | 0.43 / 0.40 / 0.43 |
| Stoker (main, 4p) | 1.12 | 0.96 | 0.98 | +14.6% | 0.37 / 0.34 / 0.36 |
| Kitchen Witch (solo) | 1.22 | 1.22 | 1.45 | -16.1% | 0.46 / 0.48 / 0.58 |
| Bellringer (solo) | 1.29 | 1.34 | 1.41 | -8.5% | 0.73 / 0.67 / 0.87 |
| Affineur (solo) | 1.24 | 1.17 | 1.33 | -7.0% | 0.58 / 0.54 / 0.62 |
| Bellringer (4p) | 1.28 | 1.32 | 1.41 | -9.4% | 0.67 / 0.61 / 0.80 |
| Affineur (4p) | 1.01 | 0.87 | 0.98 | +3.1% | 0.46 / 0.40 / 0.47 |

Batch beats asap only for the Stoker. For the stubbed classes firing as soon as ready is better, so the 11-13% Volley claim is not confirmed.

## Cards (batch bot, solo, plays and damage per fight)

- Stoker: Shovel 11.2 plays / 44 damage, half of all Stoker damage (dominant keepsake). Construct 1.2 / 1.5 and Brass Hound 1.1 / 2.6 are weak; Lunge 1.2 / 3.6.
- Affineur: Aged Rind 6.3 plays / 0 damage (support, fine), Roll Out a Wheel 2.8 / 0 (landing damage not implemented in the stub).
- Bellringer: Early Bell 8.4 plays / 0 damage (no effect implemented: a dead card in the sim and a slot cost for the bot).
- Kitchen Witch: Simmer 5.3 / 0 (heal only, keepsake), Three-Course Supper 2.6 / 15.1.
- Lamplighter: Light a Lamp 5.8 / 0 and Pilot Flame 5.1 / 0 (lamps and marker only), leaving the class with little damage (DPS 0.86).

## Open issues

1. Solo HP lost is 1-7 against the 15-25 target (Stoker 1.3). Either monster hit rates or damage in core are far too low, or heroes dodge nearly everything. Suggested check: count intents that land; if the dodge rate is the cause, lower bot dodge success, otherwise raise Spawnling damage from 3 to 4 and Citizen from 5 to 6.
2. DPS is 22-54% below goal for every finished class, yet solo clears take 57-69 s, near the 60 s target, because the encounter surfaces over 12 Bells. The 4-player clears take 97-106 s against 70-95 s. Suggested: raise placeholder Jab, Lunge and Heavy Swing base damage by 1, or judge DPS on a fixed-length damage window.
3. Cards per second is 0.43-0.58 for most classes (Bellringer 0.73), below 0.7-0.9. Hand slots sit idle for long stretches (Stoker about 140 s of slot idle per fight). Suggested: cut the cooldowns of Jab and Lunge by 1 s, or lower the batch hold threshold from 3 ready cards to 2.
4. Batch is worse than asap for the stubbed classes, and Volley bonus damage is small (Stoker 2.5 per solo fight).

No crash was seen. A few fights ended as timeouts (300 s cap): Stoker keep1 3 and asap 4 of 1000, Affineur keep1 16 and asap 8 of 1000.

## Charts

[dps_vs_goal.png](balance/dps_vs_goal.png), [policy_comparison.png](balance/policy_comparison.png), [ttk_distribution.png](balance/ttk_distribution.png).

## How to rerun

    godot --headless --import --path .
    godot --headless --path . -s tools/sim_runner.gd -- --fights 1000 --seed 101 --players 1 --classes stoker --bot batch --out out.json

Use only the pinned Godot 4.8-stable. Runs are deterministic for a given seed and commit. `tools/balance/sr_report.py` runs the default bot for every class in `data/classes/` and writes the charts; the other bot modes are run with `--bot` directly. `tools/balance/legacy/` holds an old Python Monte Carlo that is not maintained.
