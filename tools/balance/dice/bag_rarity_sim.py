"""Monte Carlo checks for bag rarity and generation (docs/balance.md "Bag rarity").

Generates many bags with bag_gen.py and prints markdown tables:
  1. value against score (reference playstyle and random playstyles)
  2. P(a bag of a higher class beats a bag of a lower class), random playstyles
  3. splits at equal score: no split dominates
  4. drift: class drop rates over the campaign and the Long Night
  5. lever prices in points
  6. the analytic value against a timed event sim
Optional charts (needs matplotlib): --charts DIR writes bag_value_score.png and
bag_rarity_drift.png.

Run: python3 tools/balance/dice/bag_rarity_sim.py [--bags 20000] [--seed 7] [--charts docs/balance]
About 3 min with the defaults.
"""
from __future__ import annotations

import argparse
import math
import os
import random
import statistics as st
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bag_gen as bg  # noqa: E402

CLASSES = [r[0] for r in bg.RARITY]
NAMES = {r[0]: r[1] for r in bg.RARITY}


def random_style(rng: random.Random, sd: float = 0.5) -> bg.Style:
    """A playstyle: each common symbol's weight x lognormal(sd), one shared taste for
    rares x lognormal(1.2 sd) with a little per-rare spread, and seconds per face
    log-uniform 0.7-3.0 s."""
    w = {}
    for s in bg.COMMON:
        w[s] = bg.REF_WEIGHTS[s] * math.exp(rng.gauss(0, sd))
    rare_taste = math.exp(rng.gauss(0, 1.2 * sd))
    for s in bg.RARE:
        w[s] = bg.REF_WEIGHTS[s] * rare_taste * math.exp(rng.gauss(0, 0.3))
    tau = math.exp(rng.uniform(math.log(0.7), math.log(3.0)))
    return bg.Style(w, tau)


def pct(x: float) -> str:
    return f"{100 * x:.0f}%"


def q(xs: list, p: float) -> float:
    xs = sorted(xs)
    return xs[min(len(xs) - 1, max(0, int(p * (len(xs) - 1) + 0.5)))]


def ranks(xs: list) -> list:
    order = sorted(range(len(xs)), key=lambda i: xs[i])
    r = [0.0] * len(xs)
    for k, i in enumerate(order):
        r[i] = float(k)
    return r


def spearman(a: list, b: list) -> float:
    ra, rb = ranks(a), ranks(b)
    ma, mb = st.fmean(ra), st.fmean(rb)
    num = sum((x - ma) * (y - mb) for x, y in zip(ra, rb))
    den = math.sqrt(sum((x - ma) ** 2 for x in ra) * sum((y - mb) ** 2 for y in rb))
    return num / den


def band(cls: str) -> tuple:
    i = CLASSES.index(cls)
    lo = bg.RARITY[i][2] if i > 0 else bg.GenConfig().score_min
    hi = bg.RARITY[i + 1][2] if i + 1 < len(bg.RARITY) else bg.GenConfig().score_max + 1
    return lo, hi


# ---------------------------------------------------------------- 1. value vs score

def value_vs_score(rng, curve, n_bags, styles):
    cfg = bg.GenConfig()
    bags = []
    for _ in range(n_bags):
        s = rng.randint(1200, 3000)
        bags.append(bg.generate(s, rng, curve))
    illegal = sum(1 for b in bags if bg.check_legal(b))
    print("## 1. Value against score\n")
    print(f"{n_bags} bags, score uniform 1200-3000. Illegal bags: {illegal}.\n")
    print("| Score bin | Bags | Ref value / target, mean | p5 | p95 | Ref value / starter | Random styles: value / starter, median |")
    print("|---|---|---|---|---|---|---|")
    bins = {}
    for b in bags:
        bins.setdefault((b.score - 1200) // 200, []).append(b)
    prev = 0.0
    mono = True
    sub = styles[:60]
    rows = []
    for k in sorted(bins):
        bs = bins[k]
        r = [bg.value(b) / curve.target(b.score) for b in bs]
        vs = st.fmean(bg.value(b) for b in bs) / curve.v_starter
        rs = []
        for b in bs[:120]:
            for sty in sub[:10]:
                rs.append(bg.value(b, sty) / bg.value(bg.starter_bag(), sty))
        med = st.median(rs)
        mono &= vs > prev
        prev = vs
        lo = 1200 + 200 * k
        rows.append((lo, vs, med))
        print(f"| {lo}-{lo + 199} | {len(bs)} | {st.fmean(r):.3f} | {q(r, .05):.3f} | {q(r, .95):.3f} | {vs:.2f} | {med:.2f} |")
    print(f"\nBin means rise at every step: {mono}.")
    # smoothness: every score step of 10 should change the reference value by 1%
    errs = [abs(math.log(bg.value(b) / curve.target(b.score))) for b in bags]
    print(f"Reference value within 1% of target: {pct(sum(e < 0.01 for e in errs) / len(errs))}; "
          f"within 3%: {pct(sum(e < 0.03 for e in errs) / len(errs))}; worst {100 * max(errs):.1f}%.")
    rhos = []
    for sty in styles[:200]:
        pick = bags[:1500]
        rhos.append(spearman([b.score for b in pick], [bg.value(b, sty) for b in pick]))
    print(f"Rank correlation of value with score under random playstyles: median {st.median(rhos):.3f}, "
          f"p5 {q(rhos, .05):.3f}, min {min(rhos):.3f}.\n")
    return bags, rows


# ---------------------------------------------------------------- 2. class pairs

def class_pools(rng, curve, mean, per_class):
    """per_class bags for each class, with scores from the score curve at `mean`
    restricted to the class's band (inverse CDF), so rare classes fill too."""
    nd = st.NormalDist(mean, bg.SCORE_SD)
    pools = {}
    for c in CLASSES:
        lo, hi = band(c)
        a, b = nd.cdf(lo), nd.cdf(min(hi, bg.GenConfig().score_max))
        pools[c] = [bg.generate(int(min(max(nd.inv_cdf(a + (b - a) * rng.random()), lo), hi - 1)), rng, curve)
                    for _ in range(per_class)]
    return pools


def class_pairs(rng, pools, styles, trials):
    print("## 2. Higher class against lower class\n")
    print(f"Each cell: P(a random bag of the row's class gives more value than a random bag of the "
          f"column's class) for the same random playstyle; {trials} pairs per cell. Scores inside a class "
          f"follow the Night 3 curve.\n")
    vals = {c: [[bg.value(b, s) for b in pools[c]] for s in styles] for c in CLASSES}
    print("| Higher \\ lower | " + " | ".join(NAMES[c] for c in CLASSES[:-1]) + " |")
    print("|---|" + "---|" * (len(CLASSES) - 1))
    by_gap = {}
    for i, hi in enumerate(CLASSES[1:], start=1):
        cells = []
        for j, lo in enumerate(CLASSES[:-1]):
            if j >= i:
                cells.append("")
                continue
            win = 0
            for _ in range(trials):
                k = rng.randrange(len(styles))
                a = rng.randrange(len(pools[hi]))
                b = rng.randrange(len(pools[lo]))
                win += vals[hi][k][a] > vals[lo][k][b]
            p = win / trials
            by_gap.setdefault(i - j, []).append(p)
            cells.append(pct(p))
        print(f"| {NAMES[hi]} | " + " | ".join(cells) + " |")
    print()
    for g in sorted(by_gap):
        print(f"- {g} class{'es' if g > 1 else ''} up: lowest {pct(min(by_gap[g]))}, mean {pct(st.fmean(by_gap[g]))}")
    # strictly worse: a higher-class bag below a lower-class bag for every playstyle
    print("\nStrictly worse: share of random pairs (one class apart) where the higher-class bag is worth "
          "less than the lower-class bag for every one of the playstyles; and whether the median bag of "
          "each class beats the median bag of the class below for every playstyle.\n")
    print("| Pair | Pairs strictly worse | Median beats median, all playstyles |")
    print("|---|---|---|")
    for i in range(1, len(CLASSES)):
        hi, lo = CLASSES[i], CLASSES[i - 1]
        worse = 0
        trials = 3000
        for _ in range(trials):
            a_ = rng.randrange(len(pools[hi]))
            b_ = rng.randrange(len(pools[lo]))
            worse += all(vals[hi][k][a_] < vals[lo][k][b_] for k in range(len(styles)))
        med = all(st.median(vals[hi][k]) > st.median(vals[lo][k]) for k in range(len(styles)))
        print(f"| {NAMES[hi]} over {NAMES[lo]} | {100 * worse / trials:.1f}% | {'yes' if med else 'no'} |")
    print()
    # what each class looks like
    print("What each class's bags look like (Night 3 drops):\n")
    print("| Class | Score band | 1 / 2 / 3 dice | Cooldown median (p10-p90) | Blanks per die | Faces with 2+ commons | Bags with a rare |")
    print("|---|---|---|---|---|---|---|")
    for c in CLASSES:
        bs = pools[c]
        lo, hi = band(c)
        nd = [sum(1 for b in bs if len(b.dice) == k) / len(bs) for k in (1, 2, 3)]
        cds = [b.cooldown for b in bs]
        blanks = st.fmean(sum(1 for f in d if not f) for b in bs for d in b.dice)
        faces = [f for b in bs for d in b.dice for f in d if f]
        big = sum(1 for f in faces if bg.face_total(f) >= 2) / len(faces)
        rare = sum(1 for b in bs if any(bg.die_has_rare(d) for d in b.dice)) / len(bs)
        top = f"{hi - 1}" if hi <= bg.GenConfig().score_max else "up"
        print(f"| {NAMES[c]} | {lo}-{top} | {pct(nd[0])} / {pct(nd[1])} / {pct(nd[2])} | {st.median(cds):.1f} s "
              f"({q(cds, .1):.1f}-{q(cds, .9):.1f}) | {blanks:.1f} | {pct(big)} | {pct(rare)} |")
    print()
    # trading: the same bag in different hands
    ratios = []
    sb = bg.starter_bag()
    for _ in range(4000):
        c = rng.choice(CLASSES)
        j = rng.randrange(len(pools[c]))
        party = rng.sample(range(len(styles)), 4)
        rel = [vals[c][k][j] / bg.value(sb, styles[k]) for k in party]
        ratios.append(max(rel) / min(rel))
    print(f"\nTrading: for a random bag and a party of 4 random playstyles, the bag is worth "
          f"(relative to each player's starter bag) {st.median(ratios):.2f}x as much to its best owner as to "
          f"its worst (median; p90 {q(ratios, .9):.2f}x).")
    # sensitivity to how different playstyles are
    print("\nSensitivity: the same pools under playstyles that differ less or more (symbol weight sd):\n")
    print("| Weight sd | 1 class up, lowest | mean | 2 classes up, lowest | mean |")
    print("|---|---|---|---|---|")
    for sd in (0.3, 0.5, 0.8, 1.1):
        sts = [random_style(rng, sd) for _ in range(60)]
        vv = {c: [[bg.value(b, s_) for b in pools[c]] for s_ in sts] for c in CLASSES}
        gaps = {}
        for i in range(1, len(CLASSES)):
            for j in range(i):
                win = 0
                for _ in range(6000):
                    k = rng.randrange(len(sts))
                    win += vv[CLASSES[i]][k][rng.randrange(len(pools[CLASSES[i]]))] > \
                        vv[CLASSES[j]][k][rng.randrange(len(pools[CLASSES[j]]))]
                gaps.setdefault(i - j, []).append(win / 6000)
        print(f"| {sd} | {pct(min(gaps[1]))} | {pct(st.fmean(gaps[1]))} | {pct(min(gaps[2]))} | {pct(st.fmean(gaps[2]))} |")
    # how much better, by playstyle
    print("\nValue of a class's bags against Hedge bags, by playstyle (median bag of each class):\n")
    print("| Class | Ref | Random styles p10 | median | p90 |")
    print("|---|---|---|---|---|")
    hedge_ref = st.median(bg.value(b) for b in pools["hedge"])
    for c in CLASSES:
        ref = st.median(bg.value(b) for b in pools[c]) / hedge_ref
        rs = [st.median(vals[c][k]) / st.median(vals["hedge"][k]) for k in range(len(styles))]
        print(f"| {NAMES[c]} | {ref:.2f} | {q(rs, .1):.2f} | {st.median(rs):.2f} | {q(rs, .9):.2f} |")
    print()
    return vals


# ---------------------------------------------------------------- 3. splits

def split_of(b: bg.Bag) -> str:
    cd = "tempo" if b.cooldown < 4.0 else ("burst" if b.cooldown >= 6.0 else "steady")
    return f"{len(b.dice)} dice, {cd}"


def splits(rng, curve, styles, per_score):
    print("## 3. Splits at equal score\n")
    print("Bags at one score, grouped by dice count and cooldown (tempo under 4 s, steady 4-6 s, burst 6 s "
          "and over). Value is relative to the mean of all bags at that score, for the same playstyle. "
          "'Best for' is the share of random playstyles for which that group has the highest mean.\n")
    out = {}
    for score in (1400, 1800, 2200):
        bags = [bg.generate(score, rng, curve) for _ in range(per_score)]
        groups = {}
        for b in bags:
            groups.setdefault(split_of(b), []).append(b)
        groups = {k: v for k, v in groups.items() if len(v) >= 30}
        rel = {k: [] for k in groups}
        best = {k: 0 for k in groups}
        slow = {k: [] for k in groups}
        fast = {k: [] for k in groups}
        for sty in styles:
            allm = st.fmean(bg.value(b, sty) for b in bags)
            means = {k: st.fmean(bg.value(b, sty) for b in v) / allm for k, v in groups.items()}
            for k, m in means.items():
                rel[k].append(m)
                (slow if sty.tau > 1.45 else fast)[k].append(m)
            best[max(means, key=means.get)] += 1
        print(f"Score {score}:\n")
        print("| Split | Bags | Ref | Random styles p10 | median | p90 | Fast players (tau < 1.45 s) | Slow players | Best for |")
        print("|---|---|---|---|---|---|---|---|---|")
        allref = st.fmean(bg.value(b) for b in bags)
        for k in sorted(groups):
            ref = st.fmean(bg.value(b) for b in groups[k]) / allref
            print(f"| {k} | {len(groups[k])} | {ref:.2f} | {q(rel[k], .1):.2f} | {st.median(rel[k]):.2f} | "
                  f"{q(rel[k], .9):.2f} | {st.fmean(fast[k]):.2f} | {st.fmean(slow[k]):.2f} | {pct(best[k] / len(styles))} |")
        print()
        out[score] = best
    return out


# ---------------------------------------------------------------- 4. drift

def starter_check(rng, curve, n):
    print("## 4a. Starter bag against Hedge drops\n")
    hs = []
    while len(hs) < n:
        sc = bg.roll_score(rng, bg.score_mean(1))
        if bg.rarity_of(sc) == "hedge":
            hs.append(bg.generate(sc, rng, curve))
    v = sorted(bg.value(b) for b in hs)
    print(f"Night 1 Hedge drops ({n}): median value / starter bag {v[len(v) // 2] / curve.v_starter:.3f}, "
          f"p10 {q(v, .1) / curve.v_starter:.3f}, p90 {q(v, .9) / curve.v_starter:.3f}. Starter bag score "
          f"{bg.GenConfig().starter_score}; median Hedge drop score "
          f"{st.median(b.score for b in hs):.0f}.\n")


def drift(rng, curve, n):
    print("## 4. Drift over a campaign\n")
    print(f"Drop rates by class from {n} rolls per row (score sd {bg.SCORE_SD:.0f}, reflected at 1200, clamped at 3400).\n")
    print("| Stage | Curve centre | " + " | ".join(NAMES[c] for c in CLASSES) + " | Median value / starter |")
    print("|---|---|" + "---|" * len(CLASSES) + "---|")
    rows = []
    stages = [(f"Night {k}", bg.score_mean(k)) for k in range(1, 6)]
    stages += [(f"Long Night wave {w}", bg.score_mean(long_night_wave=w)) for w in (0, 10, 20, 40, 80)]
    for name, mean in stages:
        cnt = {c: 0 for c in CLASSES}
        vals = []
        for _ in range(n):
            s = bg.roll_score(rng, mean)
            cnt[bg.rarity_of(s)] += 1
            vals.append(curve.target(s) / curve.v_starter)
        rows.append((name, mean, {c: cnt[c] / n for c in CLASSES}))
        print(f"| {name} | {mean:.0f} | " + " | ".join(pct(cnt[c] / n) if cnt[c] / n >= 0.005 or cnt[c] == 0
                                                    else "<1%" for c in CLASSES)
              + f" | {st.median(vals):.2f} |")
    print()
    return rows


# ---------------------------------------------------------------- 5. lever prices

BRASS = [{"force": 1}, {"force": 2}, {"motion": 1}, {"ward": 1}, {"spring": 1}, {}]


def lever_prices(rng, curve, n):
    print("## 5. Lever prices\n")
    print("Points one lever adds (1 point = +1% value at the reference playstyle). First on three "
          "reference bags of Brass dice (`force x1`; `force x2`; `motion x1`; `ward x1`; `spring x1`; "
          "`blank`), then the median over generated bags at score 1800.\n")
    cfg = bg.GenConfig()
    lp = math.log(1 + cfg.value_per_point)
    refs = {"Tempo: 1 Brass, 3.0 s": bg.Bag([[dict(f) for f in BRASS]], 3.0),
            "Steady: 2 Brass, 5.0 s": bg.Bag([[dict(f) for f in BRASS] for _ in range(2)], 5.0),
            "Burst: 3 Brass, 7.0 s": bg.Bag([[dict(f) for f in BRASS] for _ in range(3)], 7.0)}

    def levers(b):
        out = {}
        v0 = bg.value(b)
        def pts(t):
            return math.log(bg.value(t) / v0) / lp
        t = b.copy(); t.cooldown -= 1.0; out["Cooldown 1 s shorter"] = pts(t)
        t = b.copy(); t.cooldown -= 0.1; out["Cooldown 0.1 s shorter"] = pts(t)
        if len(b.dice) < 3:
            t = b.copy(); t.dice.append([dict(f) for f in b.dice[0]]); out["Extra die (a copy of die 1)"] = pts(t)
        d0 = b.dice[0]
        t = b.copy(); dd = t.dice[0]
        if any(not f for f in dd):
            j = next(k for k, f in enumerate(dd) if not f); dd[j] = {"force": 1}
            out["One less Blank (becomes `force x1`)"] = pts(t)
        t = b.copy(); dd = t.dice[0]
        k = next(k for k, f in enumerate(dd) if f.get("force") == 1); dd[k]["force"] = 2
        out["Symbol upgrade (`force x1` to `force x2`)"] = pts(t)
        t = b.copy(); dd = t.dice[0]
        k = next(k for k, f in enumerate(dd) if f == {"ward": 1}); dd[k]["motion"] = 1
        out["Extra common symbol (`ward x1` to `motion x1, ward x1`)"] = pts(t)
        t = b.copy(); dd = t.dice[0]
        k = next(k for k, f in enumerate(dd) if f.get("force") == 1); dd[k]["hook"] = 1
        out["Rare symbol (`force x1` to `force x1, hook x1`)"] = pts(t)
        return out

    table = {name: levers(b) for name, b in refs.items()}
    # generated bags: the same levers on die 1 where they apply
    gen = {}
    for _ in range(n):
        b = bg.generate(1800, rng, curve)
        v0 = bg.value(b)
        def add(k, t):
            gen.setdefault(k, []).append(math.log(bg.value(t) / v0) / lp)
        if b.cooldown - 1.0 >= cfg.cooldown_min:
            t = b.copy(); t.cooldown -= 1.0; add("Cooldown 1 s shorter", t)
            t = b.copy(); t.cooldown -= 0.1; add("Cooldown 0.1 s shorter", t)
        if len(b.dice) < 3:
            t = b.copy(); t.dice.append([dict(f) for f in b.dice[0]]); add("Extra die (a copy of die 1)", t)
        lk = {"unblank": "One less Blank (becomes `force x1`)", "bump": "Symbol upgrade (`force x1` to `force x2`)",
              "add": "Extra common symbol (`ward x1` to `motion x1, ward x1`)",
              "rare": "Rare symbol (`force x1` to `force x1, hook x1`)"}
        i = rng.randrange(len(b.dice))
        for w, lever in bg.lever_options(b, i, cfg, 1.0):
            t = b.copy(); bg.apply_lever(t, i, lever, rng, cfg); add(lk[lever], t)
    names = list(refs)
    print("| Lever | " + " | ".join(names) + " | Generated bags at 1800 (median; lever as the generator applies it) |")
    print("|---|" + "---|" * (len(names) + 1))
    for lever in table[names[-1]] | table[names[0]]:
        cells = [f"{table[nm][lever]:.1f}" if lever in table[nm] else "n/a" for nm in names]
        g = gen.get(lever)
        tail = f"{st.median(g):.1f}" if g else "n/a"
        print(f"| {lever} | " + " | ".join(cells) + f" | {tail} |")
    for nm, b in refs.items():
        print(f"\n{nm}: score {curve.score_of(bg.value(b)):.0f}.", end="")
    print("\n")


# ---------------------------------------------------------------- 6. timed check

def timed_value(bag: bg.Bag, style: bg.Style, rng: random.Random, seconds: float = 2400.0,
                dt: float = 1 / 30) -> float:
    """Event sim of one bag: the player finds a use for a face at random times (rate 1/tau);
    faces last 8 s; Blanks wait, then reroll together (0.5 s tumble) once the rest of the
    roll is spent and are picked up 0.5 s later; Doubles and Jackpot weld; the cooldown
    starts once every face is spent; a Jackpot skips it."""
    t = 0.0
    tray = []           # [expire_time, worth]
    waiting_dice = []   # dice showing a Blank
    pending = []        # [ready_time, worth]: rerolled faces, usable after the pick-up
    tumble_end = None
    total = 0.0
    next_roll = 0.0
    skip_next = False
    p_use = dt / style.tau
    w = style.weights
    while t < seconds:
        if next_roll is not None and t >= next_roll:
            faces = [rng.choice(d) for d in bag.dice]
            waiting_dice = [i for i, f in enumerate(faces) if not f]
            groups = {}
            for f in faces:
                if f:
                    k = bg.key(f) if bg.is_bright(f) else ("plain", len(groups), id(f))
                    groups.setdefault(k, []).append(f)
            tray = []
            skip_next = False
            for fs in groups.values():
                tray.append([t + bg.FACE_LIFETIME, sum(bg.worth(f, w) for f in fs)])
                skip_next |= len(fs) >= 3
            next_roll = None
        if tumble_end is not None and t >= tumble_end:
            still = []
            for i in waiting_dice:
                f = rng.choice(bag.dice[i])
                if f:
                    pending.append([t + 0.5, bg.worth(f, w)])
                else:
                    still.append(i)
            waiting_dice = still
            tumble_end = None
        for item in list(pending):
            if t >= item[0]:
                pending.remove(item)
                tray.append([t + bg.FACE_LIFETIME, item[1]])
        tray = [f for f in tray if f[0] > t]
        if tray and rng.random() < p_use:
            total += tray.pop(0)[1]
        if next_roll is None and tumble_end is None and not tray and not pending:
            if waiting_dice:
                tumble_end = t + 0.5
            else:
                next_roll = t + (0.0 if skip_next else bag.cooldown)
        t += dt
    return total / seconds


def timed_check(rng, curve, n):
    print("## 6. Analytic value against the timed sim\n")
    ratios, a_s, b_s = [], [], []
    for _ in range(n):
        b = bg.generate(rng.randint(1200, 3000), rng, curve)
        sty = random_style(rng) if rng.random() < 0.5 else bg.REF
        a = bg.value(b, sty)
        m = timed_value(b, sty, rng)
        ratios.append(m / a)
        a_s.append(a)
        b_s.append(m)
    print(f"{n} bags, half reference and half random playstyles, 2400 s each. Timed / analytic: "
          f"median {st.median(ratios):.3f}, p10 {q(ratios, .1):.3f}, p90 {q(ratios, .9):.3f}; "
          f"rank correlation {spearman(a_s, b_s):.3f}.\n")


# ---------------------------------------------------------------- charts

def charts(out_dir, bags, curve, drift_rows):
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except ImportError:
        print("matplotlib missing: no charts")
        return
    ink, grid = "#191919", "#e6e6e6"
    # categorical slots 1-6 of the dataviz reference palette, in class order
    cls_col = {"hedge": "#257de0", "tinkered": "#f47230", "hexed": "#00b894",
               "gilded": "#f2a600", "aetherbound": "#ee7fac", "eldritch": "#008a17"}
    fig, ax = plt.subplots(figsize=(8, 4.5), dpi=150)
    rng = random.Random(5)
    sb = bg.starter_bag()
    for c in CLASSES:
        pick = [b for b in bags if b.rarity == c][:2500]
        xs, ys = [], []
        for b in pick:
            sty = random_style(rng)
            xs.append(b.score)
            ys.append(bg.value(b, sty) / bg.value(sb, sty))
        ax.scatter(xs, ys, s=3, alpha=0.35, color=cls_col[c], label=NAMES[c], linewidths=0)
    xs = list(range(1200, 3001, 20))
    ax.plot(xs, [curve.target(x) / curve.v_starter for x in xs], color=ink, lw=1.2,
            label="Target (reference playstyle)")
    ax.set_xlabel("Hidden score")
    ax.set_ylabel("Value / starter bag, random playstyle (log)")
    ax.set_yscale("log")
    ticks = [0.75, 1, 1.5, 2, 3, 4, 6]
    ax.set_yticks(ticks)
    ax.set_yticklabels([f"{t:g}x" for t in ticks])
    ax.minorticks_off()
    ax.grid(color=grid, lw=0.6)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.legend(frameon=False, markerscale=4, fontsize=8)
    ax.set_title("Bag value against score: each dot one bag for one random playstyle", loc="left", fontsize=10)
    fig.tight_layout()
    fig.savefig(os.path.join(out_dir, "bag_value_score.png"))
    plt.close(fig)

    fig, ax = plt.subplots(figsize=(8, 4.5), dpi=150)
    labels = [r[0].replace("Long Night wave ", "LN ") for r in drift_rows]
    bottom = [0.0] * len(drift_rows)
    for c in CLASSES:
        h = [r[2][c] for r in drift_rows]
        ax.bar(labels, h, bottom=bottom, color=cls_col[c], label=NAMES[c], width=0.7, edgecolor="white", linewidth=1)
        bottom = [a + b for a, b in zip(bottom, h)]
    ax.set_ylabel("Share of bag drops")
    ax.tick_params(axis="x", labelsize=7)
    ax.set_ylim(0, 1)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.legend(frameon=False, fontsize=8, ncol=6, loc="upper center", bbox_to_anchor=(0.5, 1.12))
    fig.tight_layout()
    fig.savefig(os.path.join(out_dir, "bag_rarity_drift.png"))
    plt.close(fig)
    print(f"charts written to {out_dir}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bags", type=int, default=20000)
    ap.add_argument("--seed", type=int, default=7)
    ap.add_argument("--styles", type=int, default=300)
    ap.add_argument("--charts", default="")
    args = ap.parse_args()
    rng = random.Random(args.seed)
    curve = bg.Curve()
    styles = [random_style(rng) for _ in range(args.styles)]
    print(f"Starter bag (2 Cog, 3.7 s): {curve.v_starter:.3f} Force/s at the reference playstyle = score "
          f"{bg.GenConfig().starter_score}.\n")
    bags, _ = value_vs_score(rng, curve, args.bags, styles)
    pools = class_pools(rng, curve, bg.score_mean(3), max(300, args.bags // 25))
    class_pairs(rng, pools, styles[:150], 20000)
    splits(rng, curve, styles[:200], max(600, args.bags // 15))
    starter_check(rng, curve, 2000)
    rows = drift(rng, curve, 20000)
    lever_prices(rng, curve, 600)
    timed_check(rng, curve, 120)
    print("## 7. Example bags\n")
    ex = random.Random(11)
    for score in (1250, 1500, 1750, 1950, 2200, 2600):
        print(f"- {bg.fmt_bag(bg.generate(score, ex, curve))}")
    print()
    if args.charts:
        charts(args.charts, bags, curve, rows)


if __name__ == "__main__":
    main()
