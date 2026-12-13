#!/usr/bin/env python3
"""Per-card utility credit next to damage, for the solo batch bot.

  python3 tools/balance/card_credit.py --godot /path/to/Godot_v4.8-stable_linux.x86_64 \
      --classes the_half_drowned,bellringer,stoker,scrap_shepherd [--fights 50] [--seed 61] [--out card_credit.md]

Runs tools/balance/card_credit.gd (reads the battle event log; core is not touched) and prints one row per card:
plays, damage credited by the sim, and the utility the log shows (Ward and heals, rite windows, Bells pulled
forward, parries, summons). When the log carries them, a row also includes damage prevented, Keen Eye's
bonus, cooldown seconds refunded, heals named by source_card, lamb damage taken under Flocking, and Bump
damage Flocking avoided. Missing fields count as zero. Cards in the class deck that are never played are
listed as never played.
"""
import argparse, json, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))


def deck(cls):
    text = open(os.path.join(ROOT, 'data', 'classes', cls + '.tres')).read()
    return sorted(set(re.findall(r'res://data/cards/(\w+)\.tres', text)))


def per_play(v, k, plays):
    return v.get(k, 0) / plays if plays else 0.0


def report(d, cls):
    lines = ['### %s (%d solo fights, %d wins)' % (cls.replace('_', ' '), d['fights'], d['wins']), '',
             '| Card | Plays | Damage credited / play | Utility per play (from the event log) |', '|---|---|---|---|']
    cards = d['cards']
    for c in sorted(set(deck(cls)) | set(cards)):
        v = cards.get(c)
        if v is None or v['plays'] == 0:
            lines.append('| %s | 0 | - | never played |' % c)
            continue
        p = v['plays']
        u = []
        if v['ward']: u.append('Ward +%.1f' % per_play(v, 'ward', p))
        if v['heal']: u.append('heal %.2f' % per_play(v, 'heal', p))
        if v['summons']: u.append('summons %.2f' % per_play(v, 'summons', p))
        if v['answers']: u.append('Answers %.2f' % per_play(v, 'answers', p))
        if v['parried']: u.append('parried by Riposte %.0f%% of plays' % (100.0 * v['parried'] / p))
        if v['bell_moved']:
            u.append('Bell pulled forward on %.0f%% of plays, %.2f s per play' % (100.0 * v['bell_moved'] / p, v['bell_seconds_saved'] / p))
        if v['rite_plays']:
            rs = v['rite_seconds']
            u.append('rite %.1f s; %.2f hits on monsters, %.2f hits taken (%.2f HP) per play during it' % (
                rs / v['rite_plays'], v['hits_on_monsters_in_rite'] / p, v['hero_hits_taken_in_rite'] / p, v['hero_damage_taken_in_rite'] / p))
            u.append('%.2f card plays during it per play (baseline %.3f/s)' % (v['plays_in_rite'] / p, d['plays_per_second_all']))
            if v['heals_in_rite']: u.append('heal %.2f during it' % (v['heals_in_rite'] / p))
            if v['proving_applied_in_rite']: u.append('Proving applied %.2f during it' % (v['proving_applied_in_rite'] / p))
        if v['damage_uncredited_after_play']: u.append('uncredited damage right after the play %.2f' % (v['damage_uncredited_after_play'] / p))
        if v.get('prevented'): u.append('prevented %.2f' % per_play(v, 'prevented', p))
        if v.get('dealt_bonus'): u.append('bonus %.2f' % per_play(v, 'dealt_bonus', p))
        if v.get('cooldown_seconds'): u.append('cooldown refunded %.2f s' % per_play(v, 'cooldown_seconds', p))
        if v.get('heal_from_card'): u.append('heal from card %.2f' % per_play(v, 'heal_from_card', p))
        if v.get('flock_taken'): u.append('lamb damage taken %.2f' % per_play(v, 'flock_taken', p))
        if v.get('bump_avoided'): u.append('Bump avoided %.2f' % per_play(v, 'bump_avoided', p))
        lines.append('| %s | %d | %.2f | %s |' % (c, p, v['damage_credited'] / p, '; '.join(u) if u else '-'))
    return '\n'.join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--godot', required=True)
    ap.add_argument('--classes', required=True)
    ap.add_argument('--fights', type=int, default=50)
    ap.add_argument('--seed', type=int, default=61)
    ap.add_argument('--bot', default='batch')
    ap.add_argument('--out', default='')
    a = ap.parse_args()
    parts = []
    for cls in a.classes.split(','):
        tmp = '/tmp/card_credit_%s.json' % cls
        subprocess.run([a.godot, '--headless', '--path', ROOT, '-s', 'tools/balance/card_credit.gd', '--', '--class', cls,
                        '--fights', str(a.fights), '--seed', str(a.seed), '--bot', a.bot, '--out', tmp],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        parts.append(report(json.load(open(tmp)), cls))
    text = '\n\n'.join(parts) + '\n'
    if a.out:
        open(a.out, 'w').write(text)
    print(text)


if __name__ == '__main__':
    main()
