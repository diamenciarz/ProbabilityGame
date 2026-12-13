#!/usr/bin/env python3
"""Baseline balance pass on the Godot sim_runner (pinned Godot 4.8-stable, batch bot).

  python3 tools/balance/sr_report.py --godot /path/to/Godot_v4.8-stable_linux.x86_64 --label "main 818db0f" \
      [--reuse DIR] [--tmp DIR] [--jobs 8] [--fights 50]

Cells (each class, each encounter): solo at Fathom 0 and 1; 4-player mixed parties at Fathom 0 and 1; 6-player
mixed parties at Fathom 0. Mixed parties are the ten windows of consecutive classes (in alphabetical order, wrapping),
so every class sits in the same number of parties. Per-class numbers use the hero rows of the fights that include
the class (damage credit per hero, PR 33); win rate and clear time are the party's. Writes tools/balance/sr_summary.json
and docs/balance/*.png. Needs numpy and matplotlib. Deterministic for a given seed and commit.
"""
import argparse, glob, json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
ENCOUNTERS = ('standard', 'old_gloam')
# core rules 16.8: class -> (solo own DPS goal, 4-player own DPS goal)
GOALS = {'kitchen_witch': (1.9, 1.5), 'lamplighter': (1.85, 1.8), 'lockkeeper': (1.9, 1.9), 'notary_of_the_deep': (1.7, 1.9),
         'bellringer': (1.65, 1.4), 'stoker': (1.9, 2.1), 'affineur': (1.75, 1.7), 'scrap_shepherd': (1.9, 1.9),
         'underwriter': (1.65, 1.3), 'the_half_drowned': (1.85, 2.1)}
TARGETS = dict(solo_clear=(55, 65), p4_clear=(70, 95), solo_hp_lost=(15, 25), cards_per_s=(0.7, 0.9))


def classes():
    return sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOT, 'data', 'classes', '*.tres')))


def window(cl, n, i):
    return [cl[(i + k) % len(cl)] for k in range(n)]


def plan(cl, fights):
    jobs, seed = [], 2000
    party = max(1, fights // 10)
    for enc in ENCOUNTERS:
        for f in (0, 1):
            for c in cl:
                jobs.append(('%s_f%d_solo_%s' % (enc, f, c), enc, f, 1, [c], fights, seed)); seed += 1
            for i in range(len(cl)):
                jobs.append(('%s_f%d_p4_w%d' % (enc, f, i), enc, f, 4, window(cl, 4, i), party, seed)); seed += 1
            if f == 0:
                for i in range(len(cl)):
                    jobs.append(('%s_f%d_p6_w%d' % (enc, f, i), enc, f, 6, window(cl, 6, i), party, seed)); seed += 1
    return jobs


def run(godot, tmp, job):
    tag, enc, f, n, cls, fights, seed = job
    out = os.path.join(tmp, tag + '.json')
    cmd = [godot, '--headless', '--path', ROOT, '-s', 'tools/sim_runner.gd', '--', '--fights', str(fights), '--seed', str(seed),
           '--players', str(n), '--classes', ','.join(cls), '--fathom', str(f), '--encounter', enc, '--bot', 'batch', '--out', out]
    p = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    if p.returncode != 0:
        print('FAILED', tag, p.returncode, p.stderr[-300:], file=sys.stderr)
    return tag


def collect(tmp, jobs):
    """(enc, fathom, mode) -> class -> lists of per-hero rows and per-fight rows."""
    S = {}
    for tag, enc, f, n, cls, fights, seed in jobs:
        path = os.path.join(tmp, tag + '.json')
        if not os.path.exists(path):
            continue
        d = json.load(open(path))
        mode = {1: 'solo', 4: 'p4', 6: 'p6'}[n]
        for r in d['results']:
            for h in r['heroes']:
                c = S.setdefault((enc, f, mode), {}).setdefault(h['class'], dict(fights=[], heroes=[]))
                c['heroes'].append(dict(dps=h['damage_dealt'] / r['seconds'], cps=h['cards_played'] / r['seconds'], lost=h['damage_taken']))
            for c in set(h['class'] for h in r['heroes']):
                S[(enc, f, mode)][c]['fights'].append(dict(win=bool(r['win']), outcome=r['outcome'], seconds=r['seconds']))
    return S


def cell(c):
    F, H = c['fights'], c['heroes']
    wins = [x['seconds'] for x in F if x['win']]
    return dict(fights=len(F), win=float(np.mean([x['win'] for x in F])), timeouts=int(sum(x['outcome'] == 'timeout' for x in F)),
                clear_median=float(np.median(wins)) if wins else None, median_all=float(np.median([x['seconds'] for x in F])),
                hp_lost=float(np.mean([h['lost'] for h in H])), cps=float(np.mean([h['cps'] for h in H])),
                dps=float(np.mean([h['dps'] for h in H])), secs=[x['seconds'] for x in F if x['win']])


def card_stats(tmp, jobs):
    """Per-card plays and damage over the solo runs, by class (solo runs only, so a card belongs to one class)."""
    out = {}
    for tag, enc, f, n, cls, fights, seed in jobs:
        if n != 1 or f != 0 or enc != 'standard':
            continue
        path = os.path.join(tmp, tag + '.json')
        if os.path.exists(path):
            out[cls[0]] = json.load(open(path))['summary']['cards']
    return out


def card_credit(godot, cls_list, fights, seed):
    """Per-card utility credit (tools/balance/card_credit.py) for the given classes."""
    out = subprocess.run([sys.executable, os.path.join(HERE, 'card_credit.py'), '--godot', godot, '--classes', ','.join(cls_list),
                          '--fights', str(fights), '--seed', str(seed)], check=True, capture_output=True, text=True)
    return out.stdout


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--godot', required=True); ap.add_argument('--label', required=True)
    ap.add_argument('--fights', type=int, default=50); ap.add_argument('--jobs', type=int, default=8)
    ap.add_argument('--tmp', default='/tmp/sr_balance'); ap.add_argument('--reuse', default='')
    ap.add_argument('--card-credit', default='', help='comma list of classes: also print the per-card utility credit table')
    ap.add_argument('--credit-fights', type=int, default=50)
    a = ap.parse_args()
    cl = classes(); jobs = plan(cl, a.fights)
    tmp = a.reuse or a.tmp
    os.makedirs(tmp, exist_ok=True)
    if not a.reuse:
        with ThreadPoolExecutor(a.jobs) as ex:
            list(ex.map(lambda j: run(a.godot, tmp, j), jobs))
    S = collect(tmp, jobs)
    R = dict(label=a.label, fights_per_cell=a.fights, cells={}, cards=card_stats(tmp, jobs))
    for (enc, f, mode), cd in S.items():
        for c, v in cd.items():
            R['cells'].setdefault('%s|F%d|%s' % (enc, f, mode), {})[c] = cell(v)
    json.dump(R, open(os.path.join(HERE, 'sr_summary.json'), 'w'), indent=1)
    charts(R, cl)
    if a.card_credit:
        print(card_credit(a.godot, a.card_credit.split(','), a.credit_fights, 61))
    print('wrote sr_summary.json and charts for', len(cl), 'classes,', len(jobs), 'jobs')


def charts(R, cl):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    out = os.path.join(ROOT, 'docs', 'balance'); os.makedirs(out, exist_ok=True)
    C = R['cells']; short = [c.replace('_', ' ') for c in cl]
    # 1. DPS against goal: solo and 4-player mixed, standard encounter, Fathom 0
    fig, axs = plt.subplots(1, 2, figsize=(12, 4.8))
    for ax, mode, idx, title in ((axs[0], 'solo', 0, 'Solo'), (axs[1], 'p4', 1, '4-player mixed parties')):
        data = C.get('standard|F0|' + mode, {})
        for i, c in enumerate(cl):
            g = GOALS[c][idx]
            ax.fill_between([i - .4, i + .4], .85 * g, 1.15 * g, color='#9ecae1', alpha=.7, lw=0, label='goal ±15%' if i == 0 else None)
            ax.plot([i - .4, i + .4], [g, g], color='#08519c', lw=2, label='goal' if i == 0 else None)
            if c in data:
                ax.plot(i, data[c]['dps'], 'o', color='#d94801', ms=8, label='simulated mean' if i == 0 else None)
        ax.set_xticks(range(len(cl))); ax.set_xticklabels(short, rotation=40, ha='right'); ax.set_ylabel('own DPS'); ax.set_title(title + ' (standard encounter, Fathom 0)')
        ax.legend(loc='lower left', fontsize=8)
    fig.tight_layout(); fig.savefig(os.path.join(out, 'dps_vs_goal.png'), dpi=110); plt.close(fig)
    # 2. clear times of won fights, solo standard F0, against the 55-65 s band
    fig, ax = plt.subplots(figsize=(11, 4.8))
    data = C.get('standard|F0|solo', {})
    ax.axhspan(*TARGETS['solo_clear'], color='#9ecae1', alpha=.5, label='target 55-65 s')
    ax.boxplot([data[c]['secs'] if c in data and data[c]['secs'] else [np.nan] for c in cl], tick_labels=short, showfliers=False)
    ax.set_ylabel('clear time of won fights (s)'); ax.set_title('Solo clear time, standard encounter, Fathom 0'); ax.legend()
    plt.setp(ax.get_xticklabels(), rotation=40, ha='right'); fig.tight_layout(); fig.savefig(os.path.join(out, 'ttk_distribution.png'), dpi=110); plt.close(fig)
    # 3. win rates by cell
    fig, axs = plt.subplots(1, 2, figsize=(12, 4.8), sharey=True)
    for ax, enc in zip(axs, ENCOUNTERS):
        cols = [('solo', 0, '#08519c'), ('solo', 1, '#6baed6'), ('p4', 0, '#a63603'), ('p4', 1, '#fd8d3c'), ('p6', 0, '#54278f')]
        for j, (mode, f, col) in enumerate(cols):
            data = C.get('%s|F%d|%s' % (enc, f, mode), {})
            ax.bar(np.arange(len(cl)) + (j - 2) * .16, [data[c]['win'] * 100 if c in data else 0 for c in cl], .16, color=col, label='%s F%d' % (mode, f))
        ax.set_xticks(range(len(cl))); ax.set_xticklabels(short, rotation=40, ha='right'); ax.set_title('Win rate, %s encounter' % enc); ax.set_ylim(0, 105)
    axs[0].set_ylabel('win rate %'); axs[0].legend(fontsize=8, ncol=3)
    fig.tight_layout(); fig.savefig(os.path.join(out, 'win_rates.png'), dpi=110); plt.close(fig)


if __name__ == '__main__':
    main()
