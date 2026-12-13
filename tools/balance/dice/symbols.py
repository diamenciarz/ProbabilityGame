"""Symbol dice: exact odds and prices for docs/rules/dice.md and docs/balance.md.

Self-contained (no data/ reads). Enumerates every roll of every die and dice
group exactly, with the starter Satchel (2 Cog d4) added for card fills.
Dice carry no elements: cards state their own.
Run: python3 tools/balance/dice/symbols.py
"""
import itertools
from collections import Counter
from fractions import Fraction as Fr

RARE = ["hook", "fork", "ratchet", "poppet", "key"]
PRICE = {"force": 2.4, "motion": 1.0, "ward": 0.5, "star": 3.0,
         "blank": 0.0, "crack": -1.5,
         "hook": 2.0, "fork": 2.0, "ratchet": 1.5, "poppet": 1.5, "key": 1.5}
DAMAGE_PER_FORCE = 2


def face(**symbols):
    return tuple(sorted(symbols.items()))


f1, f2, f3 = face(force=1), face(force=2), face(force=3)
M, W = face(motion=1), face(ward=1)
S, B, C = face(star=1), face(blank=1), face(crack=1)

DICE = {
    "plain_d6": [f1, f1, f1, f2, f2, f3],
    "cog_d4": [f1, f1, M, W],
    "brass_d6": [f1, f1, f2, M, W, B],
    "copper_d8": [f1, f1, f1, f2, f2, M, W, C],
    "witchbone_d10": [f1, f2, f2, f3, f3, M, W, S, C, C],
    "moon_d12": [f1, f1, f1, f2, f2, f3, M, M, W, W, S, C],
    "bent_coin_d2": [S, C],
    "grapnel_d6": [f1, f1, f1, M, W, face(force=1, hook=1)],
    "fork_d8": [f1, f1, f2, f2, M, W, face(force=1, fork=1), C],
    "clockwork_d6": [f1, f1, f1, M, W, face(ratchet=1)],
    "poppet_d6": [f1, f1, f1, W, W, face(poppet=1)],
    "lockpick_d8": [f1, f1, f2, f2, f3, M, C, face(force=1, key=1)],
}

GROUPS = {
    "Starter bag: 2 Cog d4": ["cog_d4"] * 2,
    "Kitchen Witch, Pantry": ["moon_d12"] * 3,
    "Lamplighter, Wick": ["brass_d6", "brass_d6", "fork_d8"],
    "Lockkeeper, Sluice": ["copper_d8", "copper_d8", "grapnel_d6"],
    "Notary, Seal": ["moon_d12", "moon_d12", "brass_d6"],
    "Bellringer, Carillon": ["brass_d6", "brass_d6", "brass_d6", "clockwork_d6"],
    "Stoker, Firebox": ["witchbone_d10", "witchbone_d10", "cog_d4"],
    "Affineur, Cellar": ["copper_d8", "copper_d8", "poppet_d6"],
    "Scrap Shepherd, Flock": ["cog_d4"] * 3 + ["copper_d8"],
    "Underwriter, Ledger": ["bent_coin_d2", "bent_coin_d2", "moon_d12"],
    "Half-Drowned, Undertow": ["witchbone_d10", "witchbone_d10", "bent_coin_d2"],
}
SATCHEL = ["cog_d4"] * 2


def d(f):
    return dict(f)


def force(f):
    return d(f).get("force", 0)


def has(f, s):
    return s in d(f)


def is_rare(f):
    return any(r in d(f) for r in RARE)


def force_in_socket(f):
    """Force a face gives an [F] socket: its Force, or 1 for a Star."""
    return force(f) or (1 if has(f, "star") else 0)


def bright(f):
    """A face that can make Doubles: a rare symbol, or 2+ Force."""
    return is_rare(f) or force(f) >= 2


def price(f):
    return sum(PRICE[s] * n for s, n in f)


def rolls(group):
    lists = [DICE[x] for x in group]
    n = 1
    for faces in lists:
        n *= len(faces)
    p = Fr(1, n)
    for combo in itertools.product(*lists):
        yield p, combo


def die_row(name):
    fs = DICE[name]
    n = len(fs)
    mean = sum(price(f) for f in fs) / n
    pairs = Counter(f for f in fs if bright(f))
    in_bag = mean + PRICE["star"] * sum((c / n) ** 2 for c in pairs.values())
    share = lambda test: sum(1 for f in fs if test(f)) / n
    return {
        "force": sum(force(f) for f in fs) / n,
        "p_force": share(lambda f: force(f) > 0),
        "p_f2": share(lambda f: force(f) >= 2),
        "p_motion": share(lambda f: has(f, "motion")),
        "p_ward": share(lambda f: has(f, "ward")),
        "p_star": share(lambda f: has(f, "star")),
        "p_crack": share(lambda f: has(f, "crack")),
        "p_rare": share(is_rare),
        "alone": mean, "in_bag": in_bag,
    }


def group_row(group):
    s = Counter()
    for p, c in rolls(group):
        s["force"] += p * sum(force(f) for f in c)
        s["motion"] += p * any(has(f, "motion") for f in c)
        s["ward"] += p * any(has(f, "ward") for f in c)
        s["star"] += p * any(has(f, "star") for f in c)
        s["crack"] += p * any(has(f, "crack") for f in c)
        s["rare"] += p * any(is_rare(f) for f in c)
        top = max(Counter(f for f in c if bright(f)).values(), default=0)
        s["dbl"] += p * (top == 2)
        s["jack"] += p * (top >= 3)
    return {k: float(v) for k, v in s.items()}


def can_fill(faces, needs):
    """True if distinct faces can fill every needed socket (F, M, W); a Star fills any one."""
    fits = {"F": lambda f: force(f) > 0, "M": lambda f: has(f, "motion"), "W": lambda f: has(f, "ward")}
    for perm in itertools.permutations(range(len(faces)), len(needs)):
        if all(fits[k](faces[i]) or has(faces[i], "star") for k, i in zip(needs, perm)):
            return True
    return False


def fill_row(group):
    """One class roll plus one starter Satchel roll in the Tray, best faces used."""
    s = Counter()
    for p, c in rolls(group + SATCHEL):
        best = max(force_in_socket(f) for f in c)
        s["f"] += p * (best > 0)
        s["bonus"] += p * DAMAGE_PER_FORCE * best
        s["f2"] += p * (max(force(f) for f in c) >= 2)
        s["m"] += p * any(has(f, "motion") or has(f, "star") for f in c)
        s["w"] += p * any(has(f, "ward") or has(f, "star") for f in c)
        s["fmw"] += p * can_fill(c, ["F", "M", "W"])
    return {k: float(v) for k, v in s.items()}


def recipe_class_only():
    """Three-Course Supper (needs [F], [M], [W]) from one Pantry roll alone."""
    return float(sum(p for p, c in rolls(GROUPS["Kitchen Witch, Pantry"]) if can_fill(c, ["F", "M", "W"])))


def pct(x, nd=0):
    return f"{100 * x:.{nd}f}%"


def main():
    print("## Dice\n")
    print("| Die | Avg Force | P(Force) | P(Force 2+ face) | P(Motion) | P(Ward) | P(Star) | P(Crack) | P(rare) | Price alone | Price in a bag of 2-3 |")
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    for name in DICE:
        r = die_row(name)
        print(f"| {name} | {r['force']:.2f} | {pct(r['p_force'])} | {pct(r['p_f2'])} | {pct(r['p_motion'])} | "
              f"{pct(r['p_ward'])} | {pct(r['p_star'])} | {pct(r['p_crack'])} | {pct(r['p_rare'])} | "
              f"{r['alone']:.2f} | {r['in_bag']:.2f} |")
    print("\n## Dice groups (one roll)\n")
    print("| Group | Avg Force | P(1+ Motion) | P(1+ Ward) | P(1+ Star) | P(1+ Crack) | P(1+ rare) | P(Doubles) | P(Jackpot) |")
    print("|---|---|---|---|---|---|---|---|---|")
    for name, g in GROUPS.items():
        r = group_row(g)
        print(f"| {name} | {r['force']:.2f} | {pct(r['motion'])} | {pct(r['ward'])} | {pct(r['star'])} | "
              f"{pct(r['crack'])} | {pct(r['rare'])} | {pct(r['dbl'], 1)} | {pct(r['jack'], 2)} |")
    print("\n## Card fills (one class roll + one starter Satchel roll)\n")
    print("| Group | [F] filled | Expected bonus, +2 per Force | [F] 2+ | [M] | [W] | [F] + [M] + [W] |")
    print("|---|---|---|---|---|---|---|")
    for name, g in GROUPS.items():
        if name.startswith("Starter"):
            continue
        r = fill_row(g)
        print(f"| {name} | {pct(r['f'])} | {r['bonus']:.2f} | {pct(r['f2'])} | {pct(r['m'])} | {pct(r['w'])} | {pct(r['fmw'])} |")
    print(f"\nThree-Course Supper from one Pantry roll alone: {pct(recipe_class_only())}")


if __name__ == "__main__":
    main()
