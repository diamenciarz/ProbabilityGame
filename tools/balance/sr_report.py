#!/usr/bin/env python3
"""Run the Godot sim_runner (pinned Godot 4.8-stable) and turn its JSON into charts and a summary.

Usage:
  python3 tools/balance/sr_report.py --godot /path/to/Godot_v4.8-stable_linux.x86_64 --label "main a2ca178" \
      [--solo-fights 300] [--party-fights 150] [--seed 11] [--reuse]

It runs, for every class that exists in data/classes/, a solo batch and a 4-player batch (all four heroes of
that class; mixed parties need distinct classes and become possible once more classes exist), reads
cards_played, damage_dealt, damage_taken and seconds per hero, and writes
docs/balance/{dps_vs_goal,ttk_distribution}.png and tools/balance/sr_summary.json.
Needs numpy and matplotlib. Deterministic for a given seed and commit.
"""
import argparse, glob, json, os, subprocess, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
# core rules 16.8 (PR 9): class -> (solo own DPS goal, 4p own DPS goal)
GOALS = {'kitchen_witch': (1.9, 1.5), 'lamplighter': (1.85, 1.8), 'lockkeeper': (1.9, 1.9), 'notary': (1.7, 1.9),
         'bellringer': (1.65, 1.4), 'stoker': (1.9, 2.1), 'affineur': (1.75, 1.7), 'scrap_shepherd': (1.9, 1.9),
         'underwriter': (1.65, 1.3), 'half_drowned': (1.85, 2.1)}
TARGETS = dict(solo_clear=(55, 65), p4_clear=(70, 95), solo_hp_lost=(15, 25), cards_per_s=(0.7, 0.9))


def run(godot, cls, players, fights, seed, out):
    cmd = [godot, '--headless', '--path', ROOT, '-s', 'tools/sim_runner.gd', '--', '--fights', str(fights), '--seed', str(seed),
           '--players', str(players), '--classes', ','.join([cls] * players), '--out', out]
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def stats(path):
    R = json.load(open(path))['results']
    secs = np.array([r['seconds'] for r in R])
    hs = [h for r in R for h in r['heroes']]
    dps = np.array([h['damage_dealt'] / r['seconds'] for r in R for h in r['heroes']])
    cps = np.array([h['cards_played'] / r['seconds'] for r in R for h in r['heroes']])
    lost = np.array([h['damage_taken'] for h in hs])
    return dict(fights=len(R), win=float(np.mean([r['win'] for r in R])), threat=R[0]['threat_budget'],
                monster_hp_note='see results', clear_mean=float(secs.mean()), clear_p10=float(np.percentile(secs, 10)),
                clear_p90=float(np.percentile(secs, 90)), dps_mean=float(dps.mean()), dps_p10=float(np.percentile(dps, 10)),
                dps_p90=float(np.percentile(dps, 90)), cards_per_s=float(cps.mean()), hp_lost=float(lost.mean()),
                downs=float(np.mean([h['times_downed'] for h in hs])), secs=secs.tolist()[:2000])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--godot', required=True); ap.add_argument('--label', required=True)
    ap.add_argument('--solo-fights', type=int, default=300); ap.add_argument('--party-fights', type=int, default=150)
    ap.add_argument('--seed', type=int, default=11); ap.add_argument('--reuse', action='store_true')
    ap.add_argument('--tmp', default='/tmp/sr_balance')
    a = ap.parse_args()
    os.makedirs(a.tmp, exist_ok=True)
    classes = sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOT, 'data', 'classes', '*.tres')))
    S = dict(label=a.label, seed=a.seed, classes={})
    for c in classes:
        S['classes'][c] = {}
        for n, fights in ((1, a.solo_fights), (4, a.party_fights)):
            out = os.path.join(a.tmp, '%s_%dp.json' % (c, n))
            if not (a.reuse and os.path.exists(out)):
                run(a.godot, c, n, fights, a.seed + n, out)
            S['classes'][c]['solo' if n == 1 else 'p4'] = stats(out)
    json.dump(S, open(os.path.join(HERE, 'sr_summary.json'), 'w'))
    charts(S)
    print(json.dumps({c: {k: {m: round(v, 2) for m, v in d.items() if m != 'secs' and isinstance(v, float)} for k, d in cd.items()}
                      for c, cd in S['classes'].items()}, indent=1))


def charts(S):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    out = os.path.join(ROOT, 'docs', 'balance'); os.makedirs(out, exist_ok=True)
    cl = list(S['classes'])
    fig, axs = plt.subplots(1, 2, figsize=(11, 4.8))
    for ax, key, idx, title in ((axs[0], 'solo', 0, 'Solo'), (axs[1], 'p4', 1, '4 players (all heroes the same class)')):
        for i, c in enumerate(cl):
            g = GOALS[c][idx]; d = S['classes'][c][key]
            ax.fill_between([i - .4, i + .4], .85 * g, 1.15 * g, color='#9ecae1', alpha=.7, lw=0, label='goal ±15%' if i == 0 else None)
            ax.plot([i - .4, i + .4], [g, g], color='#08519c', lw=2, label='goal' if i == 0 else None)
            ok = .85 * g <= d['dps_mean'] <= 1.15 * g
            ax.bar(i, d['dps_mean'], .45, color='#31a354' if ok else '#de2d26', yerr=[[d['dps_mean'] - d['dps_p10']], [d['dps_p90'] - d['dps_mean']]], capsize=3,
                   label='sim_runner mean (p10-p90)' if i == 0 else None)
        ax.set_xticks(range(len(cl))); ax.set_xticklabels(cl, rotation=30, ha='right'); ax.set_title(title + ' own DPS vs goal')
        ax.set_ylabel('HP removed per second'); ax.grid(axis='y', alpha=.3); ax.set_ylim(0, 2.8)
    axs[0].legend(fontsize=8, loc='lower left')
    fig.suptitle('sim_runner, ' + S['label'] + ' (classes not yet in core are missing)', fontsize=9)
    plt.tight_layout(); plt.savefig(os.path.join(out, 'dps_vs_goal.png'), dpi=130); plt.close()
    fig, axs = plt.subplots(1, 2, figsize=(11, 4.5))
    for ax, key, tgt, title in ((axs[0], 'solo', TARGETS['solo_clear'], 'Solo clear time'), (axs[1], 'p4', TARGETS['p4_clear'], '4-player clear time')):
        for c in cl:
            ax.hist(S['classes'][c][key]['secs'], bins=np.arange(20, 140, 3), histtype='step', lw=1.6, label=c)
        ax.axvspan(*tgt, color='#31a354', alpha=.2, label='target %d-%d s' % tgt)
        ax.set_title(title + ' (s)'); ax.set_xlabel('seconds'); ax.legend(fontsize=8)
    fig.suptitle('sim_runner, ' + S['label'], fontsize=9)
    plt.tight_layout(); plt.savefig(os.path.join(out, 'ttk_distribution.png'), dpi=130); plt.close()


if __name__ == '__main__':
    main()
