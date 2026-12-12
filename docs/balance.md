# Balance (current state)

Numbers come from the Monte Carlo in [tools/balance](../tools/balance/). Targets are core rules section 16.8. **Card-model results are provisional**: the sim models the "2 core + 1 draw slot, refilled on the Bell" rule (PR 4), not the newer deck rules, and not the per-slot cooldown rule. Re-run when the card rules are final.

## Targets

- Class DPS (own, mean) within +-15% of the goal, solo and 4 players. Solo standard encounter (82 HP) clears in about 60 s (48-103 s allowed by the goals); 4 players (about 296 HP) clear in 70-95 s.
- Solo hero takes under 25 HP in a fight. Act-now versus wait is a real choice: no single bot policy wins everywhere.

## Current numbers

Capacity DPS = HP removed per second in a 40 s window against an over-supplied encounter (4x the standard threat budget, solo and 4p), heroes cannot die. This isolates class strength, because the standard encounter drips monsters in over Bells 1-10 and caps any class at about 2.0 DPS and a clear time of about 38-40 s. Mean (p10-p90) over 10000 solo fights per class and 30000 four-player fights (random distinct parties, about 12000 samples per class).

| Class | Solo goal | Solo DPS | Solo | 4p goal | 4p own DPS | 4p | Solo clear time, standard encounter | HP lost solo |
|---|---|---|---|---|---|---|---|---|
| Kitchen Witch | 0.9 | 1.86 (1.68-2.05) | HIGH | 0.6 | 1.98 (1.73-2.25) | HIGH | 40 s (37-43) | 5.7 |
| Lamplighter | 1.3 | 1.79 (1.55-2.02) | HIGH | 1.2 | 1.92 (1.68-2.17) | HIGH | 42 s (38-47) | 4.0 |
| Lockkeeper | 1.2 | 2.61 (2.38-2.85) | HIGH | 1.0 | 2.85 (2.60-3.08) | HIGH | 42 s (38-46) | 4.3 |
| Notary | 1.0 | 2.08 (1.85-2.30) | HIGH | 0.9 | 2.07 (1.80-2.33) | HIGH | 39 s (36-41) | 3.8 |
| Bellringer | 0.9 | 1.40 (1.25-1.55) | HIGH | 0.6 | 1.57 (1.40-1.73) | HIGH | 50 s (44-54) | 2.9 |
| Stoker | 1.6 | 3.27 (2.88-3.65) | HIGH | 1.4 | 3.68 (3.23-4.15) | HIGH | 39 s (36-43) | 9.1 |
| Affineur | 1.3 | 1.70 (1.57-1.80) | HIGH | 1.0 | 1.81 (1.62-2.00) | HIGH | 41 s (38-44) | 3.7 |
| Scrap Shepherd | 1.4 | 1.57 (1.43-1.75) | pass | 1.1 | 1.60 (1.43-1.77) | HIGH | 47 s (41-53) | 3.0 |
| Underwriter | 0.8 | 1.67 (1.45-1.93) | HIGH | 0.5 | 1.70 (1.48-1.93) | HIGH | 42 s (38-46) | 4.8 |
| Half-Drowned | 1.7 | 2.10 (1.93-2.27) | HIGH | 1.5 | 2.22 (2.00-2.42) | HIGH | 38 s (36-40) | 2.7 |

Four-player fight (standard encounter, random parties): clear time 43 s (p10 40, p90 48), win rate 100%.

Charts: [dps_vs_goal.png](balance/dps_vs_goal.png), [policy_comparison.png](balance/policy_comparison.png), [ttk_distribution.png](balance/ttk_distribution.png).

## Bot policies (solo capacity DPS, HP lost per solo fight in normal mode)

G = fire everything as soon as ready. H = hold Satchel dice and Rites until a telegraph threatens. B = batch: wait for good sockets, up to 8 s.

| Class | DPS G | DPS H | DPS B | HP lost G | HP lost H | HP lost B |
|---|---|---|---|---|---|---|
| Kitchen Witch | 1.87 | 1.85 | 1.68 | 5.8 | 5.2 | 7.8 |
| Lamplighter | 1.80 | 1.75 | 1.25 | 3.9 | 4.0 | 8.9 |
| Lockkeeper | 2.61 | 2.63 | 2.37 | 4.3 | 4.3 | 8.1 |
| Notary | 2.09 | 2.06 | 1.50 | 3.8 | 3.8 | 8.1 |
| Bellringer | 1.41 | 1.37 | 1.32 | 2.9 | 3.4 | 5.6 |
| Stoker | 3.28 | 3.24 | 2.65 | 9.1 | 9.3 | 16.6 |
| Affineur | 1.70 | 1.72 | 1.55 | 3.8 | 5.0 | 7.2 |
| Scrap Shepherd | 1.58 | 1.58 | 1.08 | 3.0 | 3.1 | 7.8 |
| Underwriter | 1.67 | 1.74 | 1.69 | 4.6 | 4.1 | 6.8 |
| Half-Drowned | 2.11 | 2.04 | 1.77 | 2.7 | 2.7 | 5.1 |

## Card model variants (solo capacity DPS, provisional)

| Variant | Kitchen Witch | Lamplighter | Lockkeeper | Notary | Bellringer | Stoker | Affineur | Scrap Shepherd | Underwriter | Half-Drowned |
|---|---|---|---|---|---|---|---|---|---|---|
| fixed 2 cores, no draws | 1.78 | 1.30 | 2.23 | 1.73 | 1.36 | 3.13 | 1.38 | 1.47 | 1.51 | 1.78 |
| bell refill, 2 core + 1 draw (PR 4) | 1.86 | 1.80 | 2.61 | 2.09 | 1.40 | 3.29 | 1.70 | 1.57 | 1.67 | 2.10 |
| auto refill, 2 core + 1 draw | 1.84 | 1.84 | 2.60 | 2.03 | 1.41 | 3.25 | 1.69 | 1.45 | 1.66 | 2.09 |
| auto refill, 1 core + 2 draws | 1.84 | 1.86 | 2.62 | 1.74 | 1.42 | 3.25 | 1.70 | 1.45 | 1.61 | 1.89 |
| auto refill, 0 core + 3 draws | 1.88 | 1.78 | 2.17 | 1.77 | 1.59 | 3.01 | 1.80 | 1.63 | 1.72 | 1.91 |

## Assumptions

- Abstract board, no hex geometry. A monster must reach contact (per-type chance per Bell: Spawnling 0.9, Lamprey 0.9, Citizen 0.6, Choir 0.7, Abbess 0.6) before it declares; adjacent-only cards need a monster in contact with that hero; area cards hit up to 3 (adjacent) / 4 (radius 2) / 6 (radius 3) monsters.
- Monsters target the lowest-HP hero among 2 random heroes, at most 3 live intents per hero. Marked intents also cover each other hero with probability 0.3 (flower 0.5).
- Dodging: 1 s before an intent resolves a hero taps Ward faces, then Steps (1.5 s cooldown) and/or taps Motion; success per intent is the monster's dodge chance (Spawnling 0.85, Citizen 0.70, Lamprey 0.60, Choir 0.80, Abbess 0.90, Snap x0.6). The Stoker does not dodge above 50% HP.
- No friendly fire from heroes (bots avoid it) except the Half-Drowned hold (25% to hit an ally). Summons, lamps, wheels, cauldrons and gates are never killed by monsters; lambs die at 10% per Bell.
- Notary uses Amend the Clause + Quill Flick as Arts core (Quill Flick is not a keepsake in the doc but better than Jab).
- Pips socket auto-fill takes the highest Pips including Stars as 4; Kitchen Witch, Notary and Half-Drowned keep one Star in reserve.
- Revive 85% within 6 s, bleed-out 3 Bells, solo Last Breath. Crack Backlash +1 s and 1 damage.
- Pause has no effect (frozen clock). Fathom 0, no Omens or Easings.
- Combos use the elements.md effects in simplified form; Iron Gall/Sepia Bloom/Shadowplay are redirects.
- Support goals (Exposed, Corroded, healing, Rind, Stars given) are tracked in results.json but not pass/fail.

## Open issues

1. Every class is above its DPS goal (capacity), and every class clears the solo fight in 38-50 s, below the 60 s target. Cause: placeholder cards plus Pips sockets. Jab (2 + about 2.5 pips per 3 s) alone gives about 1.5 DPS, and Construct and Brass Hound add 0.6-0.9 more; the damage budget in 16.3 (0.8 per second of cooldown before sockets) leaves out the Pips.
2. Act now versus wait is trivial in this model: policy G is best or tied for every class; B loses 10-40% DPS and takes about twice the damage; H is within noise of G. The Step dodge is almost free, so reactive holding buys nothing, and heroes lose only 3-9 HP per solo fight.
3. Lockkeeper's Open the Sluice is almost never played: every sample monster except the Drowned Citizen is Canal-born, so pushes into the canal do nothing. Affineur's Roll Out a Wheel is never played because the model never destroys wheels (model artifact).
4. Stoker's keepsake Shovel is played about 13 times per fight, the most of any card; the Stoker is the highest-DPS class by a wide margin.
5. Cards that need rare faces or a specific board (Three-Course Supper, Countersigned, Amend the Clause, Binding Contract) are played under 0.6 times per fight. Half-Drowned Grasp of the Deep (0.7 plays) loses to the Jab placeholder on damage per second.
6. The standard encounter caps every class: monsters surface over 40 s, so DPS measured over the fight cannot discriminate classes.

## How to rerun

    pip install numpy matplotlib
    python3 tools/balance/run_balance.py            # about 5 min on 8 cores; --quick for a 10% run
    python3 tools/balance/make_doc.py               # prints the tables used above

Deterministic for a given --seed. Fights run at 30 ticks per second; the sim is event driven.

**Cross-check against the Godot sim_runner** once the combat core exists: run the same classes through godot --headless -s tools/sim_runner.gd -- --fights N --seed S --out f.json, compare mean clear time and per-hero damage per class with results.json (solo_enc and p4_enc), and treat a gap above 15% as a model bug in one of the two.

