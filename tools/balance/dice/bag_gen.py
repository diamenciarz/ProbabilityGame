"""Dice bag value model and bag generator (docs/rules/dice.md sections 3.1 and 8).

This is the reference implementation the game's generator follows. Standard
library only. bag_rarity_sim.py runs the Monte Carlo checks on it.

Value model
-----------
A bag's value is its expected useful symbols per second, in Force units:

    V = Q / T
    Q = sum over dice of q_i x kept           symbols one cycle delivers
    q_i = mean worth of die i's non-Blank faces (a Blank rerolls until it lands one)
    T = C + H + R x t_round - P_double x tau - P_jackpot x C
    H = min(n tau, 8 + ...)                   time the player takes to spend n faces
    R = E[max_i G_i]                          expected Blank reroll rounds,
                                              G_i ~ Geometric(Blank share of die i)

C is the bag's cooldown, tau the player's seconds per face (how quickly they find
a use for one), t_round the time one reroll round costs (0.5 s tumble + 0.5 s to
pick the face up again). A face lasts 8 s in the Tray, so faces beyond 8 / tau
in one roll are lost. A Doubles weld saves one face's handling; a Jackpot skips
the next cooldown.

A face's worth is the sum of its symbols' weights x counts. The reference
weights are the symbol prices of docs/rules/dice.md divided by Force's price.
A playstyle is a set of weights plus a tau.

Score, points and generation
----------------------------
    points = (score - 1000) / 10
    V_target(score) = V_1000 x 1.01 ^ points      (each point = +1% value)
    V_1000 = V(starter bag) / 1.01 ^ 30           (the starter bag scores 1300)

generate(score) builds a bag whose reference value lands on V_target, so every
point is worth the same whatever it buys. Prices are marginal: a lever costs
the points it adds, log(V_after / V_before) / log(1.01).
"""
from __future__ import annotations

import math
import random
from dataclasses import dataclass, field

COMMON = ["force", "motion", "ward", "spring"]
RARE = ["hook", "fork", "poppet", "key"]
SYMBOL_PRICE = {"force": 2.4, "motion": 1.0, "ward": 0.5, "spring": 1.0,
                "hook": 2.0, "fork": 2.0, "poppet": 1.5, "key": 1.5}
REF_WEIGHTS = {k: v / SYMBOL_PRICE["force"] for k, v in SYMBOL_PRICE.items()}

FACE_LIFETIME = 8.0
TAU_REF = 1.5          # seconds per face, reference playstyle
T_ROUND = 1.0          # 0.5 s tumble + 0.5 s pick-up per Blank reroll round
BRIGHT_MIN = 2


# ---------------------------------------------------------------- configuration

@dataclass
class GenConfig:
    score_min: int = 1200               # no drop is below this (0.91 x the starter bag)
    score_max: int = 3400
    score_per_point: float = 10.0
    value_per_point: float = 0.01        # +1% value rate per point
    starter_score: int = 1310
    cooldown_min: float = 2.5
    cooldown_max: float = 9.0
    # class curves (score, value), straight lines between points:
    cooldown_curve: tuple = ((1200, 6.3), (2050, 4.0), (2800, 3.8))   # median cooldown, s
    cooldown_jitter: float = 0.22         # lognormal sd around the curve
    cooldown_fit: float = 0.15            # the final fit may move the cooldown this share
    blank_curve: tuple = ((1200, 2.3), (2050, 0.0))                   # mean Blanks per die
    blank_jitter: float = 0.6
    cooldown_step: float = 0.1
    blank_max: int = 4                   # per die; at least 2 faces always land
    face_count_max: int = 3              # common symbols on one face, all kinds
    rare_faces_max: int = 1              # per die
    dice_weights: tuple = (0.3, 0.4, 0.3)   # 1, 2, 3 dice
    theme_weights: tuple = (0.4, 0.2, 0.2, 0.2)  # force, motion, ward, spring
    mono_theme: float = 0.6               # chance every die of a bag shares one theme
    die_focus_alpha: float = 1.2          # Dirichlet: low = one star die
    lever_weights: tuple = (3.0, 1.0)     # symbol upgrade, extra common symbol
    rare_weight_low: float = 0.25         # rare lever weight at score 1300 ...
    rare_weight_high: float = 1.5         # ... and at 2300 and above
    tolerance: float = 0.004              # land within 0.4% of the target value


@dataclass
class Style:
    weights: dict
    tau: float


REF = Style(dict(REF_WEIGHTS), TAU_REF)


@dataclass
class Bag:
    dice: list                      # list of dice; a die is 6 faces; a face is a dict symbol -> count
    cooldown: float
    score: int = 0
    rarity: str = ""
    class_cooldown: float = 0.0     # the cooldown drawn from the class curve, before the fit
    themes: list = field(default_factory=list)

    def copy(self) -> "Bag":
        return Bag([[dict(f) for f in d] for d in self.dice], self.cooldown, self.score,
                   self.rarity, self.class_cooldown, list(self.themes))


# ---------------------------------------------------------------- value model

def worth(face: dict, w: dict) -> float:
    return sum(w[s] * c for s, c in face.items())


def is_bright(face: dict) -> bool:
    return any(s in RARE for s in face) or any(c >= BRIGHT_MIN for s, c in face.items() if s in COMMON)


def key(face: dict) -> tuple:
    return tuple(sorted(face.items()))


def expected_rounds(blank_shares: list) -> float:
    """E[max_i G_i], G_i the number of Blank landings of die i before a face."""
    total = 0.0
    for r in range(1, 60):
        term = 1.0
        for p in blank_shares:
            term *= 1.0 - p ** r
        total += 1.0 - term
        if 1.0 - term < 1e-7:
            break
    return total


def weld_odds(dice: list) -> tuple:
    """P(at least one Doubles), P(Jackpot) on the first landing."""
    n = len(dice)
    if n < 2:
        return 0.0, 0.0
    probs = []
    for d in dice:
        p = {}
        for f in d:
            if f and is_bright(f):
                p[key(f)] = p.get(key(f), 0.0) + 1 / 6
        probs.append(p)
    pairs = []
    for i in range(n):
        for j in range(i + 1, n):
            pairs.append(sum(v * probs[j].get(k, 0.0) for k, v in probs[i].items()))
    p_double = 1.0
    for x in pairs:
        p_double *= 1.0 - x
    p_double = 1.0 - p_double
    p_jack = 0.0
    if n == 3:
        p_jack = sum(v * probs[1].get(k, 0.0) * probs[2].get(k, 0.0) for k, v in probs[0].items())
    return p_double, p_jack


def value(bag: Bag, style: Style = REF, t_round: float = T_ROUND) -> float:
    n = len(bag.dice)
    tau = style.tau
    q = 0.0
    shares = []
    for d in bag.dice:
        live = [f for f in d if f]
        q += sum(worth(f, style.weights) for f in live) / len(live)
        shares.append((6 - len(live)) / 6)
    usable = min(float(n), FACE_LIFETIME / tau + 0.5)   # faces spent before they expire
    kept = usable / n
    handling = usable * tau
    p_double, p_jack = weld_odds(bag.dice)
    rounds = expected_rounds(shares)
    t = bag.cooldown + handling + rounds * t_round - p_double * tau - p_jack * bag.cooldown
    return q * kept / t


# ---------------------------------------------------------------- score curve

class Curve:
    def __init__(self, cfg: GenConfig = GenConfig()):
        self.cfg = cfg
        self.v_starter = value(starter_bag())
        self.v1000 = self.v_starter / (1 + cfg.value_per_point) ** (
            (cfg.starter_score - 1000) / cfg.score_per_point)

    def points(self, score: float) -> float:
        return (score - 1000) / self.cfg.score_per_point

    def target(self, score: float) -> float:
        return self.v1000 * (1 + self.cfg.value_per_point) ** self.points(score)

    def score_of(self, v: float) -> float:
        return 1000 + self.cfg.score_per_point * math.log(v / self.v1000) / math.log(
            1 + self.cfg.value_per_point)


def starter_bag() -> Bag:
    cog = [{"force": 1}, {"force": 1}, {"motion": 1}, {"ward": 1}, {"spring": 1}, {}]
    return Bag([[dict(f) for f in cog] for _ in range(2)], 3.7, rarity="hedge")


# ---------------------------------------------------------------- rarity classes

# (id, name, lowest score); a bag's class is the last row whose lowest score it reaches.
RARITY = [
    ("hedge", "Hedge", 0),
    ("tinkered", "Tinkered", 1400),
    ("hexed", "Hexed", 1650),
    ("gilded", "Gilded", 1850),
    ("aetherbound", "Aetherbound", 2050),
    ("eldritch", "Eldritch", 2400),
]


def rarity_of(score: float) -> str:
    out = RARITY[0][0]
    for rid, _, lo in RARITY:
        if score >= lo:
            out = rid
    return out


# ---------------------------------------------------------------- drift

def score_mean(night: int = 1, long_night_wave: int | None = None) -> float:
    """Centre of the score curve. Campaign Nights 1-5, or the Long Night by wave."""
    if long_night_wave is not None:
        return min(1750 + 12 * long_night_wave, 2700)
    return 1350 + 100 * (night - 1)


SCORE_SD = 300.0


def roll_score(rng: random.Random, mean: float, cfg: GenConfig = GenConfig(), bonus: float = 0.0) -> int:
    """Normal around the curve centre; a roll under score_min is reflected above it
    (no pile of floor bags), a roll over score_max is clamped."""
    s = rng.gauss(mean + bonus, SCORE_SD)
    if s < cfg.score_min:
        s = cfg.score_min + (cfg.score_min - s)
    return int(round(min(s, cfg.score_max)))


# ---------------------------------------------------------------- generator

def base_die(theme: str, rng: random.Random, blanks: int = 2) -> list:
    """A plain die of its theme: theme, theme, two other commons, theme, a third
    common, in that order, with the last `blanks` faces Blank."""
    others = [c for c in COMMON if c != theme]
    rng.shuffle(others)
    faces = [{theme: 1}, {theme: 1}, {others[0]: 1}, {others[1]: 1}, {theme: 1}, {others[2]: 1}]
    for k in range(blanks):
        faces[5 - k] = {}
    return faces


def face_total(f: dict) -> int:
    return sum(c for s, c in f.items() if s in COMMON)


def die_has_rare(d: list) -> bool:
    return any(s in RARE for f in d for s in f)


def lever_options(bag: Bag, i: int, cfg: GenConfig, rare_w: float) -> list:
    """Upgrade levers available on die i: (weight, name)."""
    d = bag.dice[i]
    opts = []
    if any(f and face_total(f) < cfg.face_count_max for f in d):
        opts.append((cfg.lever_weights[0], "bump"))
        opts.append((cfg.lever_weights[1], "add"))
    if not die_has_rare(d) and any(f for f in d):
        opts.append((rare_w, "rare"))
    return opts


def apply_lever(bag: Bag, i: int, lever: str, rng: random.Random, cfg: GenConfig) -> None:
    d = bag.dice[i]
    theme = bag.themes[i]
    if lever == "unblank":
        # the Blank becomes a copy of a face at or above the die's mean worth,
        # so removing a Blank never lowers what the die lands
        j = next(k for k, f in enumerate(d) if not f)
        live = [f for f in d if f]
        mean = sum(worth(f, REF_WEIGHTS) for f in live) / len(live)
        good = [f for f in live if worth(f, REF_WEIGHTS) >= mean - 1e-9]
        src = min(good, key=lambda f: (worth(f, REF_WEIGHTS), key(f)))
        d[j] = {s_: c for s_, c in src.items() if s_ in COMMON} or {theme: 1}
    elif lever == "bump":
        cands = [k for k, f in enumerate(d) if f and face_total(f) < cfg.face_count_max]
        theme_c = [k for k in cands if theme in d[k]]
        k = rng.choice(theme_c if theme_c and rng.random() < 0.7 else cands)
        f = d[k]
        commons = [s for s in f if s in COMMON]
        sym = theme if theme in f else (max(commons, key=lambda s: f[s]) if commons else theme)
        f[sym] = f.get(sym, 0) + 1
    elif lever == "add":
        cands = [k for k, f in enumerate(d) if f and face_total(f) < cfg.face_count_max]
        k = rng.choice(cands)
        f = d[k]
        missing = [c for c in COMMON if c not in f] or COMMON
        sym = theme if theme in missing and rng.random() < 0.5 else rng.choice(missing)
        f[sym] = f.get(sym, 0) + 1
    elif lever == "rare":
        cands = [k for k, f in enumerate(d) if f]
        # a rare shares its face with a common symbol, best on a face of the theme
        theme_c = [k for k in cands if theme in d[k]]
        k = rng.choice(theme_c or cands)
        d[k][rng.choice(RARE)] = 1
    elif lever == "weaken":   # sell: one count off the die's strongest face
        live = [k for k, f in enumerate(d) if f]
        k = max(live, key=lambda k: worth(d[k], REF_WEIGHTS))
        f = d[k]
        rares = [s_ for s_ in f if s_ in RARE]
        sym = rares[0] if rares else max((s_ for s_ in f), key=lambda s_: REF_WEIGHTS[s_])
        f[sym] -= 1
        if f[sym] == 0:
            del f[sym]
        if f and face_total(f) == 0:   # a rare never stands alone
            f.clear()


def set_cooldown(bag: Bag, c: float, cfg: GenConfig) -> None:
    bag.cooldown = round(min(max(c, cfg.cooldown_min), cfg.cooldown_max), 1)


def curve_at(points: tuple, score: float) -> float:
    if score <= points[0][0]:
        return points[0][1]
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        if score <= x1:
            return y0 + (y1 - y0) * (score - x0) / (x1 - x0)
    return points[-1][1]


def tune_cooldown(bag: Bag, goal: float, cfg: GenConfig, lo: float | None = None,
                  hi: float | None = None) -> None:
    """Move the cooldown in 0.1 s steps (within lo-hi) to bring the reference value nearest goal."""
    lo = cfg.cooldown_min if lo is None else max(cfg.cooldown_min, round(lo, 1))
    hi = cfg.cooldown_max if hi is None else min(cfg.cooldown_max, round(hi, 1))
    # value is monotonic decreasing in cooldown: bisection on 0.1 s grid
    steps = int(round((hi - lo) / cfg.cooldown_step))
    a, b = 0, steps
    def v_at(k):
        bag.cooldown = round(lo + k * cfg.cooldown_step, 1)
        return value(bag)
    while b - a > 1:
        m = (a + b) // 2
        if v_at(m) >= goal:
            a = m
        else:
            b = m
    best = min((a, b), key=lambda k: abs(math.log(v_at(k) / goal)))
    v_at(best)


def generate(score: int, rng: random.Random, curve: Curve, cfg: GenConfig = GenConfig()) -> Bag:
    goal = curve.target(score)
    n = rng.choices([1, 2, 3], weights=cfg.dice_weights)[0]
    if rng.random() < cfg.mono_theme:
        themes = rng.choices(COMMON, weights=cfg.theme_weights, k=1) * n
    else:
        themes = rng.choices(COMMON, weights=cfg.theme_weights, k=n)

    # 1. Class shape: Blanks per die and cooldown follow the score's class curves.
    m = curve_at(cfg.blank_curve, score)
    blanks = [0 if m <= 0 else min(cfg.blank_max, max(0, round(m + rng.gauss(0, cfg.blank_jitter))))
              for _ in range(n)]
    c0 = curve_at(cfg.cooldown_curve, score) * math.exp(rng.gauss(0, cfg.cooldown_jitter))
    c0 = min(max(round(c0, 1), cfg.cooldown_min), cfg.cooldown_max)
    bag = Bag([base_die(t, rng, k) for t, k in zip(themes, blanks)], c0, score, rarity_of(score), c0, themes)
    # A bag only gets as many dice as its score can pay for.
    while len(bag.dice) > 1 and value(bag) > goal:
        bag.dice.pop()
        bag.themes.pop()
    n = len(bag.dice)

    # 2. Dice: buy face levers until the goal is reached, die chosen by focus share.
    focus = [rng.gammavariate(cfg.die_focus_alpha, 1.0) for _ in range(n)]
    t = min(max((score - 1300) / 1000, 0.0), 1.0)
    rare_w = cfg.rare_weight_low + (cfg.rare_weight_high - cfg.rare_weight_low) * t
    fails = 0
    while value(bag) < goal * (1 - cfg.tolerance) and fails < 12:
        i = rng.choices(range(len(bag.dice)), weights=focus)[0]
        opts = lever_options(bag, i, cfg, rare_w)
        if not opts:
            focus[i] = 0.0
            if not any(focus):
                if len(bag.dice) >= 3:
                    break
                # every face is full: the bag takes another die (no Blanks this high)
                th = rng.choices(COMMON, weights=cfg.theme_weights)[0]
                bag.dice.append(base_die(th, rng, 0))
                bag.themes.append(th)
                focus.append(1.0)
            continue
        lever = rng.choices([o[1] for o in opts], weights=[o[0] for o in opts])[0]
        trial = bag.copy()
        apply_lever(trial, i, lever, rng, cfg)
        if value(trial) <= goal * (1 + cfg.tolerance):
            bag = trial
            fails = 0
        else:
            fails += 1

    # 3. Close the last gap: the cooldown may move cooldown_fit either way; then promote
    # weak commons to Force (under the goal) or take a count off the strongest face (over
    # it). A step is kept only if it brings the value nearer the goal. Last, the cooldown
    # may use its whole range.
    lo, hi = c0 * (1 - cfg.cooldown_fit), c0 * (1 + cfg.cooldown_fit)
    tune_cooldown(bag, goal, cfg, lo, hi)
    for _ in range(150):
        v = value(bag)
        if abs(math.log(v / goal)) <= cfg.tolerance:
            break
        trial = bag.copy()
        if v < goal:
            if not promote(trial, rng):
                break
        else:
            i = rng.randrange(len(trial.dice))
            strongest = max((f for f in trial.dice[i] if f), key=lambda f: worth(f, REF_WEIGHTS))
            if sum(strongest.values()) <= 1:
                if all(sum(max((f for f in d if f), key=lambda f: worth(f, REF_WEIGHTS)).values()) <= 1
                       for d in trial.dice):
                    break
                continue
            apply_lever(trial, i, "weaken", rng, cfg)
        tune_cooldown(trial, goal, cfg, lo, hi)
        if abs(math.log(value(trial) / goal)) < abs(math.log(v / goal)):
            bag = trial
    if abs(math.log(value(bag) / goal)) > cfg.tolerance:
        tune_cooldown(bag, goal, cfg)
    for d in bag.dice:   # face order: strongest first, Blanks last
        d.sort(key=lambda f: (-worth(f, REF_WEIGHTS), key(f)))
    return bag


def promote(bag: Bag, rng: random.Random) -> bool:
    """Swap one count of the weakest common symbol on a random face for Force."""
    cands = [(REF_WEIGHTS[s_], k, f, s_) for k, d in enumerate(bag.dice) for f in d
             for s_ in f if s_ in COMMON and s_ != "force"]
    if not cands:
        return False
    low = min(c[0] for c in cands)
    _, _, f, s_ = rng.choice([c for c in cands if c[0] == low])
    f[s_] -= 1
    if f[s_] == 0:
        del f[s_]
    f["force"] = f.get("force", 0) + 1
    return True


def check_legal(bag: Bag, cfg: GenConfig = GenConfig()) -> list:
    errs = []
    if not 1 <= len(bag.dice) <= 3:
        errs.append("dice count")
    if not cfg.cooldown_min - 1e-9 <= bag.cooldown <= cfg.cooldown_max + 1e-9:
        errs.append("cooldown")
    for d in bag.dice:
        if len(d) != 6:
            errs.append("not a d6")
        if sum(1 for f in d if not f) > cfg.blank_max:
            errs.append("blanks")
        if not any(d):
            errs.append("all blank")
        for f in d:
            if face_total(f) > cfg.face_count_max:
                errs.append("face count")
            if any(s in RARE for s in f) and face_total(f) == 0:
                errs.append("rare alone")
        if sum(1 for f in d if any(s in RARE for s in f)) > cfg.rare_faces_max:
            errs.append("rare faces")
    return errs


def fmt_face(f: dict) -> str:
    if not f:
        return "blank"
    order = COMMON + RARE
    return ", ".join(f"{s} x{c}" for s, c in sorted(f.items(), key=lambda kv: order.index(kv[0])))


def fmt_bag(bag: Bag) -> str:
    dice = " | ".join("; ".join(fmt_face(f) for f in d) for d in bag.dice)
    return f"{bag.rarity} {bag.score}: {len(bag.dice)} dice, {bag.cooldown:.1f} s: {dice}"


if __name__ == "__main__":
    curve = Curve()
    rng = random.Random(1)
    print(f"starter value {curve.v_starter:.3f} Force/s, V(1000) {curve.v1000:.3f}")
    for s in (1000, 1300, 1500, 1700, 1900, 2100, 2500, 3000):
        b = generate(s, rng, curve)
        print(f"{fmt_bag(b)}  -> V {value(b):.3f} (target {curve.target(s):.3f})")
