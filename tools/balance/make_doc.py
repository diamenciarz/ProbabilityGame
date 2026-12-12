#!/usr/bin/env python3
"""Generate docs/balance.md numbers from tools/balance/out/results.json.  Usage: python3 tools/balance/make_doc.py"""
import json, os
here = os.path.dirname(os.path.abspath(__file__))
R = json.load(open(os.path.join(here, 'results.json')))
G = R['goals']; names = list(G)


def verdict(m, g):
    r = m / g
    return 'pass' if 0.85 <= r <= 1.15 else ('HIGH' if r > 1 else 'LOW')


rows = []
for c in names:
    s = R['solo_cap'][c]; e = R['solo_enc'][c]; n = R['solo_normal'][c]; p = R['p4_cap'][c]
    rows.append("| %s | %.1f | %.2f (%.2f-%.2f) | %s | %.1f | %.2f (%.2f-%.2f) | %s | %.0f s (%.0f-%.0f) | %.1f |" % (
        c, G[c][0], s['dps_mean'], s['dps_p10'], s['dps_p90'], verdict(s['dps_mean'], G[c][0]), G[c][1],
        p['dps_mean'], p['dps_p10'], p['dps_p90'], verdict(p['dps_mean'], G[c][1]), e['T_mean'], e['T_p10'], e['T_p90'], n['taken']))
pol = R['policy']
prow = []
for c in names:
    g, h, b = (pol[x]['solo'][c] for x in 'GHB')
    prow.append("| %s | %.2f | %.2f | %.2f | %.1f | %.1f | %.1f |" % (c, g['cap_dps'], h['cap_dps'], b['cap_dps'], g['taken'], h['taken'], b['taken']))
dm = R['draw_modes']
drow = ["| %s | %s |" % (k, ' | '.join('%.2f' % v[c] for c in names)) for k, v in dm.items()]
play = []
dead = []
for c in names:
    for k, v in R['plays'][c].items():
        pass
f4 = R['p4_enc']['_fight']
doc = """# Balance (current state)

Numbers come from the Monte Carlo in [tools/balance](../tools/balance/). Targets are core rules section 16.8. **Card-model results are provisional**: the sim models the "2 core + 1 draw slot, refilled on the Bell" rule (PR 4), not the newer deck rules, and not the per-slot cooldown rule. Re-run when the card rules are final.

## Targets

- Class DPS (own, mean) within +-15%% of the goal, solo and 4 players. Solo standard encounter (82 HP) clears in about 60 s (48-103 s allowed by the goals); 4 players (about 296 HP) clear in 70-95 s.
- Solo hero takes under 25 HP in a fight. Act-now versus wait is a real choice: no single bot policy wins everywhere.

## Current numbers

Capacity DPS = HP removed per second in a 40 s window against an over-supplied encounter (4x the standard threat budget, solo and 4p), heroes cannot die. This isolates class strength, because the standard encounter drips monsters in over Bells 1-10 and caps any class at about 2.0 DPS and a clear time of about 38-40 s. Mean (p10-p90) over %d solo fights per class and %d four-player fights (random distinct parties, about %d samples per class).

| Class | Solo goal | Solo DPS | Solo | 4p goal | 4p own DPS | 4p | Solo clear time, standard encounter | HP lost solo |
|---|---|---|---|---|---|---|---|---|
%s

Four-player fight (standard encounter, random parties): clear time %.0f s (p10 %.0f, p90 %.0f), win rate %.0f%%.

Charts: [dps_vs_goal.png](balance/dps_vs_goal.png), [policy_comparison.png](balance/policy_comparison.png), [ttk_distribution.png](balance/ttk_distribution.png).

## Bot policies (solo capacity DPS, HP lost per solo fight in normal mode)

G = fire everything as soon as ready. H = hold Satchel dice and Rites until a telegraph threatens. B = batch: wait for good sockets, up to 8 s.

| Class | DPS G | DPS H | DPS B | HP lost G | HP lost H | HP lost B |
|---|---|---|---|---|---|---|
%s

## Card model variants (solo capacity DPS, provisional)

| Variant | %s |
|---|%s
%s

## Assumptions

- Abstract board, no hex geometry. A monster must reach contact (per-type chance per Bell: Spawnling 0.9, Lamprey 0.9, Citizen 0.6, Choir 0.7, Abbess 0.6) before it declares; adjacent-only cards need a monster in contact with that hero; area cards hit up to 3 (adjacent) / 4 (radius 2) / 6 (radius 3) monsters.
- Monsters target the lowest-HP hero among 2 random heroes, at most 3 live intents per hero. Marked intents also cover each other hero with probability 0.3 (flower 0.5).
- Dodging: 1 s before an intent resolves a hero taps Ward faces, then Steps (1.5 s cooldown) and/or taps Motion; success per intent is the monster's dodge chance (Spawnling 0.85, Citizen 0.70, Lamprey 0.60, Choir 0.80, Abbess 0.90, Snap x0.6). The Stoker does not dodge above 50%% HP.
- No friendly fire from heroes (bots avoid it) except the Half-Drowned hold (25%% to hit an ally). Summons, lamps, wheels, cauldrons and gates are never killed by monsters; lambs die at 10%% per Bell.
- Notary uses Amend the Clause + Quill Flick as Arts core (Quill Flick is not a keepsake in the doc but better than Jab).
- Pips socket auto-fill takes the highest Pips including Stars as 4; Kitchen Witch, Notary and Half-Drowned keep one Star in reserve.
- Revive 85%% within 6 s, bleed-out 3 Bells, solo Last Breath. Crack Backlash +1 s and 1 damage.
- Pause has no effect (frozen clock). Fathom 0, no Omens or Easings.
- Combos use the elements.md effects in simplified form; Iron Gall/Sepia Bloom/Shadowplay are redirects.
- Support goals (Exposed, Corroded, healing, Rind, Stars given) are tracked in results.json but not pass/fail.

## Open issues

1. Every class is above its DPS goal (capacity), and every class clears the solo fight in 38-50 s, below the 60 s target. Cause: placeholder cards plus Pips sockets. Jab (2 + about 2.5 pips per 3 s) alone gives about 1.5 DPS, and Construct and Brass Hound add 0.6-0.9 more; the damage budget in 16.3 (0.8 per second of cooldown before sockets) leaves out the Pips.
2. Act now versus wait is trivial in this model: policy G is best or tied for every class; B loses 10-40%% DPS and takes about twice the damage; H is within noise of G. The Step dodge is almost free, so reactive holding buys nothing, and heroes lose only 3-9 HP per solo fight.
3. Lockkeeper's Open the Sluice is almost never played: every sample monster except the Drowned Citizen is Canal-born, so pushes into the canal do nothing. Affineur's Roll Out a Wheel is never played because the model never destroys wheels (model artifact).
4. Stoker's keepsake Shovel is played about 13 times per fight, the most of any card; the Stoker is the highest-DPS class by a wide margin.
5. Cards that need rare faces or a specific board (Three-Course Supper, Countersigned, Amend the Clause, Binding Contract) are played under 0.6 times per fight. Half-Drowned Grasp of the Deep (0.7 plays) loses to the Jab placeholder on damage per second.
6. The standard encounter caps every class: monsters surface over 40 s, so DPS measured over the fight cannot discriminate classes.

## How to rerun

    pip install numpy matplotlib
    python3 tools/balance/run_balance.py            # about 5 min on 8 cores; --quick for a 10%% run
    python3 tools/balance/make_doc.py               # prints the tables used above

Deterministic for a given --seed. Fights run at 30 ticks per second; the sim is event driven.

**Cross-check against the Godot sim_runner** once the combat core exists: run the same classes through godot --headless -s tools/sim_runner.gd -- --fights N --seed S --out f.json, compare mean clear time and per-hero damage per class with results.json (solo_enc and p4_enc), and treat a gap above 15%% as a model bug in one of the two.
""" % (R['n_solo'], R['n_4p'], R['n_4p'] * 4 // 10, '\n'.join(rows), f4['T_mean'], f4['T_p10'], f4['T_p90'], 100 * f4['win'],
       '\n'.join(prow), ' | '.join(names), '---|' * len(names), '\n'.join(drow))
print(doc)
