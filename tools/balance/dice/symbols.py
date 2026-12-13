"""Symbol dice: exact odds and prices for docs/rules/dice.md and docs/balance.md.

Self-contained (no data/ reads). Enumerates every roll of every die and dice
group exactly, with the starter Satchel (2 Cog dice) added for card fills, and
runs a small timed model to measure what a Blank costs.

Rules modelled (docs/rules/dice.md):
- Common symbols force, motion, ward, spring; rare symbols hook, fork, poppet, key.
- Every die is a d6. No negative faces, no wild, no weights: every face is equally likely.
- A Blank waits on its die and rerolls by itself once every other face of that
  roll is spent. It never enters the Tray.
- Doubles / Jackpot: 2 / 3 identical bright faces in one roll weld into one face.
Run: python3 tools/balance/dice/symbols.py
"""
import itertools
import random
from collections import Counter
from fractions import Fraction as Fr

COMMON = ["force", "motion", "ward", "spring"]
RARE = ["hook", "fork", "poppet", "key"]
PRICE = {"force": 2.4, "motion": 1.0, "ward": 0.5, "spring": 1.0,
         "hook": 2.0, "fork": 2.0, "poppet": 1.5, "key": 1.5}
DAMAGE_PER_FORCE = 2
# Blank factor: share of face value a die keeps with blank share b
# (fitted to blank_cost() below, 1-die bag, 0.5 faces spent per second).
BLANK_A, BLANK_B = 0.15, 0.25


def face(**symbols):
    return tuple(sorted(symbols.items()))


f1, f2, f3 = face(force=1), face(force=2), face(force=3)
M, W, S = face(motion=1), face(ward=1), face(spring=1)
B = ()  # Blank: no symbols

DICE = {  # every die is a d6
    "plain": [f1, f1, f1, f2, f2, f3],
    "cog": [f1, f1, M, W, S, B],
    "brass": [f1, f2, M, W, S, B],
    "copper": [f1, f1, f2, M, W, S],
    "witchbone": [f2, f3, M, W, B, B],
    "moon": [f1, f2, M, M, W, W],
    "bent_coin": [f1, f1, f1, B, B, B],
    "clockwork": [f1, f1, M, W, S, S],
    "grapnel": [f1, f1, M, W, S, face(force=1, hook=1)],
    "fork": [f1, f2, M, W, face(force=1, fork=1), B],
    "poppet": [f1, f1, W, S, face(ward=1, poppet=1), B],
    "lockpick": [f1, f2, f2, f3, face(force=1, key=1), B],
}
assert all(len(v) == 6 for v in DICE.values())

GROUPS = {
    "Starter bag: 2 Cog": ["cog"] * 2,
    "Kitchen Witch, Pantry": ["moon"] * 3,
    "Lamplighter, Wick": ["brass", "brass", "fork"],
    "Lockkeeper, Sluice": ["copper", "copper", "grapnel"],
    "Notary, Seal": ["moon", "moon", "brass"],
    "Bellringer, Carillon": ["brass", "brass", "brass", "clockwork"],
    "Stoker, Firebox": ["witchbone", "witchbone", "cog"],
    "Affineur, Cellar": ["copper", "copper", "poppet"],
    "Scrap Shepherd, Flock": ["cog"] * 3 + ["copper"],
    "Underwriter, Ledger": ["bent_coin", "bent_coin", "moon"],
    "Half-Drowned, Undertow": ["witchbone", "witchbone", "bent_coin"],
}
SATCHEL = ["cog"] * 2


def d(f):
    return dict(f)


def force(f):
    return d(f).get("force", 0)


def is_blank(f):
    return len(f) == 0


def is_bright(f):
    s = d(f)
    return any(r in s for r in RARE) or any(s.get(c, 0) >= 2 for c in COMMON)


def has_rare(f):
    return any(r in d(f) for r in RARE)


def face_price(f):
    return sum(PRICE[k] * n for k, n in f)


def blank_share(die):
    faces = DICE[die]
    return Fr(sum(is_blank(f) for f in faces), len(faces))


def blank_factor(b):
    b = float(b)
    return 1 - BLANK_A * b - BLANK_B * b * b


def die_price(die, in_bag=False):
    faces = DICE[die]
    live = [f for f in faces if not is_blank(f)]
    m = sum(face_price(f) for f in live) / len(live)
    p = m * blank_factor(blank_share(die))
    if in_bag:
        n = len(faces)
        cnt = Counter(f for f in faces if is_bright(f))
        p += sum((c / n) ** 2 * face_price(f) for f, c in cnt.items())
    return p


def rolls(dice):
    """Exact distribution of one roll: yields (prob, faces)."""
    sets = [DICE[x] for x in dice]
    total = 1
    for s in sets:
        total *= len(s)
    for combo in itertools.product(*sets):
        yield Fr(1, total), combo


def landed(dice):
    """Like rolls(), but every Blank is replaced by its die's reroll until it lands
    a face: what the roll gives once its Blanks have rerolled."""
    sets = []
    for x in dice:
        live = [f for f in DICE[x] if not is_blank(f)]
        sets.append(live)
    total = 1
    for s in sets:
        total *= len(s)
    for combo in itertools.product(*sets):
        yield Fr(1, total), combo


def doubles(combo):
    cnt = Counter(f for f in combo if is_bright(f))
    best = max(cnt.values(), default=0)
    return best >= 2, best >= 3


def fill(faces):
    """Best single fills for common card sockets from one Tray of faces."""
    fs = [force(f) for f in faces]
    syms = [set(d(f)) for f in faces]
    has = {c: any(c in s for s in syms) for c in COMMON}
    best_f = max(fs) if fs else 0
    # Three-Course Supper: needs [F], [M], [W] from three different faces.
    supper = False
    for a, b_, c in itertools.permutations(range(len(faces)), 3):
        if "force" in syms[a] and "motion" in syms[b_] and "ward" in syms[c]:
            supper = True
            break
    return {"F": best_f > 0, "bonus": best_f * DAMAGE_PER_FORCE, "F2": best_f >= 2,
            "M": has["motion"], "W": has["ward"], "S": has["spring"], "FMW": supper}


def pct(x):
    return f"{100 * float(x):.0f}%"


def blank_cost(blank, n, dice=1, rate=0.5, T=600, seeds=6):
    """Timed model: share of usable faces a bag delivers per minute when `blank` of
    its `n` faces are Blank, against the same bag with the Blank faces removed.
    Faces last 8 s; the player spends `rate` faces per second while any wait;
    a bag reloads (4.0 s x size multiplier) once every face is spent; Blanks
    reroll (0.5 s tumble) once the rest of the roll is spent."""
    reload = {1: 4.0, 2: 3.72, 3: 3.4}[dice]

    def run(faces, seed):
        rng = random.Random(seed)
        t, dt = 0.0, 0.05
        tray, waiting, tumbling = [], [], []
        useful, acc = 0, 0.0
        next_roll = 0.0
        while t < T:
            if next_roll is not None and t >= next_roll:
                for _ in range(dice):
                    if rng.choice(faces) == "B":
                        waiting.append(1)
                    else:
                        tray.append(t + 8.0)
                        useful += 1
                next_roll = None
            for e in list(tumbling):
                if t >= e:
                    tumbling.remove(e)
                    if rng.choice(faces) == "B":
                        waiting.append(1)
                    else:
                        tray.append(t + 8.0)
                        useful += 1
            tray = [e for e in tray if e > t]
            acc = min(acc + rate * dt, 1.0)
            while acc >= 1 and tray:
                tray.pop(0)
                acc -= 1
            if not tray and not tumbling and next_roll is None:
                if waiting:
                    tumbling = [t + 0.5 for _ in waiting]
                    waiting = []
                else:
                    next_roll = t + reload
            t += dt
        return useful

    with_b = sum(run(["X"] * (n - blank) + ["B"] * blank, s) for s in range(seeds))
    without = sum(run(["X"] * (n - blank), s) for s in range(seeds))
    return with_b / without


def main():
    print("## Blank cost (timed model, 0.5 faces spent per second)\n")
    print("| Blank faces | Share | Kept, 1-die bag | Kept, 2-die bag | Formula 1 - 0.15b - 0.25b^2 |")
    print("|---|---|---|---|---|")
    for blank, n in [(1, 6), (2, 6), (3, 6), (4, 6), (5, 6)]:
        b = blank / n
        print(f"| {blank} of {n} | {b:.2f} | {blank_cost(blank, n, 1):.2f} | "
              f"{blank_cost(blank, n, 2):.2f} | {blank_factor(b):.2f} |")

    print("\n## Dice\n")
    print("| Die | Avg Force | P(Force) | P(Force 2+) | P(Motion) | P(Ward) | P(Spring) | P(rare) | P(Blank) | Price alone | Price in a bag of 2-3 |")
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    for name, faces in DICE.items():
        n = len(faces)
        p = lambda pred: Fr(sum(1 for f in faces if pred(f)), n)
        live = [f for f in faces if not is_blank(f)]
        avg = Fr(sum(force(f) for f in live), len(live))
        print(f"| {name} | {float(avg):.2f} | {pct(p(lambda f: force(f) > 0))} | "
              f"{pct(p(lambda f: force(f) >= 2))} | {pct(p(lambda f: 'motion' in d(f)))} | "
              f"{pct(p(lambda f: 'ward' in d(f)))} | {pct(p(lambda f: 'spring' in d(f)))} | "
              f"{pct(p(has_rare))} | {pct(p(is_blank))} | {die_price(name):.2f} | {die_price(name, True):.2f} |")
    print("\nAvg Force is per face that lands (a Blank rerolls until it lands one).")

    print("\n## Dice groups (one roll)\n")
    print("| Group | Avg Force | P(1+ Motion) | P(1+ Ward) | P(1+ Spring) | P(1+ rare) | P(1+ Blank) | P(Doubles) | P(Jackpot) |")
    print("|---|---|---|---|---|---|---|---|---|")
    for g, dice in GROUPS.items():
        af = sum(p * sum(force(f) for f in c) for p, c in landed(dice))
        acc = Counter()
        for p, c in rolls(dice):
            dd, jj = doubles(c)
            acc["D"] += p * dd
            acc["J"] += p * jj
            acc["B"] += p * any(is_blank(f) for f in c)
        for p, c in landed(dice):
            for k in ("motion", "ward", "spring"):
                acc[k] += p * any(k in d(f) for f in c)
            acc["rare"] += p * any(has_rare(f) for f in c)
        print(f"| {g} | {float(af):.2f} | {pct(acc['motion'])} | {pct(acc['ward'])} | "
              f"{pct(acc['spring'])} | {pct(acc['rare'])} | {pct(acc['B'])} | "
              f"{100 * float(acc['D']):.1f}% | {100 * float(acc['J']):.2f}% |")
    print("\nSymbol odds count faces after Blanks reroll; Doubles and Jackpot are judged on the first landing.")

    print("\n## Card fills (class roll + starter Satchel roll, as they first land)\n")
    print("| Class group | [F] filled | Expected bonus, +2 per Force | [F] 2+ | [M] | [W] | [S] | [F] + [M] + [W] |")
    print("|---|---|---|---|---|---|---|---|")
    for g, dice in GROUPS.items():
        if g.startswith("Starter"):
            continue
        acc = Counter()
        for p, c in rolls(dice + SATCHEL):
            r = fill([f for f in c if not is_blank(f)])
            for k, v in r.items():
                acc[k] += p * v
        print(f"| {g} | {pct(acc['F'])} | {float(acc['bonus']):.2f} | {pct(acc['F2'])} | "
              f"{pct(acc['M'])} | {pct(acc['W'])} | {pct(acc['S'])} | {pct(acc['FMW'])} |")

    sup = Counter()
    for p, c in rolls(GROUPS["Kitchen Witch, Pantry"]):
        sup["x"] += p * fill(list(c))["FMW"]
    print(f"\nThree-Course Supper from one Pantry roll alone: {pct(sup['x'])}")

    print("\n## Price examples\n")
    ex = {
        "Stan's example: force x1; force x1; motion x1; blank x3": [f1, f1, M, B, B, B],
        "force x3 (2); blank (4)": [f3, f3, B, B, B, B],
        "force x3 (3); blank (3)": [f3, f3, f3, B, B, B],
        "force x2 (3); force x3 (3)": [f2, f2, f2, f3, f3, f3],
        "force x2 (2); motion x1 (2); spring x1 (2)": [f2, f2, M, M, S, S],
    }
    for k, faces in ex.items():
        DICE["_x"] = faces
        print(f"| {k} | {die_price('_x'):.2f} | {die_price('_x', True):.2f} |")
    del DICE["_x"]


if __name__ == "__main__":
    main()
