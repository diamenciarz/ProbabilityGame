"""Probability Game balance simulator (Monte Carlo, event driven, 30 Hz clock).

Models docs/rules/core-rules.md section 16 ("Starting numbers"). Pure Python 3 + stdlib.
Everything is integer ticks (30 per second). All randomness comes from one
random.Random per fight, seeded from (base_seed, fight_index), so runs are deterministic.

The board is abstract (no hex geometry); see docs/balance.md "Assumptions".
"""
import random

TICK = 30
BELL = 4 * TICK
FACE_LIFE = 8 * TICK
AIM = 1 * TICK


def S(x):
    return int(round(x * TICK))


# ---------------------------------------------------------------- dice
DICE = {
    'cog': [('M',), ('W',), ('P', 1), ('P', 2)],
    'brass': [('P', 1), ('P', 2), ('P', 3), ('X',), ('W',), ('B',)],
    'copper': [('P', 1), ('P', 2), ('P', 3), ('P', 4), ('X',), ('X',), ('M',), ('C',)],
    'witch': [('P', 2), ('P', 3), ('P', 4), ('P', 5), ('P', 6), ('X',), ('X',), ('S',), ('C',), ('C',)],
    'moon': [('P', 1), ('P', 2), ('P', 3), ('P', 4), ('P', 5), ('P', 6), ('X',), ('X',), ('X',), ('X',), ('S',), ('C',)],
    'bent': [('S',), ('C',)],
}

# ---------------------------------------------------------------- classes (section 16 + overview.md)
CLASSES = {
    'Kitchen Witch': dict(hp=22, tray=8, dice=[('moon', 'Milk'), ('moon', 'Cheese'), ('moon', 'Ferment')], cd=5.0,
                          arts=['Ladle Lob', 'Jab'], rites=['Simmer', 'Brace'], calls=['Three-Course Supper', 'Construct']),
    'Lamplighter': dict(hp=18, tray=6, dice=[('brass', 'Gaslight')] * 2 + [('copper', 'Steam')], cd=5.0,
                        arts=['Arc the Wick', 'Jab'], rites=['Pilot Flame', 'Brace'], calls=['Light a Lamp', 'Construct']),
    'Lockkeeper': dict(hp=22, tray=6, dice=[('copper', 'Brine'), ('copper', 'Rust'), ('cog', None)], cd=5.0,
                       arts=['Open the Sluice', 'Jab'], rites=['High Water', 'Brace'], calls=['Rusted Lock Gate', 'Construct']),
    'Notary': dict(hp=18, tray=6, dice=[('moon', 'Ink')] * 2 + [('brass', 'Brine')], cd=5.0,
                   arts=['Amend the Clause', 'Quill Flick'], rites=['Binding Contract', 'Brace'], calls=['Countersigned', 'Construct']),
    'Bellringer': dict(hp=20, tray=6, dice=[('brass', 'Milk')] * 2 + [('brass', 'Gaslight'), ('cog', None)], cd=6.0,
                       arts=['Toll', 'Jab'], rites=['Change-Ringing', 'Brace'], calls=['Early Bell', 'Construct']),
    'Stoker': dict(hp=28, tray=6, dice=[('witch', 'Steam')] * 2 + [('cog', None)], cd=5.0,
                   arts=['Shovel', 'Jab'], rites=['Banked Coals', 'Brace'], calls=['Blow the Valve', 'Construct']),
    'Affineur': dict(hp=24, tray=6, dice=[('copper', 'Cheese')] * 2 + [('brass', 'Brine')], cd=5.0,
                     arts=['Bowl', 'Jab'], rites=['Aged Rind', 'Brace'], calls=['Roll Out a Wheel', 'Construct']),
    'Scrap Shepherd': dict(hp=18, tray=6, dice=[('cog', None)] * 3 + [('copper', 'Rust')], cd=6.0,
                           arts=['Whistle', 'Jab'], rites=['Flocking', 'Brace'], calls=['Wind a Lamb', 'Construct']),
    'Underwriter': dict(hp=18, tray=6, dice=[('bent', None)] * 2 + [('moon', 'Ink')], cd=5.0,
                        arts=['Adjust the Odds', 'Jab'], rites=['Policy', 'Brace'], calls=['Double or Nothing', 'Construct']),
    'Half-Drowned': dict(hp=24, tray=6, dice=[('witch', 'Ink'), ('witch', 'Ferment'), ('bent', None)], cd=5.0,
                         arts=['Grasp of the Deep', 'Jab'], rites=['Let It In', 'Brace'], calls=['Spore Bloom', 'Construct']),
}
CLASS_NAMES = list(CLASSES)
DRAW_PILES = {'arts': ['Lunge', 'Lunge', 'Heavy Swing', 'Heavy Swing'],
              'rites': ['Second Wind', 'Second Wind', 'Keen Eye', 'Keen Eye'],
              'calls': ['Brass Hound', 'Brass Hound', 'Flash Powder', 'Flash Powder']}

# ---------------------------------------------------------------- monsters (section 16.6)
MTYPES = {
    #            hp  threat canal dmg  p_close p_dodge
    'Spawnling': (5, 1, True, 2, 0.90, 0.85),
    'Citizen': (9, 2, False, 3, 0.60, 0.70),
    'Lamprey': (14, 3, True, 4, 0.90, 0.60),
    'Choir': (10, 3, True, 3, 0.70, 0.80),
    'Abbess': (24, 6, False, 6, 0.60, 0.90),
}
COMBOS = {frozenset(p): n for p, n in [
    (('Brine', 'Steam'), 'SaltCrust'), (('Brine', 'Rust'), 'Pitting'), (('Brine', 'Ferment'), 'Pickling'),
    (('Cheese', 'Milk'), 'Slumber'), (('Cheese', 'Steam'), 'Fondue'), (('Cheese', 'Rust'), 'BlueVein'),
    (('Milk', 'Steam'), 'Froth'), (('Milk', 'Ferment'), 'Souring'), (('Steam', 'Gaslight'), 'Limelight'),
    (('Ink', 'Rust'), 'IronGall'), (('Ink', 'Gaslight'), 'Shadowplay'), (('Ink', 'Ferment'), 'SepiaBloom'),
    (('Gaslight', 'Ferment'), 'SpiritFlare')]}
STATUS_OF = {'Brine': 'salted', 'Cheese': 'curdled', 'Milk': 'lulled', 'Steam': 'pressure', 'Ink': 'blotted',
             'Rust': 'corr', 'Gaslight': 'exposed', 'Ferment': 'prov'}

# ---------------------------------------------------------------- tunable abstraction parameters
PARAMS = dict(
    max_intents_per_hero=3,   # doc 11: no hero faces more than 3 live intents
    p_ally_in_flower=0.5,     # marked/flower intents also cover each other hero with this probability
    p_cluster_extra=0.3,      # marked cluster covers each other hero with this probability
    near2_extra=0.5,          # radius-2 effects also reach each non-adjacent contact monster with this probability
    adj_cap=3,                # adjacent-AoE cap
    r2_cap=4, r3_cap=6,
    line_hits=(1, 2),         # units on a lamp line / sluice line: 1 or 2
    p_canal=0.35,             # a pushed unit has a canal behind it
    p_bump=0.25,              # a pushed unit bumps something
    p_lamb_die=0.10,          # per Bell per lamb
    p_revive=0.85, revive_ticks=S(6), bleed_ticks=3 * BELL,
    p_rot=0.85,               # Blot / redirect rotates the intent off the hero
    bowl_dist=(2, 5),
    max_time=S(600),
)


class Mon:
    def __init__(s, typ, surf_bell, hpmul=1.0):
        hp, thr, canal, dmg, pc, pd = MTYPES[typ]
        s.typ = typ; s.hp = s.maxhp = int(round(hp * hpmul)); s.canal = canal; s.dmg = dmg
        s.p_close = pc; s.p_dodge = pd
        s.surf_bell = surf_bell; s.surfaced = False; s.alive = True; s.contact = False
        s.exposed = 0; s.exp_owner = None; s.corr = 0; s.corr_owner = None; s.pressure = 0
        s.salted = 0; s.prov = 0; s.prov_owner = None; s.curdled = 0
        s.intent = None; s.snap_last = -9; s.bound = None; s.bound_owner = None
        s.last_hit_t = -999; s.last_hit_h = None; s.redirect_by = None; s.target = None


class Intent:
    __slots__ = ('m', 'tgt', 'dmg', 'kind', 'due_bell', 'tick', 'reacted', 'canceled', 'lulled', 'main')

    def __init__(s, m, tgt, dmg, kind, due_bell=None, tick=None, main=True):
        s.m = m; s.tgt = tgt; s.dmg = dmg; s.kind = kind; s.due_bell = due_bell; s.tick = tick
        s.reacted = False; s.canceled = False; s.lulled = False; s.main = main


class Group:
    def __init__(s, kind, cores, draws, rng, use_draws):
        s.kind = kind; s.core = list(cores); s.ready = 0; s.ready_since = 0
        s.pile = list(draws) if use_draws else []
        rng.shuffle(s.pile)
        s.discard = []; s.slot = None


class Hero:
    def __init__(s, w, i, cname, policy, hpmul):
        sp = CLASSES[cname]
        s.w = w; s.i = i; s.cls = cname; s.sp = sp; s.policy = policy
        s.maxhp = int(round(sp['hp'] * hpmul)); s.hp = s.maxhp
        s.tray = []; s.tray_cap = sp['tray']
        s.dice_ready = 0; s.sat_ready = 0; s.step_ready = 0
        s.ward = 0; s.rind = 0; s.rind_owner = None
        s.down = False; s.ghost = False; s.revive_tick = None; s.bleed_tick = None
        s.last_breath = (w.n == 1)
        s.reduce = 0; s.reduce_bells = 0; s.heal_bells = 0; s.keen_bells = 0
        s.cdboost_bells = 0
        s.groups = {}
        s.busy_until = 0
        s.dmg = 0.0; s.support = 0.0; s.healed = 0.0; s.taken = 0.0; s.absorbed = 0.0; s.rind_ally_absorbed = 0.0
        s.hits_aimed = 0; s.hits_avoided = 0; s.crack_n = 0; s.rolls = 0; s.faces_rolled = 0; s.faces_lost = 0
        s.boiler = 0; s.corruption = 0; s.possess = False
        s.lamps = []; s.pilot_bells = 0; s.lambs = []; s.flock_bells = 0; s.wheels = 2; s.wheel_back = []
        s.policy_bells = 0; s.policy_ally = None; s.policy_used_bell = -1
        s.gifted = 0; s.stars_made = 0; s.group_ready_log = {}
        s.star_reserve = 1 if cname in ('Kitchen Witch', 'Notary', 'Half-Drowned') else 0
        s.ff_dmg = 0.0
        s.turn_stars = 0; s.turn_bell = -1
        s.uptime_busy = 0

    # -- tray helpers
    def add_face(s, f, t):
        s.tray.append((f[0], f[1] if len(f) > 1 else None, t + FACE_LIFE))
        while len(s.tray) > s.tray_cap:
            s.tray.pop(0); s.faces_lost += 1

    def count(s, k, v=None):
        return sum(1 for f in s.tray if f[0] == k and (v is None or f[1] == v))

    def star_ok(s):
        return s.count('S') > s.star_reserve

    def peek_pip(s):
        best = 0
        for f in s.tray:
            if f[0] == 'P' and f[1] > best:
                best = f[1]
        if best < 4 and s.star_ok():
            best = 4
        return best

    def take_pip(s):
        bi, bv = -1, 0
        for j, f in enumerate(s.tray):
            if f[0] == 'P' and f[1] > bv:
                bi, bv = j, f[1]
        if bv < 4 and s.star_ok():
            for j, f in enumerate(s.tray):
                if f[0] == 'S':
                    bi, bv = j, 4; break
        if bi < 0:
            return 0
        s.tray.pop(bi)
        return bv

    def take_k(s, k, v=None):
        for j, f in enumerate(s.tray):
            if f[0] == k and (v is None or f[1] == v):
                s.tray.pop(j); return f
        return None

    def essences(s):
        return [f[1] for f in s.tray if f[0] == 'E']

    def take_e(s, elem=None, star=True):
        """Take an essence of elem (any if None); falls back to a Star if allowed. Returns element or None."""
        for j, f in enumerate(s.tray):
            if f[0] == 'E' and (elem is None or f[1] == elem):
                s.tray.pop(j); return f[1]
        if star and elem is not None and s.count('S') > 0:
            s.take_k('S'); return elem
        return None

    def has_e(s, elem=None, star=True):
        if any(f[0] == 'E' and (elem is None or f[1] == elem) for f in s.tray):
            return True
        return bool(star and elem is not None and s.count('S') > 0)

    def alive(s):
        return not s.down and not s.ghost

    def cd_ticks(s, secs):
        mult = 1.25 if s.cdboost_bells > 0 else 1.0
        return max(1, int(round(secs * TICK / mult)))

    def group_ready_in(s, kind, t):
        g = s.groups[kind]
        return max(0, g.ready - t)


class World:
    def __init__(s, classes, policy, seed, cfg=None):
        s.cfg = dict(draws=True, invuln=False, fathom=0)
        if cfg:
            s.cfg.update(cfg)
        s.P = PARAMS
        s.rng = random.Random(seed)
        s.n = len(classes)
        s.t = 0; s.bell_idx = -1; s.next_bell = 0
        s.policy = policy
        hpmul = 1.25 if s.n == 1 else 1.0
        s.heroes = [Hero(s, i, c, policy, hpmul) for i, c in enumerate(classes)]
        s.mons = []
        s.build_encounter()
        s.intents = []
        s.summons = []   # dict(h, bells, dmg, kind)
        s.effects = []   # dict(h, bells, fn)
        s.done = False; s.win = False; s.end_tick = None
        s.log_intents = 0; s.log_avoided = 0
        s.stat_turnabout = 0
        s.combos = {}

    # -- encounter (section 16.6)
    def build_encounter(s):
        n = s.n
        budget = int(round(18 * (0.25 + 0.75 * n) * s.cfg.get('budget_mult', 1.0)))
        abbess = 1 if n >= 3 else 0
        rest = budget - 6 * abbess
        mix = [('Spawnling', 8), ('Citizen', 2), ('Lamprey', 1), ('Choir', 1)]
        scale = rest / 18.0
        counts = {}
        used = 0
        for typ, c in mix:
            k = int(round(c * scale))
            counts[typ] = k; used += k * MTYPES[typ][1]
        while used < rest:
            counts['Spawnling'] += 1; used += 1
        while used > rest and counts['Spawnling'] > 0:
            counts['Spawnling'] -= 1; used -= 1
        types = [t for t, c in counts.items() for _ in range(c)]
        s.rng.shuffle(types)
        fmul = 1 + 0.1 * s.cfg['fathom']
        elite_mul = (0.5 + 0.5 * n)
        total_thr = used + 6 * abbess
        present = 0.4 * total_thr
        mons = []
        acc = 0; later = []
        for typ in types:
            if acc < present:
                mons.append(Mon(typ, 0, fmul)); acc += MTYPES[typ][1]
            else:
                later.append(typ)
        if abbess:
            later.append('Abbess')
        s.rng.shuffle(later)
        for j, typ in enumerate(later):
            b = 1 + (j * 10) // max(1, len(later))
            mons.append(Mon(typ, b, fmul * (elite_mul if typ == 'Abbess' else 1.0)))
        s.mons = mons
        s.total_hp = sum(m.maxhp for m in mons)

    # -- draws
    def draw(s, g):
        if g.slot is not None:
            return
        if not g.pile:
            g.pile = g.discard; g.discard = []; s.rng.shuffle(g.pile)
        if g.pile:
            g.slot = g.pile.pop()

    def hand(s, g):
        return g.core + ([g.slot] if g.slot is not None else [])

    # -- queries
    def live_heroes(s):
        return [h for h in s.heroes if h.alive()]

    def pool(s, h, melee):
        return [m for m in s.mons if m.alive and m.surfaced and (m.contact or not melee)]

    def near(s, h):
        return [m for m in s.mons if m.alive and m.surfaced and m.contact and (m.target is h or m.target is None)]

    def near2(s, h, cap):
        base = s.near(h)
        ids = set(id(m) for m in base)
        extra = [m for m in s.mons if m.alive and m.surfaced and m.contact and id(m) not in ids
                 and s.rng.random() < s.P['near2_extra']]
        al = base + extra
        if len(al) > cap:
            al = s.rng.sample(al, cap)
        return al

    def pick_target(s, h, melee):
        p = s.near(h) if melee else s.pool(h, False)
        if melee and not p:
            p = []
        if not p:
            return None
        return min(p, key=lambda m: (m.hp - (3 if m.exposed else 0) + m.corr * -1, m.surf_bell))

    def credit(s, h, amt, support=False):
        if h is None:
            return
        if support:
            h.support += amt
        else:
            h.dmg += amt

    # -- damage to a monster. src is the hero credited (None for environment).
    def hit(s, m, amt, src, kind='hit', t=None, bind=True):
        if not m.alive or amt <= 0:
            return 0
        t = s.t if t is None else t
        if src is not None and kind == 'hit':
            if src.keen_bells > 0:
                amt += 1
        parts = [(src, amt, False)]
        if m.corr > 0:
            parts.append((m.corr_owner, m.corr, True))
        if m.exposed:
            parts.append((m.exp_owner, 3, True)); m.exposed = 0
        if m.salted and m.canal:
            parts.append((src, 1, False))
        if kind == 'hit' and src is not None and s.n > 1:
            if m.last_hit_h is not None and m.last_hit_h is not src and t - m.last_hit_t <= TICK:
                parts.append((src, 2, False))
        if src is not None:
            m.last_hit_t = t; m.last_hit_h = src
        total = 0
        rem = m.hp
        for who, a, is_bonus in parts:
            d = min(rem, a)
            if d <= 0:
                break
            rem -= d; total += d
            if who is not None:
                if is_bonus and who is not src:
                    who.support += d
                else:
                    who.dmg += d
                if src is not None and src.cdboost_bells > 0 and who is src and not is_bonus:
                    pass
        m.hp -= total
        if src is not None and src.cdboost_bells > 0:
            for b in s.heroes:
                pass
        s._bellringer_credit(src, total)
        if m.hp <= 0:
            s.kill(m, src)
        elif bind and m.bound is not None and m.bound.alive and m.bound_owner is not None and kind != 'bind':
            s.hit(m.bound, total, m.bound_owner, kind='bind', bind=False)
        return total

    def _bellringer_credit(s, src, total):
        if src is None or src.cdboost_bells <= 0:
            return
        for b in s.heroes:
            if b.cls == 'Bellringer' and b is not src and b.alive():
                b.support += 0.2 * total

    def kill(s, m, src):
        m.alive = False
        if m.intent is not None:
            for it in s.intents:
                if it.m is m:
                    it.canceled = True
        if m.prov > 0:
            stacks = m.prov
            for o in s.rng.sample([x for x in s.mons if x.alive and x.surfaced and x.contact], min(2, len([x for x in s.mons if x.alive and x.surfaced and x.contact]))):
                s.hit(o, stacks, m.prov_owner, kind='burst')
            if m.prov_owner is not None:
                for hh in s.heroes:
                    if hh.heal_bells < 0:
                        pass
                for hh in s.heroes:
                    if hh.cls == 'Half-Drowned' and hh.alive() and getattr(hh, 'letin', 0) > 0 and s.rng.random() < 0.7:
                        s.heal(hh, 1, hh)
            m.prov = 0
        for hh in s.heroes:
            pass
        if all(not x.alive for x in s.mons):
            s.done = True; s.win = True; s.end_tick = s.t

    def heal(s, h, amt, src):
        if not h.alive() or amt <= 0:
            return
        a = min(amt, h.maxhp - h.hp)
        h.hp += a
        if a > 0:
            src.healed += a

    # -- statuses & combos
    def apply_elem(s, h, m, elem, stacks=1, t=None):
        if not m.alive:
            return
        for other in ('Brine', 'Cheese', 'Milk', 'Steam', 'Ink', 'Rust', 'Gaslight', 'Ferment'):
            combo = COMBOS.get(frozenset((elem, other)))
            if not combo or other == elem:
                continue
            if s._has_status(m, other):
                s._fire_combo(h, m, combo, elem, other)
                return
        s._set_status(h, m, elem, stacks)

    def _has_status(s, m, el):
        st = STATUS_OF[el]
        if st in ('lulled', 'blotted'):
            return False
        return bool(getattr(m, st) if st != 'corr' else m.corr)

    def _set_status(s, h, m, elem, stacks):
        st = STATUS_OF[elem]
        if st == 'salted':
            m.salted = 2
        elif st == 'curdled':
            m.curdled = 1
        elif st == 'lulled':
            for it in s.intents:
                if it.m is m and not it.canceled and not it.lulled and it.kind != 'snap':
                    it.lulled = True
                    if it.due_bell is not None:
                        it.due_bell += 1
                    break
        elif st == 'pressure':
            m.pressure += stacks
            if m.pressure >= 4:
                m.pressure = 0
                s.hit(m, 4, h, kind='vent', bind=False)
        elif st == 'blotted':
            s.redirect(m, h, s.P['p_rot'] * 0.8)
        elif st == 'corr':
            m.corr = min(3, m.corr + stacks); m.corr_owner = h
        elif st == 'exposed':
            m.exposed = 2; m.exp_owner = h
        elif st == 'prov':
            m.prov = min(6, m.prov + stacks); m.prov_owner = h

    def _clear(s, m, el):
        st = STATUS_OF[el]
        setattr(m, st, 0)

    def _fire_combo(s, h, m, combo, a, b):
        s.combos[combo] = s.combos.get(combo, 0) + 1
        if combo in ('Pitting', 'BlueVein'):
            m.corr = 3; m.corr_owner = h
            if combo == 'BlueVein':
                m.curdled = 2
        elif combo == 'Pickling':
            s.hit(m, max(2, m.prov), h, kind='combo', bind=False); s._clear(m, 'Ferment') if False else None
        elif combo == 'Slumber':
            for it in s.intents:
                if it.m is m and not it.canceled:
                    it.canceled = True
            m.curdled = 0
        elif combo == 'Froth':
            m.pressure = 0; s.hit(m, 4, h, kind='vent', bind=False)
        elif combo == 'Souring':
            m.prov = min(6, m.prov + 2); m.prov_owner = h; m.curdled = 2
        elif combo == 'Limelight':
            m.pressure = 0; s.hit(m, 4, h, kind='vent', bind=False)
            for o in s.rng.sample([x for x in s.mons if x.alive and x.contact and x is not m], 0) if False else []:
                pass
            for o in [x for x in s.mons if x.alive and x.contact and x is not m][:2]:
                o.exposed = 2; o.exp_owner = h
        elif combo == 'IronGall':
            m.redirect_by = h
        elif combo == 'Shadowplay':
            s.redirect(m, h, 0.95)
        elif combo == 'SepiaBloom':
            for o in [x for x in s.mons if x.alive and x.contact and x is not m][:2]:
                s.redirect(o, h, 0.6)
        elif combo == 'SpiritFlare':
            s.burst(m, h)
        elif combo == 'SaltCrust' or combo == 'Fondue':
            m.curdled = 1
        # consume the matching status
        other = b
        if combo in ('Pitting', 'BlueVein'):
            pass
        elif combo in ('Slumber', 'Souring', 'Pickling', 'SaltCrust', 'Fondue', 'Limelight', 'Froth', 'IronGall', 'Shadowplay', 'SepiaBloom', 'SpiritFlare'):
            if combo in ('Souring', 'Pickling'):
                pass
            elif combo == 'IronGall':
                pass
            else:
                try:
                    st = STATUS_OF[other]
                    if st in ('exposed', 'curdled', 'salted'):
                        setattr(m, st, 0)
                except Exception:
                    pass

    def burst(s, m, h):
        if m.prov > 0:
            stacks = m.prov; m.prov = 0
            cands = [x for x in s.mons if x.alive and x.surfaced and x.contact and x is not m]
            for o in s.rng.sample(cands, min(2, len(cands))):
                s.hit(o, stacks, h, kind='burst')

    # -- redirect an intent (Blot, Amend, Countersigned, Shadowplay)
    def redirect(s, m, h, p):
        its = [it for it in s.intents if it.m is m and not it.canceled and it.main and it.tgt is not None]
        if not its:
            return False
        it = its[0]
        if s.rng.random() > p:
            return False
        others = [x for x in s.mons if x.alive and x.surfaced and x is not m and x.contact]
        # the intent is rotated off the target hero; it lands on another monster if one is in the new shape
        for x in s.intents:
            if x.m is m and not x.canceled:
                x.canceled = True
        if others and s.rng.random() < 0.7:
            o = s.rng.choice(others)
            s.hit(o, it.dmg, h, kind='redirect', bind=False)
            s.turnabout()
        return True

    def turnabout(s):
        s.stat_turnabout += 1
        for hh in s.heroes:
            if not hh.alive():
                continue
            if hh.turn_bell != s.bell_idx:
                hh.turn_bell = s.bell_idx; hh.turn_stars = 0
            if hh.turn_stars < 2:
                hh.turn_stars += 1
                hh.add_face(('S',), s.t)

    # -- damage to a hero
    def hurt(s, h, amt, t, attacker=None):
        if not h.alive() or amt <= 0:
            return
        a = amt
        if h.reduce_bells > 0:
            a = max(0, a - h.reduce)
        tot_absorb = amt - a
        w = min(h.ward, a); h.ward -= w; a -= w; tot_absorb += w
        r = min(h.rind, a); h.rind -= r; a -= r; tot_absorb += r
        if r > 0 and h.rind_owner is not None and h.rind_owner is not h:
            h.rind_owner.support += r
        h.absorbed += tot_absorb
        if a > 0 and h.cls == 'Underwriter':
            pass
        s._policy_trigger(h, a)
        if a > 0:
            h.hp -= a; h.taken += a
        if h.cls == 'Stoker' and a > 0:
            h.boiler += a + (1 if h.banked_bells > 0 else 0)
            if h.boiler >= 10:
                s.stoker_overheat(h)
        if s.cfg['invuln']:
            if h.hp < 1:
                h.hp = 1
            return
        if h.hp <= 0:
            s.go_down(h, t)

    def stoker_overheat(s, h):
        for m in s.near2(h, s.P['adj_cap']) if False else s.near(h)[:s.P['adj_cap']]:
            s.hit(m, 6, h, kind='overheat', bind=False)
        h.boiler = 0
        s.hurt(h, 3, s.t)

    def _policy_trigger(s, h, a):
        if a <= 0:
            return
        for u in s.heroes:
            if u.cls == 'Underwriter' and u.policy_bells > 0 and u.policy_ally is h and u.policy_used_bell != s.bell_idx and u.alive():
                u.policy_used_bell = s.bell_idx
                h.add_face(('S',), s.t); u.add_face(('E', 'Ink'), s.t)
                if h is not u:
                    u.gifted += 1
                u.stars_made += 1

    def go_down(s, h, t):
        if h.last_breath:
            h.last_breath = False; h.hp = 8
            for g in h.groups.values():
                g.ready = t
            h.dice_ready = t; h.sat_ready = t
            for m in s.near(h):
                pass
            return
        h.down = True; h.tray = []
        allies = [x for x in s.heroes if x.alive() and x is not h]
        h.bleed_tick = t + s.P['bleed_ticks']
        h.revive_tick = None
        if allies and s.rng.random() < s.P['p_revive']:
            h.revive_tick = t + s.P['revive_ticks']
        if not any(x.alive() for x in s.heroes):
            s.done = True; s.win = False; s.end_tick = t


# ====================================================================== cards
class Card:
    def __init__(s, name, grp, cd, estmax, fn, draw=False):
        s.name = name; s.grp = grp; s.cd = cd; s.estmax = estmax; s.fn = fn; s.draw = draw


CARDS = {}


def card(name, grp, cd, estmax, draw=False):
    def deco(fn):
        CARDS[name] = Card(name, grp, cd, estmax, fn, draw)
        return fn
    return deco


def strike(w, h, play, base, melee, pip=True, ne=0, only=None, bonus=0, push=False):
    m = w.pick_target(h, melee)
    if m is None:
        return 0.0
    p = h.peek_pip() if pip else 0
    avail = [e for e in h.essences() if only is None or e == only]
    k = min(ne, len(avail))
    est = base + bonus + p + 1.5 * k
    if play:
        d = base + bonus + (h.take_pip() if pip else 0)
        w.hit(m, d, h)
        for _ in range(k):
            el = None
            for e in h.essences():
                if only is not None and e != only:
                    continue
                if any(w._has_status(m, o) and frozenset((e, o)) in COMBOS for o in STATUS_OF):
                    el = e; break
            if el is None:
                el = only if only else None
            e = h.take_e(el, star=False) if el else h.take_e(None, star=False)
            if e:
                w.apply_elem(h, m, e, 1)
    return est


@card('Jab', 'arts', 3.0, 7)
def _jab(w, h, play):
    return strike(w, h, play, 2 + h.corruption // 2, True)


@card('Lunge', 'arts', 3.0, 8, True)
def _lunge(w, h, play):
    return strike(w, h, play, 3 + h.corruption // 2, True)


@card('Heavy Swing', 'arts', 5.0, 10, True)
def _hs(w, h, play):
    return strike(w, h, play, 5 + h.corruption // 2, True)


@card('Quill Flick', 'arts', 2.5, 6)
def _qf(w, h, play):
    return strike(w, h, play, 2, False, ne=1)


@card('Shovel', 'arts', 3.0, 9)
def _shovel(w, h, play):
    st = h.count('E', 'Steam')
    est = strike(w, h, play, 3, True, ne=0)
    if est > 0 and play and st:
        m = w.pick_target(h, True)
        if m:
            h.take_k('E', 'Steam'); w.apply_elem(h, m, 'Steam', 2)
    return est + (1.5 if st else 0)


@card('Ladle Lob', 'arts', 3.0, 8)
def _ladle(w, h, play):
    ne = 2
    if h.group_ready_in('calls', w.t) <= 5 * TICK and len(set(h.essences())) < 3:
        ne = 0
    return strike(w, h, play, 2, False, ne=ne)


@card('Grasp of the Deep', 'arts', 4.0, 12)
def _grasp(w, h, play):
    est = strike(w, h, play, 3 + h.corruption // 2, False, ne=0)
    if est > 0 and play and h.count('E', 'Ink'):
        pass
    return est


@card('Arc the Wick', 'arts', 4.0, 16)
def _arc(w, h, play):
    if not h.lamps:
        return 0.0
    pool = w.pool(h, True)
    if not pool:
        return 0.0
    p = h.peek_pip()
    k = min(len(pool), 2)
    tg = sorted(pool, key=lambda m: m.hp)[:k]
    est = sum(2 + p + (3 if m.exposed else 0) for m in tg)
    if play:
        d = 2 + h.take_pip()
        gas = h.take_e('Gaslight', star=False)
        n = 1 + (1 if (len(pool) > 1 and w.rng.random() < 0.5) else 0)
        for m in sorted(pool, key=lambda m: m.hp)[:n]:
            w.hit(m, d, h)
            if gas:
                m.exposed = 2; m.exp_owner = h
    return est


@card('Open the Sluice', 'arts', 4.0, 6)
def _sluice(w, h, play):
    pool = w.near2(h, 2) if play else w.near(h)[:2]
    if not pool:
        return 0.0
    mo = h.count('M')
    est = 0.0
    for m in pool:
        est += (0 if m.canal else 3 * w.P['p_canal']) + w.P['p_bump'] * (1 + mo)
    if play:
        if mo:
            h.take_k('M')
        brine = h.take_e('Brine', star=False)
        for m in pool:
            if w.rng.random() < min(1.0, w.P['p_canal'] + 0.15 * mo) and not m.canal:
                w.hit(m, 3, h, kind='push', bind=False)
            elif w.rng.random() < w.P['p_bump']:
                w.hit(m, 1 + mo, h, kind='bump', bind=False)
            if brine:
                m.salted = 2
    return est


@card('Amend the Clause', 'arts', 5.0, 10)
def _amend(w, h, play):
    if not h.has_e('Ink'):
        return 0.0
    its = [it for it in w.intents if not it.canceled and it.main and it.tgt is not None and it.m.alive and it.kind != 'snap']
    if not its or len([x for x in w.mons if x.alive and x.surfaced]) < 2:
        return 0.0
    it = max(its, key=lambda i: i.dmg)
    est = 1.8 * it.dmg
    if play:
        h.take_e('Ink')
        p = 0.95 if h.peek_pip() >= 4 else w.P['p_rot']
        w.redirect(it.m, h, p)
    return est


@card('Toll', 'arts', 5.0, 8)
def _toll(w, h, play):
    pool = w.near2(h, w.P['r2_cap']) if play else w.near(h)[:w.P['r2_cap']]
    if not pool:
        return 0.0
    big = h.peek_pip() >= 4
    milk = h.has_e('Milk', star=False)
    est = len(pool) * 1.0 + (2.0 * len(pool) if milk else 0)
    if play:
        if big:
            h.take_pip()
            pool = w.near2(h, w.P['r3_cap'])
        mk = h.take_e('Milk', star=False)
        for m in pool:
            w.hit(m, 1, h)
            if mk:
                w._set_status(h, m, 'Milk', 1)
    return est


@card('Whistle', 'arts', 3.0, 3)
def _whistle(w, h, play):
    idle = [l for l in h.lambs if not l['eng']]
    if not idle:
        return 0.0
    if play:
        for l in idle:
            l['eng'] = True
        if h.count('M'):
            h.take_k('M')
    return 0.8 * len(idle)


@card('Bowl', 'arts', 4.0, 12)
def _bowl(w, h, play):
    if h.wheels_adj <= 0:
        return 0.0
    m = w.pick_target(h, False)
    if m is None:
        return 0.0
    d = w.rng.randint(*w.P['bowl_dist']) if play else 3.5
    p = h.peek_pip()
    est = 3 + d + p
    if play:
        h.wheels_adj -= 1
        h.wheel_back.append(w.t + int(1.5 * d * TICK))
        w.hit(m, 3 + d + h.take_pip(), h)
        m.curdled = 1
    return est


@card('Adjust the Odds', 'arts', 3.0, 4)
def _adjust(w, h, play):
    ncr = h.count('C')
    allies = [a for a in w.heroes if a is not h and a.alive()]
    if ncr:
        if play:
            for j, f in enumerate(h.tray):
                if f[0] == 'C':
                    h.tray[j] = ('S', None, f[2]); h.stars_made += 1; break
        return 3.2
    if allies and h.count('S') > 0:
        if play:
            tgt = min(allies, key=lambda a: a.count('S'))
            h.take_k('S'); tgt.add_face(('S',), w.t); h.gifted += 1
        return 2.5
    return 0.0


# -- rites
@card('Brace', 'rites', 8.0, 6)
def _brace(w, h, play):
    if h.reduce_bells > 0:
        return 0.0
    hits = min(3, max(1, len(w.near(h))))
    if play:
        h.reduce = 1; h.reduce_bells = 2
    return 1.6 * hits * 0.8


@card('Second Wind', 'rites', 8.0, 7, True)
def _sw(w, h, play):
    if h.reduce_bells > 0 or h.heal_bells > 0:
        return 0.0
    hits = min(3, max(1, len(w.near(h))))
    if play:
        h.reduce = 1; h.reduce_bells = 2; h.heal_bells = 2
    return 1.6 * hits * 0.8 + 1.0


@card('Keen Eye', 'rites', 10.0, 6, True)
def _keen(w, h, play):
    if h.keen_bells > 0:
        return 0.0
    if play:
        h.keen_bells = 2
    return 3.0


@card('Simmer', 'rites', 10.0, 8)
def _simmer(w, h, play):
    if not h.has_e() or any(e['h'] is h and e['kind'] == 'simmer' for e in w.effects):
        return 0.0
    if play:
        have = set(h.essences())
        want = [e for e in ('Milk', 'Cheese', 'Ferment') if e not in have]
        el = h.take_e(None, star=False) or h.take_e(want[0] if want else 'Milk')
        if want:
            el = want[0]
        w.effects.append(dict(kind='simmer', h=h, bells=3, el=el))
    return 7.0


@card('Pilot Flame', 'rites', 8.0, 6)
def _pilot(w, h, play):
    if not h.lamps or h.pilot_bells > 0:
        return 0.0
    if play:
        h.pilot_bells = 2 + (1 if h.take_e('Steam', star=False) else 0)
    return 3.0 + 1.5 * len(h.lamps)


@card('High Water', 'rites', 10.0, 6)
def _hw(w, h, play):
    nc = [m for m in w.near(h) if not m.canal]
    if not nc or any(e['h'] is h and e['kind'] == 'flood' for e in w.effects):
        return 0.0
    if play:
        w.effects.append(dict(kind='flood', h=h, bells=3))
        for m in nc[:2]:
            w.hit(m, 3, h, kind='push', bind=False)
    return 3.0 * min(2, len(nc)) * 2


@card('Binding Contract', 'rites', 12.0, 7)
def _bind(w, h, play):
    if h.bind_bells > 0:
        return 0.0
    cs = [m for m in w.mons if m.alive and m.surfaced and m.bound is None]
    if len(cs) < 2:
        return 0.0
    if play:
        h.take_k('P') or h.take_k('M') or h.take_k('W') or h.take_k('E') or h.take_k('S')
        a, b = sorted(cs, key=lambda m: -m.hp)[:2]
        a.bound = b; b.bound = a; a.bound_owner = h; b.bound_owner = h
        h.bind_bells = 2; h.bind_pair = (a, b)
    return 5.0


@card('Change-Ringing', 'rites', 12.0, 6)
def _cr(w, h, play):
    if h.cdboost_bells > 0:
        return 0.0
    if play:
        for a in w.heroes:
            if a.alive():
                a.cdboost_bells = 2
    return 3.0 + w.n * 0.5


@card('Banked Coals', 'rites', 10.0, 7)
def _bc(w, h, play):
    if h.reduce_bells > 0:
        return 0.0
    hits = min(3, max(1, len(w.near(h))))
    if play:
        h.reduce = 1; h.reduce_bells = 3; h.banked_bells = 3
    return 1.6 * hits * 1.2


@card('Aged Rind', 'rites', 12.0, 7)
def _ar(w, h, play):
    al = [a for a in w.heroes if a.alive()]
    tgt = min(al, key=lambda a: (a.rind, a.hp / a.maxhp))
    if tgt.rind >= 5:
        return 0.0
    if play:
        tgt.rind = min(8, tgt.rind + 4); tgt.rind_owner = h
        w.effects.append(dict(kind='rind', h=h, t=tgt, bells=4))
    return 3.5


@card('Flocking', 'rites', 10.0, 8)
def _flock(w, h, play):
    n = len(h.lambs)
    if n < 3 or h.flock_bells > 0:
        return 0.0
    if play:
        h.flock_bells = 3
        h.flock_rust = bool(h.take_e('Rust', star=False))
    return 1.0 * (n - 2) * 3


@card('Policy', 'rites', 10.0, 5)
def _policy(w, h, play):
    if h.policy_bells > 0:
        return 0.0
    if play:
        al = [a for a in w.heroes if a.alive() and a is not h]
        h.policy_ally = min(al, key=lambda a: a.hp / a.maxhp) if al else h
        h.policy_bells = 3 + (1 if h.take_e('Ink', star=False) else 0)
    return 4.0


@card('Let It In', 'rites', 10.0, 6)
def _letin(w, h, play):
    if h.letin > 0 or h.corruption > 6:
        return 0.0
    if play:
        h.letin = 2; w._corrupt(h, 2)
    return 4.0


# -- calls
def summon(name, grp, cd, dmg, bells, draw=False, est=5.0):
    @card(name, grp, cd, est, draw)
    def _s(w, h, play):
        if len(w.near(h)) == 0 and len(w.pool(h, False)) == 0:
            return 0.0
        if play:
            w.summons.append(dict(h=h, bells=bells, dmg=dmg))
        return est
    return _s


summon('Construct', 'calls', 10.0, 2, 3, est=5.0)
summon('Brass Hound', 'calls', 10.0, 3, 3, draw=True, est=7.0)


@card('Flash Powder', 'calls', 8.0, 8, True)
def _fp(w, h, play):
    pool = w.near2(h, w.P['r2_cap']) if play else w.near(h)[:w.P['r2_cap']]
    if not pool:
        return 0.0
    if play:
        for m in pool:
            w.hit(m, 1, h); m.exposed = 2; m.exp_owner = h
    return 2.0 * len(pool)


@card('Three-Course Supper', 'calls', 12.0, 12)
def _supper(w, h, play):
    need = [e for e in ('Milk', 'Cheese', 'Ferment') if not h.count('E', e)]
    if len(need) > h.count('S'):
        return 0.0
    n = len(w.near(h)[:w.P['r2_cap']])
    if play:
        for e in ('Milk', 'Cheese', 'Ferment'):
            h.take_e(e)
        for a in w.heroes:
            if a.alive():
                w.heal(a, 4, h); a.rind = min(8, a.rind + 3)
        for m in w.near2(h, w.P['r2_cap']):
            m.curdled = 1; m.prov = min(6, m.prov + 2); m.prov_owner = h
    return 4 + 1.5 * n


@card('Light a Lamp', 'calls', 10.0, 6)
def _lamp(w, h, play):
    h.lamps = [e for e in h.lamps if e > w.bell_idx]
    if len(h.lamps) >= 3:
        return 0.0
    if play:
        h.take_e('Gaslight', star=False)
        h.lamps.append(w.bell_idx + 6)
    return 6.0


@card('Rusted Lock Gate', 'calls', 12.0, 6)
def _gate(w, h, play):
    if any(e['h'] is h and e['kind'] == 'gate' for e in w.effects) or not w.near(h):
        return 0.0
    if play:
        w.effects.append(dict(kind='gate', h=h, bells=4, rust=bool(h.take_e('Rust', star=False))))
    return 6.0


@card('Countersigned', 'calls', 10.0, 10)
def _cs(w, h, play):
    if not h.has_e('Ink') or h.peek_pip() == 0:
        return 0.0
    its = [it for it in w.intents if not it.canceled and it.main and it.tgt is not None and it.m.alive and it.kind != 'snap']
    if not its or len([x for x in w.mons if x.alive and x.surfaced]) < 2:
        return 0.0
    its.sort(key=lambda i: -i.dmg)
    if play:
        h.take_e('Ink'); h.take_pip()
        for it in its[:2]:
            w.redirect(it.m, h, 0.6)
    return 1.8 * sum(i.dmg for i in its[:2]) * 0.6


@card('Early Bell', 'calls', 16.0, 3)
def _eb(w, h, play):
    if h.count('P') + h.count('M') + h.count('W') + h.count('E') + h.count('S') < 2:
        return 0.0
    if any(not it.canceled and it.tgt is not None for it in w.intents):
        return 0.0
    if not any(m.alive and not m.surfaced for m in w.mons):
        return 0.0
    if play:
        for _ in range(2):
            h.take_k('P') or h.take_k('M') or h.take_k('W') or h.take_k('E') or h.take_k('S')
        w.next_bell = min(w.next_bell, w.t + 45)
    return 2.0


@card('Blow the Valve', 'calls', 8.0, 22)
def _valve(w, h, play):
    if h.boiler < 4:
        return 0.0
    pool = w.near(h)[:w.P['adj_cap']]
    if not pool:
        return 0.0
    est = h.boiler * len(pool)
    if play:
        b = h.boiler
        st = h.take_e('Steam', star=False)
        for m in pool:
            w.hit(m, b, h, kind='valve', bind=False)
            if st:
                w.apply_elem(h, m, 'Steam', 2)
        h.boiler = 0
    return est


@card('Roll Out a Wheel', 'calls', 8.0, 5)
def _wheel(w, h, play):
    tot = h.wheels_adj + len(h.wheel_back)
    if tot >= 2:
        return 0.0
    if play:
        h.wheels_adj += 1
    return 5.0


@card('Wind a Lamb', 'calls', 6.0, 5)
def _lamb(w, h, play):
    h.lambs = [l for l in h.lambs if l['until'] > w.bell_idx]
    if len(h.lambs) >= 5:
        return 0.0
    if play:
        h.lambs.append(dict(until=w.bell_idx + 8, eng=False))
    return 5.0


@card('Double or Nothing', 'calls', 12.0, 8)
def _don(w, h, play):
    al = [a for a in w.heroes if a.alive()]
    tgt = max(al, key=lambda a: sum(f[1] for f in a.tray if f[0] == 'P'))
    ps = [f for f in tgt.tray if f[0] == 'P']
    if len(ps) < 2 and not (len(ps) == 1 and ps[0][1] >= 3):
        return 0.0
    tot = sum(f[1] for f in ps)
    if play:
        star = h.count('S') > 0 and h.take_k('S')
        heads = w.rng.random() < (0.75 if star else 0.5)
        new = []
        for f in tgt.tray:
            if f[0] == 'P':
                v = min(6, f[1] * 2) if heads else f[1] // 2
                if v > 0:
                    new.append(('P', v, f[2]))
            else:
                new.append(f)
        tgt.tray = new
    return 0.25 * tot


@card('Spore Bloom', 'calls', 10.0, 12)
def _spore(w, h, play):
    if not h.has_e('Ferment'):
        return 0.0
    pool = [m for m in w.near(h) if m.prov > 0]
    if not pool:
        return 0.0
    est = sum(m.prov for m in pool[:4]) * 2.0
    if play:
        h.take_e('Ferment')
        big = bool(h.take_k('C'))
        for m in (w.near2(h, w.P['r3_cap'] if big else w.P['r2_cap'])):
            w.burst(m, h)
    return est


# ====================================================================== hero actions
def _hero_extra_init(h):
    h.banked_bells = 0; h.letin = 0; h.bind_bells = 0; h.bind_pair = None
    h.wheels_adj = 2; h.flock_rust = False; h.plays = {}


_old_init = Hero.__init__


def _new_init(s, w, i, c, p, m):
    _old_init(s, w, i, c, p, m); _hero_extra_init(s)


Hero.__init__ = _new_init


def _corrupt(w, h, n):
    h.corruption += n
    if h.corruption >= 10:
        h.possess = True


World._corrupt = _corrupt


def roll(w, h, which, t):
    if which == 'class':
        dice, cd = h.sp['dice'], h.sp['cd']
    else:
        dice, cd = [('cog', None)] * 2, 4.0
    faces = []
    for die, el in dice:
        f = w.rng.choice(DICE[die])
        if f[0] == 'X':
            f = ('E', el)
        faces.append(f)
    h.rolls += 1; h.faces_rolled += len(faces)
    cdt = h.cd_ticks(cd)
    keys = [f for f in faces if f[0] == 'E' or (f[0] == 'P' and f[1] >= 3)]
    from collections import Counter
    c = Counter(keys)
    jack = False
    if c and max(c.values()) >= 3:
        jack = True; faces += [('S',), ('S',)]
    elif c and max(c.values()) >= 2:
        faces.append(('S',))
    extra = 0
    for f in faces:
        k = f[0]
        if k == 'B':
            continue
        if k == 'C':
            h.crack_n += 1
            if h.cls == 'Stoker':
                h.boiler += 2
                if h.boiler >= 10:
                    w.stoker_overheat(h)
                continue
            if h.cls == 'Half-Drowned':
                w._corrupt(h, 1); h.add_face(f, t); continue
            if h.cls == 'Underwriter':
                h.add_face(f, t); continue
            h.hp -= 1; h.taken += 1; extra += TICK
            if h.hp <= 0 and not w.cfg['invuln']:
                w.go_down(h, t)
            elif h.hp < 1:
                h.hp = 1
            continue
        h.add_face(f, t)
    ready = t if jack else t + cdt + extra
    if which == 'class':
        h.dice_ready = ready
    else:
        h.sat_ready = ready


def intent_tick(w, it):
    if it.kind == 'snap':
        return it.tick
    return w.next_bell + BELL * (it.due_bell - (w.bell_idx + 1))


def react(w, h, t):
    its = [it for it in w.intents if it.tgt is h and not it.canceled and not it.reacted and t >= intent_tick(w, it) - AIM]
    if not its:
        return
    for it in its:
        it.reacted = True
    h.hits_aimed += len(its)
    inc = sum(it.dmg for it in its)
    while h.count('W') and inc > h.ward:
        h.take_k('W'); h.ward += 2
    if h.cls == 'Stoker' and h.hp >= 0.5 * h.maxhp:
        return
    tries = []
    if h.step_ready <= t:
        h.step_ready = t + S(1.5); tries.append('step')
    while True:
        rem = [it for it in its if not it.canceled]
        if not rem:
            break
        if not tries:
            if h.count('M'):
                h.take_k('M'); tries.append('m')
            else:
                break
        tries.pop()
        for it in rem:
            if w.rng.random() < it.m.p_dodge * (0.6 if it.kind == 'snap' else 1.0):
                it.canceled = True
        if not tries and not h.count('M'):
            break


def allow_roll(w, h, which, t):
    pol = h.policy
    ready = h.dice_ready if which == 'class' else h.sat_ready
    n = len(h.sp['dice']) if which == 'class' else 2
    if pol == 'G':
        return True
    if pol == 'B':
        return len(h.tray) + n <= h.tray_cap - 1 or t - ready >= S(2)
    if pol == 'H' and which == 'sat':
        threatened = any(it.tgt is h and not it.canceled for it in w.intents)
        deff = h.count('M') + h.count('W')
        return (threatened and deff < 2) or t - ready >= BELL
    return True


def act(w, h, t):
    if h.down:
        if h.revive_tick is not None and t >= h.revive_tick and any(a.alive() for a in w.heroes):
            h.down = False; h.hp = 6; h.revive_tick = None; h.bleed_tick = None
        elif h.bleed_tick is not None and t >= h.bleed_tick:
            h.ghost = True; h.down = False; h.bleed_tick = None
            if not any(x.alive() for x in w.heroes):
                w.done = True; w.win = False; w.end_tick = t
        return
    if h.ghost or t < h.busy_until:
        return
    h.tray = [f for f in h.tray if f[2] > t]
    react(w, h, t)
    for _ in range(12):
        acted = False
        if h.dice_ready <= t and allow_roll(w, h, 'class', t):
            roll(w, h, 'class', t); acted = True
        if h.sat_ready <= t and allow_roll(w, h, 'sat', t):
            roll(w, h, 'sat', t); acted = True
        for kind in ('arts', 'rites', 'calls'):
            g = h.groups[kind]
            if g.ready > t:
                continue
            best, bscore, bi = None, 0.0, -1
            hand = w.hand(g)
            for c in hand:
                e = c.fn(w, h, False)
                if e <= 0.3:
                    continue
                sc = e / c.cd
                if sc > bscore:
                    best, bscore = (c, e), sc
            if best is None:
                continue
            c, e = best
            if h.policy == 'B' and e < 0.7 * c.estmax and t - g.ready < 2 * BELL:
                continue
            if h.policy == 'H' and kind == 'rites' and not any(it.tgt is h and not it.canceled for it in w.intents) and t - g.ready < BELL:
                continue
            c.fn(w, h, True)
            h.plays[c.name] = h.plays.get(c.name, 0) + 1
            g.ready = t + h.cd_ticks(c.cd)
            if c in g.slots:
                g.slots[g.slots.index(c)] = None
                g.discard.append(c)
                if w.cfg['draw_mode'] == 'auto':
                    w.draw(g)
            acted = True
            if h.possess and False:
                pass
        if not acted:
            break


# ====================================================================== world loop pieces
def _groups_init(w):
    pass


def _draw(w, g):
    for j, c in enumerate(g.slots):
        if c is None:
            if not g.pile:
                g.pile = g.discard; g.discard = []; w.rng.shuffle(g.pile)
            if g.pile:
                g.slots[j] = g.pile.pop()


World.draw = _draw
World.hand = lambda w, g: g.core + [c for c in g.slots if c is not None]


def _world_init_groups(w):
    ncore = w.cfg['n_core']
    for h in w.heroes:
        for kind in ('arts', 'rites', 'calls'):
            names = h.sp[kind]
            cores = [CARDS[n] for n in names[:ncore]]
            pile = [CARDS[n] for n in names[ncore:2]] + [CARDS[n] for n in DRAW_PILES[kind]]
            if not w.cfg['draws']:
                pile = []; cores = [CARDS[n] for n in names[:2]]
            g = Group(kind, cores, [], w.rng, False)
            g.pile = pile[:]; w.rng.shuffle(g.pile)
            g.slots = [None] * ((3 - ncore) if w.cfg['draws'] else 0)
            h.groups[kind] = g
            w.draw(g)


def bell(w):
    t = w.t
    w.bell_idx += 1; k = w.bell_idx
    w.next_bell = t + BELL
    P = w.P
    # 2: summons and class bell effects
    for sm in list(w.summons):
        tg = [m for m in w.mons if m.alive and m.surfaced and m.contact]
        if tg:
            w.hit(min(tg, key=lambda m: m.hp), sm['dmg'], sm['h'], kind='summon')
        sm['bells'] -= 1
        if sm['bells'] <= 0:
            w.summons.remove(sm)
    for e in list(w.effects):
        h = e['h']
        if e['kind'] == 'simmer':
            targets = [h] + ([min([a for a in w.heroes if a is not h and a.alive()], key=lambda a: a.hp / a.maxhp)]
                             if any(a is not h and a.alive() for a in w.heroes) else [])
            for a in targets:
                w.heal(a, 2, h); a.add_face(('E', e['el']), t)
        elif e['kind'] == 'flood':
            for m in [m for m in w.near(h) if not m.canal][:2]:
                if w.rng.random() < 0.5:
                    w.hit(m, 3, h, kind='push', bind=False)
        elif e['kind'] == 'gate':
            ms = w.near(h)
            if ms and w.rng.random() < 0.4:
                m = w.rng.choice(ms)
                w.hit(m, 2, h, kind='bump', bind=False)
                m.corr = min(3, m.corr + (2 if e['rust'] else 1)); m.corr_owner = h
        elif e['kind'] == 'rind':
            tgt = e['t']
            tgt.rind = min(8, tgt.rind + 1)
        e['bells'] -= 1
        if e['bells'] <= 0:
            w.effects.remove(e)
    for h in w.heroes:
        if not h.alive():
            continue
        if h.cls == 'Bellringer':
            h.sat_ready = max(t, h.sat_ready - TICK)
        if h.cls == 'Lamplighter':
            h.lamps = [e for e in h.lamps if e > k - 1]
            cap = 3 if h.pilot_bells > 0 else 2
            for _ in h.lamps:
                cs = [m for m in w.mons if m.alive and m.surfaced and m.contact]
                for m in w.rng.sample(cs, min(cap, len(cs))):
                    if not m.exposed:
                        m.exposed = 2; m.exp_owner = h
                    if h.pilot_bells > 0:
                        w._set_status(h, m, 'Steam', 1)
        if h.cls == 'Scrap Shepherd':
            alive = []
            for l in h.lambs:
                if l['until'] <= k:
                    continue
                if w.rng.random() < P['p_lamb_die']:
                    h.add_face(('M',), t); continue
                alive.append(l)
            h.lambs = alive
            cs = [m for m in w.mons if m.alive and m.surfaced and m.contact]
            for j, l in enumerate(h.lambs):
                if not cs:
                    break
                if not l['eng']:
                    l['eng'] = w.rng.random() < 0.8
                    continue
                m = w.rng.choice(cs)
                n = 2 if (h.flock_bells > 0 and len(h.lambs) >= 3 and j < len(h.lambs) - 2) else 1
                w.hit(m, n, h, kind='lamb', bind=False)
                m.corr = min(3, m.corr + (2 if (h.flock_bells > 0 and h.flock_rust) else 1)); m.corr_owner = h
        if h.cls == 'Affineur':
            back = [x for x in h.wheel_back if x <= t]
            h.wheel_back = [x for x in h.wheel_back if x > t]
            h.wheels_adj += len(back)
        if h.possess and h.busy_until <= t:
            h.possess = False
            h.busy_until = t + BELL
            h.pending_hold = True
    # 3: resolve due intents
    for it in list(w.intents):
        if it.canceled or it.due_bell is None or it.due_bell != k:
            continue
        _resolve(w, it)
    for h in w.heroes:
        if getattr(h, 'pending_hold', False) and h.busy_until <= t + 1 and h.cls == 'Half-Drowned' and False:
            pass
    for h in w.heroes:
        if getattr(h, 'pending_hold', False) and t >= h.busy_until - 1 and h.busy_until != 0 and False:
            pass
    # 4 ward removed
    for h in w.heroes:
        h.ward = 0
    # 5 statuses tick
    for m in w.mons:
        if not m.alive:
            continue
        m.exposed = max(0, m.exposed - 1) if m.exposed else 0
        m.pressure = max(0, m.pressure - 1)
        m.corr = max(0, m.corr - 1)
        m.salted = max(0, m.salted - 1)
        if m.surfaced and m.prov:
            m.prov = min(6, m.prov + 1)
    for h in w.heroes:
        for a in ('reduce_bells', 'keen_bells', 'cdboost_bells', 'policy_bells', 'pilot_bells', 'flock_bells', 'banked_bells', 'letin', 'bind_bells'):
            v = getattr(h, a)
            if v > 0:
                setattr(h, a, v - 1)
        if h.heal_bells > 0:
            w.heal(h, 1, h); h.heal_bells -= 1
        if h.bind_bells == 0 and h.bind_pair:
            for m in h.bind_pair:
                m.bound = None
            h.bind_pair = None
        if h.reduce_bells == 0:
            h.reduce = 0
    # HD possession resolves one Bell after it starts
    for h in w.heroes:
        if h.cls == 'Half-Drowned' and getattr(h, 'pending_hold', False) and h.busy_until <= t:
            pass
    # 6 surfacing
    for m in w.mons:
        if m.surf_bell == k:
            m.surfaced = True
    # 7 draws, declare
    for h in w.heroes:
        if w.cfg['draw_mode'] == 'bell':
            for g in h.groups.values():
                w.draw(g)
    _declare(w, k, t)
    for h in w.heroes:
        if h.cls == 'Half-Drowned' and getattr(h, 'pending_hold', False):
            h.pending_hold = False
            cs = [m for m in w.mons if m.alive and m.surfaced and m.contact]
            for m in w.rng.sample(cs, min(2, len(cs))):
                w.hit(m, 6, h, kind='hold', bind=False)
            if w.n > 1 and w.rng.random() < 0.25:
                al = [a for a in w.heroes if a is not h and a.alive()]
                if al:
                    a = w.rng.choice(al); h.ff_dmg += 6; w.hurt(a, 6, t)
            h.corruption = 0
            h.busy_until = t + BELL
    # clean intents
    w.intents = [it for it in w.intents if not it.canceled and not (it.due_bell is not None and it.due_bell <= k)
                 and not (it.kind == 'snap' and it.tick <= t)]
    # possession starts (corruption 10): take hold at next bell
    for h in w.heroes:
        if h.cls == 'Half-Drowned' and h.possess and h.alive():
            h.possess = False; h.pending_hold = True; h.busy_until = t + BELL


def _resolve(w, it):
    m = it.m
    m.intent = None if m.intent is it else m.intent
    if not m.alive or it.canceled:
        return
    h = it.tgt
    if h is not None and h.alive():
        w.hurt(h, it.dmg, w.t, attacker=m)
        h.hits_resolved = getattr(h, 'hits_resolved', 0) + 1
    it.canceled = True


def _declare(w, k, t):
    P = w.P
    for m in w.mons:
        if not (m.alive and m.surfaced):
            continue
        if m.intent is not None and not m.intent.canceled and (m.intent.due_bell is None or m.intent.due_bell > k):
            continue
        m.intent = None
        if not m.contact:
            if w.rng.random() < m.p_close:
                m.contact = True
            else:
                continue
        live = w.live_heroes()
        if not live:
            return
        reach = w.rng.sample(live, min(2, len(live)))
        counts = {h.i: sum(1 for i in w.intents if i.tgt is h and not i.canceled) for h in live}
        reach = [h for h in reach if counts[h.i] < P['max_intents_per_hero']]
        if not reach:
            continue
        tgt = min(reach, key=lambda h: h.hp)
        m.target = tgt
        if m.typ == 'Abbess':
            adj = True
            if adj and k - m.snap_last >= 3:
                it = Intent(m, tgt, 3, 'snap', tick=t + HALF_T)
                m.snap_last = k
            else:
                it = Intent(m, tgt, 6, 'slow', due_bell=k + 2)
            w.intents.append(it); m.intent = it
            if it.kind == 'slow':
                for o in live:
                    if o is not tgt and w.rng.random() < P['p_ally_in_flower'] and counts[o.i] < P['max_intents_per_hero']:
                        w.intents.append(Intent(m, o, 6, 'slow', due_bell=k + 2, main=False))
            continue
        it = Intent(m, tgt, m.dmg, 'aimed', due_bell=k + 1)
        w.intents.append(it); m.intent = it
        if m.typ == 'Choir':
            for o in live:
                if o is not tgt and w.rng.random() < P['p_cluster_extra'] and counts[o.i] < P['max_intents_per_hero']:
                    w.intents.append(Intent(m, o, m.dmg, 'aimed', due_bell=k + 1, main=False))
        if m.redirect_by is not None and w.rng.random() < 0.5:
            w.redirect(m, m.redirect_by, 0.85)


HALF_T = BELL // 2


def _resolve_snaps(w, t):
    for it in list(w.intents):
        if it.kind == 'snap' and not it.canceled and it.tick <= t:
            _resolve(w, it)
    w.intents = [it for it in w.intents if not it.canceled]


def next_event(w, t):
    c = [w.next_bell, t + S(30)]
    for it in w.intents:
        if it.canceled:
            continue
        if it.kind == 'snap':
            c.append(it.tick)
        if it.tgt is not None and not it.reacted:
            c.append(intent_tick(w, it) - AIM)
    for h in w.heroes:
        if h.ghost:
            continue
        if h.down:
            if h.revive_tick: c.append(h.revive_tick)
            if h.bleed_tick: c.append(h.bleed_tick)
            continue
        c.append(h.busy_until)
        c.append(h.dice_ready); c.append(h.sat_ready)
        if h.policy != 'G':
            c.append(h.dice_ready + S(2)); c.append(h.sat_ready + BELL)
        for g in h.groups.values():
            c.append(g.ready)
            if h.policy != 'G':
                c.append(g.ready + BELL); c.append(g.ready + 2 * BELL)
        for x in h.wheel_back:
            c.append(x)
    cand = [x for x in c if x > t]
    return min(cand) if cand else t + 1


def run_fight(classes, policy, seed, cfg=None):
    full = dict(draws=True, draw_mode='bell', n_core=2, invuln=False, fathom=0, budget_mult=1.0, window=0)
    if cfg:
        full.update(cfg)
    w = World(classes, policy, seed, full)
    _world_init_groups(w)
    t = 0
    w.t = 0
    maxt = S(full['window']) if full['window'] else w.P['max_time']
    while not w.done and t < maxt:
        w.t = t
        for h in w.heroes:
            act(w, h, t)
            if w.done: break
        if w.done: break
        if t == w.next_bell:
            bell(w)
            if w.done: break
            for h in w.heroes:
                act(w, h, t)
        _resolve_snaps(w, t)
        if w.done: break
        # burn rule (bell draw mode): keep drawn card only if it is the best play
        if full['draw_mode'] == 'bell' and full['draws'] and w.next_bell - t == AIM:
            for h in w.heroes:
                if not h.alive(): continue
                for g in h.groups.values():
                    for j, c in enumerate(g.slots):
                        if c is None: continue
                        sc = {x.name: (x.fn(w, h, False) / x.cd) for x in w.hand(g)}
                        if max(sc, key=sc.get) != c.name:
                            g.slots[j] = None; g.discard.append(c)
        nt = next_event(w, t)
        if full['draw_mode'] == 'bell' and full['draws'] and t < w.next_bell - AIM < nt:
            nt = w.next_bell - AIM
        t = nt
    if not w.done:
        w.end_tick = min(t, maxt)
    T = max(1, w.end_tick) / TICK
    return dict(win=w.win, T=T, heroes=[dict(cls=h.cls, dmg=h.dmg, support=h.support, healed=h.healed, taken=h.taken,
                                              aimed=h.hits_aimed, resolved=getattr(h, 'hits_resolved', 0), down=h.down or h.ghost,
                                              gifted=h.gifted, rind_abs=h.absorbed, faces=h.faces_rolled, lost=h.faces_lost) for h in w.heroes],
                total_hp=w.total_hp, turnabouts=w.stat_turnabout, combos=w.combos, plays=[dict(h.plays) for h in w.heroes])
