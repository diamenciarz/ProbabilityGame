#!/usr/bin/env python3
"""Run the balance experiments and write results.json + charts.

Usage:  python3 tools/balance/run_balance.py [--quick] [--seed 1] [--out tools/balance/out]
Needs numpy and matplotlib (pip install numpy matplotlib). Deterministic for a given --seed.
"""
import argparse, json, os, random, sys, time
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import pgsim
from pgsim import CLASS_NAMES, run_fight

# goals from core-rules.md section 16.8: (solo own DPS, 4p own DPS, 4p support goal text)
GOALS = {
    'Kitchen Witch': (0.9, 0.6), 'Lamplighter': (1.3, 1.2), 'Lockkeeper': (1.2, 1.0), 'Notary': (1.0, 0.9),
    'Bellringer': (0.9, 0.6), 'Stoker': (1.6, 1.4), 'Affineur': (1.3, 1.0), 'Scrap Shepherd': (1.4, 1.1),
    'Underwriter': (0.8, 0.5), 'Half-Drowned': (1.7, 1.5)}
CAP = dict(budget_mult=4.0, window=40, invuln=True)   # "capacity" mode: oversupplied encounter, fixed 40 s window


def party_for(seed, i, n=4):
    return random.Random(seed * 7919 + i).sample(CLASS_NAMES, n)


def job(a):
    kind, seed, lo, hi, policy, cfg, cls = a
    out = []
    for i in range(lo, hi):
        fs = seed * 1000003 + i
        if kind == 'solo':
            r = run_fight([cls], policy, fs, cfg)
            out.append((cls, r))
        else:
            r = run_fight(party_for(seed, i), policy, fs, cfg)
            out.append((None, r))
    return out


def run_many(pool, kind, seed, n, policy, cfg, cls=None, chunk=500):
    jobs = [(kind, seed, lo, min(n, lo + chunk), policy, cfg, cls) for lo in range(0, n, chunk)]
    res = []
    for part in pool.map(job, jobs):
        res.extend(r for _, r in part)
    return res


def summarize_solo(res):
    dps = np.array([r['heroes'][0]['dmg'] / r['T'] for r in res])
    T = np.array([r['T'] for r in res])
    return dict(dps_mean=float(dps.mean()), dps_p10=float(np.percentile(dps, 10)), dps_p90=float(np.percentile(dps, 90)),
                T_mean=float(T.mean()), T_p10=float(np.percentile(T, 10)), T_p90=float(np.percentile(T, 90)),
                win=float(np.mean([r['win'] for r in res])),
                taken=float(np.mean([r['heroes'][0]['taken'] for r in res])),
                support=float(np.mean([r['heroes'][0]['support'] / r['T'] for r in res])),
                healed=float(np.mean([r['heroes'][0]['healed'] / r['T'] for r in res])))


def summarize_party(res):
    per = {c: dict(dps=[], sup=[], heal=[], taken=[], gift=[], rind=[]) for c in CLASS_NAMES}
    for r in res:
        for h in r['heroes']:
            d = per[h['cls']]
            d['dps'].append(h['dmg'] / r['T']); d['sup'].append(h['support'] / r['T']); d['heal'].append(h['healed'] / r['T'])
            d['taken'].append(h['taken']); d['gift'].append(h['gifted'] / r['T'])
    out = {}
    for c, d in per.items():
        a = np.array(d['dps'])
        out[c] = dict(n=len(a), dps_mean=float(a.mean()), dps_p10=float(np.percentile(a, 10)), dps_p90=float(np.percentile(a, 90)),
                      support=float(np.mean(d['sup'])), healed=float(np.mean(d['heal'])), taken=float(np.mean(d['taken'])),
                      gifted=float(np.mean(d['gift'])))
    T = np.array([r['T'] for r in res])
    out['_fight'] = dict(T_mean=float(T.mean()), T_p10=float(np.percentile(T, 10)), T_p90=float(np.percentile(T, 90)),
                         win=float(np.mean([r['win'] for r in res])), total_hp=float(np.mean([r['total_hp'] for r in res])),
                         turnabouts=float(np.mean([r['turnabouts'] for r in res])))
    return out


def dice_check():
    """Exact enumeration of the overview.md dice-group table using the same face lists as the sim."""
    import itertools
    exp = {'Kitchen Witch': (5.25, .70, .23, .079), 'Lamplighter': (3.25, .48, .12, .09), 'Lockkeeper': (3.25, .44, .23, .031),
           'Notary': (4.5, .63, .23 * 0 + .16, .164), 'Bellringer': (3.75, .42, 0, .102), 'Stoker': (4.75, .36, .36, .08),
           'Affineur': (3.5, .53, .23, .13), 'Scrap Shepherd': (3.5, .25, .12, 0), 'Underwriter': (1.75, .33, .77, 0),
           'Half-Drowned': (4.0, .36, .68, .04)}
    rows = {}
    for c in CLASS_NAMES:
        dice = pgsim.CLASSES[c]['dice']
        lists = []
        for die, el in dice:
            lists.append([('E', el) if f[0] == 'X' else f for f in pgsim.DICE[die]])
        n = 0; pips = 0; ess = 0; crack = 0; dbl = 0
        for combo in itertools.product(*lists):
            n += 1
            pips += sum(f[1] for f in combo if f[0] == 'P')
            ess += any(f[0] == 'E' for f in combo)
            crack += any(f[0] == 'C' for f in combo)
            keys = [f for f in combo if f[0] == 'E' or (f[0] == 'P' and f[1] >= 3)]
            from collections import Counter
            cc = Counter(keys)
            dbl += bool(cc) and max(cc.values()) >= 2 and max(cc.values()) < 3
        rows[c] = dict(avg_pips=pips / n, p_ess=ess / n, p_crack=crack / n, p_double=dbl / n)
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--seed', type=int, default=1)
    ap.add_argument('--quick', action='store_true')
    ap.add_argument('--out', default=os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out'))
    ap.add_argument('--workers', type=int, default=8)
    ap.add_argument('--policy-fights', type=int, default=1000)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    q = 0.1 if a.quick else 1.0
    N_SOLO, N_4P, N_POL = int(10000 * q), int(30000 * q), int(1000 * q * 2.5) if False else (a.policy_fights if not a.quick else 250)
    t0 = time.time()
    R = dict(seed=a.seed, n_solo=N_SOLO, n_4p=N_4P, n_policy=N_POL, goals=GOALS)
    with Pool(a.workers) as pool:
        R['dice'] = dice_check()
        # --- E1 solo, policy G
        R['solo_cap'] = {}; R['solo_enc'] = {}; R['solo_normal'] = {}; R['plays'] = {}
        for c in CLASS_NAMES:
            R['solo_cap'][c] = summarize_solo(run_many(pool, 'solo', a.seed, N_SOLO, 'G', CAP, c))
            enc = run_many(pool, 'solo', a.seed + 1, N_SOLO, 'G', dict(invuln=True), c)
            R['solo_enc'][c] = summarize_solo(enc)
            nor = run_many(pool, 'solo', a.seed + 2, N_SOLO, 'G', {}, c)
            R['solo_normal'][c] = summarize_solo(nor)
            R['solo_normal'][c]['T_win_mean'] = float(np.mean([r['T'] for r in nor if r['win']] or [0]))
            R['solo_normal'][c]['T_all'] = [r['T'] for r in nor[:2000]]
            R['solo_enc'][c]['T_all'] = [r['T'] for r in enc[:2000]]
            pl = {}
            for r in enc:
                for k, v in r['plays'][0].items():
                    pl[k] = pl.get(k, 0) + v
            R['plays'][c] = {k: v / len(enc) for k, v in pl.items()}
            combos = {}
            for r in enc:
                for k, v in r['combos'].items():
                    combos[k] = combos.get(k, 0) + v
            R.setdefault('combos_solo', {})[c] = {k: v / len(enc) for k, v in combos.items()}
        print('solo done', round(time.time() - t0), flush=True)
        # --- E3 four players, policy G
        R['p4_cap'] = summarize_party(run_many(pool, 'party', a.seed, N_4P, 'G', CAP))
        enc4 = run_many(pool, 'party', a.seed + 1, N_4P // 3, 'G', dict(invuln=True))
        R['p4_enc'] = summarize_party(enc4)
        R['p4_enc']['_T_all'] = [r['T'] for r in enc4[:3000]]
        nor4 = run_many(pool, 'party', a.seed + 2, N_4P // 3, 'G', {})
        R['p4_normal'] = summarize_party(nor4)
        R['p4_normal']['_T_all'] = [r['T'] for r in nor4[:3000]]
        print('4p done', round(time.time() - t0), flush=True)
        # --- E4 policies
        R['policy'] = {}
        for pol in ('G', 'H', 'B'):
            R['policy'][pol] = dict(solo={}, p4=None)
            for c in CLASS_NAMES:
                cap = summarize_solo(run_many(pool, 'solo', a.seed + 3, N_POL, pol, CAP, c))
                nor = summarize_solo(run_many(pool, 'solo', a.seed + 4, N_POL, pol, {}, c))
                R['policy'][pol]['solo'][c] = dict(cap_dps=cap['dps_mean'], T=nor['T_mean'], win=nor['win'], taken=nor['taken'])
            cap4 = summarize_party(run_many(pool, 'party', a.seed + 3, N_POL * 4, pol, CAP))
            nor4p = summarize_party(run_many(pool, 'party', a.seed + 4, N_POL * 4, pol, {}))
            R['policy'][pol]['p4'] = dict(cap_dps={c: cap4[c]['dps_mean'] for c in CLASS_NAMES},
                                          taken={c: nor4p[c]['taken'] for c in CLASS_NAMES},
                                          T=nor4p['_fight']['T_mean'], win=nor4p['_fight']['win'])
        print('policy done', round(time.time() - t0), flush=True)
        # --- E5 card-draw variants (provisional), solo capacity DPS
        R['draw_modes'] = {}
        variants = {'fixed 2 cores, no draws': dict(draws=False), 'bell refill, 2 core + 1 draw (PR 4)': dict(draw_mode='bell', n_core=2),
                    'auto refill, 2 core + 1 draw': dict(draw_mode='auto', n_core=2), 'auto refill, 1 core + 2 draws': dict(draw_mode='auto', n_core=1),
                    'auto refill, 0 core + 3 draws': dict(draw_mode='auto', n_core=0)}
        for name, v in variants.items():
            R['draw_modes'][name] = {c: summarize_solo(run_many(pool, 'solo', a.seed + 5, N_POL, 'G', dict(CAP, **v), c))['dps_mean'] for c in CLASS_NAMES}
        print('draw modes done', round(time.time() - t0), flush=True)
    R['elapsed_s'] = time.time() - t0
    with open(os.path.join(a.out, 'results.json'), 'w') as f:
        json.dump(R, f)
    charts(R, a.out)
    print('done', round(time.time() - t0), 's')


def charts(R, out):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    names = CLASS_NAMES
    x = np.arange(len(names))
    # 1 DPS vs goal
    fig, axs = plt.subplots(1, 2, figsize=(15, 5.5), sharey=True)
    for ax, key, idx, title in ((axs[0], 'solo_cap', 0, 'Solo'), (axs[1], 'p4_cap', 1, '4 players (own DPS, random parties)')):
        goal = np.array([GOALS[c][idx] for c in names])
        mean = np.array([R[key][c]['dps_mean'] for c in names])
        lo = np.array([R[key][c]['dps_p10'] for c in names]); hi = np.array([R[key][c]['dps_p90'] for c in names])
        for i, g in enumerate(goal):
            ax.fill_between([i - .45, i + .45], 0.85 * g, 1.15 * g, color='#9ecae1', alpha=.7, lw=0, label='goal ±15%' if i == 0 else None)
            ax.plot([i - .45, i + .45], [g, g], color='#08519c', lw=2, label='goal' if i == 0 else None)
        ok = (mean >= 0.85 * goal) & (mean <= 1.15 * goal)
        ax.bar(x, mean, 0.5, color=['#31a354' if o else '#de2d26' for o in ok], yerr=[mean - lo, hi - mean], capsize=3, label='simulated mean (p10-p90)')
        ax.set_xticks(x); ax.set_xticklabels(names, rotation=40, ha='right'); ax.set_title(title + ' – capacity DPS vs goal')
        ax.set_ylabel('HP removed per second'); ax.grid(axis='y', alpha=.3)
    axs[0].legend(loc='upper left', fontsize=8)
    plt.tight_layout(); plt.savefig(os.path.join(out, 'dps_vs_goal.png'), dpi=130); plt.close()
    # 2 policy comparison
    fig, axs = plt.subplots(1, 3, figsize=(18, 5))
    w = 0.27
    for j, (key, lab) in enumerate((('cap_dps', 'Solo capacity DPS'), ('taken', 'Solo HP lost per fight (normal mode)'), ('T', 'Solo clear time s (normal mode)'))):
        for k, (pol, nm, col) in enumerate((('G', 'fire ASAP', '#3182bd'), ('H', 'hold reactive', '#e6550d'), ('B', 'batch for combos', '#31a354'))):
            vals = [R['policy'][pol]['solo'][c][key] for c in names]
            axs[j].bar(x + (k - 1) * w, vals, w, label=nm, color=col)
        axs[j].set_xticks(x); axs[j].set_xticklabels(names, rotation=40, ha='right'); axs[j].set_title(lab); axs[j].grid(axis='y', alpha=.3)
    axs[0].legend(fontsize=8)
    plt.tight_layout(); plt.savefig(os.path.join(out, 'policy_comparison.png'), dpi=130); plt.close()
    # 3 time-to-kill distribution
    fig, axs = plt.subplots(1, 2, figsize=(14, 5))
    bins = np.arange(30, 130, 2)
    for c in names:
        axs[0].hist(R['solo_enc'][c]['T_all'], bins=bins, histtype='step', label=c, lw=1.4)
    axs[0].axvline(60, color='k', ls='--'); axs[0].text(60.5, axs[0].get_ylim()[1] * .9, '60 s target', fontsize=8)
    axs[0].set_title('Solo clear-time distribution (standard encounter, 82 HP)'); axs[0].set_xlabel('seconds'); axs[0].legend(fontsize=7, ncol=2)
    axs[1].hist(R['p4_enc']['_T_all'], bins=np.arange(30, 130, 2), color='#3182bd', alpha=.8)
    axs[1].axvspan(70, 95, color='#31a354', alpha=.2); axs[1].set_title('4-player clear-time distribution (random parties, ~296 HP); green = 70-95 s target'); axs[1].set_xlabel('seconds')
    plt.tight_layout(); plt.savefig(os.path.join(out, 'ttk_distribution.png'), dpi=130); plt.close()


if __name__ == '__main__':
    main()
