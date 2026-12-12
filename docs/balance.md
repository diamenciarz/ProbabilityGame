# Balance (current state)

**Run type: sim_runner on main a2ca178, "core before PR 9 numbers".** This is a smoke baseline. The core rules layer is on main, but it does not yet hold PR 9's numbers or the Volley rule, and only the Stoker exists as a class. Final figures wait for the follow-up core PR (branch `core/balance-volley`). Numbers below are not final and must not be used to tune classes.

## Targets (core rules 16.8, PR 9)

| Class | Solo own DPS | 4p own DPS | Pass |
|---|---|---|---|
| Kitchen Witch | 1.9 | 1.5 | mean within +-15% of goal |
| Lamplighter | 1.85 | 1.8 | |
| Lockkeeper | 1.9 | 1.9 | |
| Notary of the Deep | 1.7 | 1.9 | |
| Bellringer | 1.65 | 1.4 | |
| Stoker | 1.9 | 2.1 | |
| Affineur | 1.75 | 1.7 | |
| Scrap Shepherd | 1.9 | 1.9 | |
| Underwriter | 1.65 | 1.3 | |
| Half-Drowned | 1.85 | 2.1 | |

Fight targets: solo clear 55-65 s; 4 players clear 70-95 s; solo HP lost 15-25 (Stoker up to 30); bot plays 0.7-0.9 cards per second per hero; a planned batch with Volley beats firing everything as soon as it is ready by about 11-13%.

## Current numbers (sim_runner, main a2ca178, 300 solo and 150 four-player fights)

| Class | Players | Own DPS mean (p10-p90) | Goal | Result | Clear time mean (p10-p90) | HP lost per hero | Cards per s | Win rate |
|---|---|---|---|---|---|---|---|---|
| Stoker | 1 | 1.30 (0.98-1.67) | 1.9 | LOW (-32%) | 58.5 s (42.6-68.1) | 1.9 | 0.41 | 98% |
| Stoker x4 | 4 | 1.03 (0.55-1.56) | 2.1 | LOW (-51%) | 58.4 s (48.2-70.2) | 6.1 | 0.34 | 99% |

The other nine classes are not in core yet (sim_runner stops with "Cannot open file res://data/classes/<class>.tres"). The 4-player run uses four Stokers, so it says little about a real party.

What this baseline does and does not show:

- The bot plays 0.41 cards per second solo and 0.34 with four heroes, against the 0.7-0.9 target. It runs the older keep-1 rule (core/sim/bot_policy.gd), not the batch rule of section 16.3.
- The encounter in core is the pre-PR 9 one: 18 threat solo, 58 threat for 4 players, old monster damage. Clear times and HP lost therefore do not test the PR 9 estimates (56-65 s solo, about 81 s for 4 players, about 16 HP lost). The estimates agree with the goals as arithmetic (106 HP at 1.65-1.9 DPS gives 56-64 s; about 610 HP at 7.5 HP/s gives about 81 s), but no simulation has confirmed them yet.
- Solo HP lost is 1.9, far below the 15-25 target, as expected with the old monster damage.
- Dominant and dead keepsake or core cards cannot be judged: one class, and sim_runner reports no per-card plays or damage.

Charts: [dps_vs_goal.png](balance/dps_vs_goal.png), [ttk_distribution.png](balance/ttk_distribution.png).

## Needed for the final run

1. Core: PR 9 numbers in data/ (23 threat solo, threat multiplier 1.5 x N - 0.5, 8 + 3 x N monsters on the board, 35% present at Bell 0, surfacing over Bells 1-12, monster damage 3/6/5/4 and Abbess 9/5, Jab 1 damage at 3.5 s, Lunge 2 at 5 s, Heavy Swing 3 at 6 s, Shovel 2 at 5 s, Brass Hound 2 per Bell, Step 2.5 s, Stoker HP 32, Boiler counts HP lost only), the other nine classes, and the Volley rule (x1.25 on the 2nd and x1.75 on the 3rd and later card of one hero on the same target within 1.5 s).
2. Bot: the section 16.3 batch rule (Answers first, then openings, otherwise hold until 3 Arts or Calls are ready or a telegraph on the hero is 1.5 s from landing, then fire them together as a Volley on one shared target; Rites as soon as drawn unless already running). Add a sim_runner option such as `--bot keep1|batch|asap` so the three policies can be compared in one build.
3. sim_runner output: per hero, plays and damage per card id, Volley count and Volley bonus damage, Answer count, plus support credit (Exposed and Corroded bonus, Rind absorbed on allies, Stars given). Per-card output is what the dominant and dead card check needs.
4. Mixed parties: `--classes` already takes a list; once classes exist the 4-player runs should use random distinct parties.

## How to rerun

    # once per checkout: godot --headless --import --path .
    python3 tools/balance/sr_report.py --godot /home/box/tools/godot/Godot_v4.8-stable_linux.x86_64 --label "<branch and commit>"

This runs sim_runner for every class in data/classes/, writes tools/balance/sr_summary.json and the charts in docs/balance/, and prints the table values. Use only the pinned Godot 4.8-stable. Runs are deterministic for a given seed and commit; 300 solo plus 150 four-player fights take about 3 minutes.

`tools/balance/legacy/` holds an older Python Monte Carlo written for the pre-PR 6 card rules. It is not maintained and is not a source of figures.
