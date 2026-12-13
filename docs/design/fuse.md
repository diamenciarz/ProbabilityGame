# Fuse design notes

How the Fuse numbers in [core rules 5.9 and 16.10](../rules/core-rules.md#59-fuse-delayed-effects) were chosen against the 5 s Bell, 70 to 95 s fights and the attention cap of the [timing model](timing.md). The rules themselves live in core rules; this page holds the reasoning and the measurements behind them.

## 1. What a Fuse is for

A Fuse sets any effect (damage, healing, Ward, Rind, a push, pull or swap, a status, a summon) to go off N seconds after the play, on whatever is there then. It turns the clock that already drives the game (pillar 2) into something the player aims. The same delay is a reward when the player reads the board ahead (a heal clung to the ally who will be hit next, a blast landing in the same second as a detonator onto a primed monster) and a risk when the board moves first (pushed out of your own blast, an ally hooked by a delayed push walks into it, a Backfire next to a friend). The Fuse never asks the player again: it goes off whether they still want it or not.

## 2. Fuse length against the Bell

With a 5 s Bell, a Fuse lit at a random moment crosses a Bell with chance N / 5 (N up to 5 s); a Fuse of 5 s always crosses exactly one Bell and lands at the same point of the next Bell. Monsters move and declare only at the Bell, and a monster with a live intent does not move until that intent resolves (core rules 6.1), so the Bell is the moment a Set Fuse can lose its target.

| Fuse | Crosses a Bell | Set Fuse on a monster with a Standard intent: lands before it can move | What it asks of the player |
|---|---|---|---|
| 1.5 s (ally-safe only) | 30% | 70% | almost none; a short buff or heal |
| 2.5 s | 50% | 50% | light it in the first half of the Bell, or on the half-Bell to land on the beat |
| 3 s | 60% | 40% | the common length: a dodge's worth of warning, a real read of the Bell dial |
| 4 s | 80% | 20% | aim where things will be once the monsters have moved (Clung, or a monster pinned by a Slow intent) |
| 5 s | 100% | 0% | always lands one Bell later: read the next declarations (the Notary's Fine Print helps) |
| 6 s | 100% | 0% | the longest; still under 1.25 Bells, so one Fuse never spans two declarations of the same monster |

- A Set Fuse on a monster whose **Slow** intent is still live always lands, because that monster cannot move for two Bells. Clung Fuses follow their unit and never miss for movement; that is why they earn less delay budget (16.10).
- Fuses ending on a Bell tick resolve before monster intents (step 1). A Fuse of 2.5 s lit on the half-Bell lands exactly on the Bell, in the last tick before that Bell's intents: a delayed push or swap on an ally timed like this pulls them out just as the hit lands, and counts as an Answer.
- **Minimum 2.5 s for anything that can hurt, push, pull or swap an ally or the caster.** The timing model's practised dodge is 2.2 s plus 0.3 s of commit and latency, which is also its minimum telegraph delay. A Fuse is a telegraph to the people it can hit, so it obeys the same floor. Fuses that can only help (Wake-Up Chime at 2.5 s, a 1.5 s buff) may be shorter.
- **Maximum 6 s.** Longer Fuses would outlive a whole Bell cycle of declarations and become a memory test rather than a read.
- **On the beat** (Bellringer): a Wake-Up Chime of 2.5 s lands within 1 s after a Bell only if it is lit 2.5 to 3.5 s after the previous Bell, a 1 s window in every 5 s Bell (20% by chance, every time by intent).

## 3. Fuses per fight and the limit of 2

Fights last 70 to 95 s, 14 to 19 Bells. A practised player makes about 0.35 card plays per second (timing model), and Fuse cards are part of each class's fixed deck: the Kitchen Witch's deck is half Fuse cards and the Stoker's a third (core rules 16.3), so the Fuse-heavy row is the one to read for them, and the Kitchen Witch sits above it and needs measuring.

| Deck | Fuse share | Fuses lit per hero per fight | Fuses lit per Bell | Average live Fuses | 2 live at once | Would want a 3rd |
|---|---|---|---|---|---|---|
| Light: 2 Fuse cards in 12 | 17% | 4 to 5.5 | 0.29 | 0.20 | 1.8% | 0.1% |
| Fuse-heavy: 5 Fuse cards in 14 | 36% | 9 to 12 | 0.62 | 0.44 | 7.2% | 1.0% |

(Average Fuse 3.5 s, plays treated as a Poisson stream.) The limit of 2 live Fuses per hero almost never binds; it exists so that even a Fuse-built deck can never put more than two of its own countdowns on screen. A Fuse lit in the last few seconds of a fight is snuffed when the fight ends, which is under 1 play per fight.

## 4. Attention load

The timing model's load formula, with the same step costs: noticing a thing 0.35 s, parsing a telegraph 1.05 s on average, a card play 1.45 s. A Fuse play is already a card play. The new costs are:

- **Watching your own Fuse land:** 0.35 s each, not a full parse, because you aimed it and its shape is yours.
- **Feeding an open socket:** about 0.6 s (drag one face onto the badge), on roughly half of Fuses.
- **Another hero's Fuse that could hurt, push, pull or swap you:** a full 1.05 s parse, like a monster telegraph. This is why it counts for the attention cap.

| Party and deck | Extra seconds per 5 s Bell | Load, practised, 5 s Bell with cap | With Fuses |
|---|---|---|---|
| Solo, light | 0.29 × (0.35 + 0.3) = 0.19 | 0.90 | 0.94 |
| Solo, Fuse-heavy | 0.62 × (0.35 + 0.3) = 0.40 | 0.90 | 0.98 |
| 6 players, light | 0.19 own, plus 5 allies × 0.29 × 0.5 that can hurt × 0.15 that cover you × 1.05 s = 0.11 | 1.05 | 1.11 (0.94 at the 85% speed the lobby suggests for 5 and 6 players) |

Every case stays under 1.0 at the speeds the game already recommends. Counting other heroes' harmful Fuses in the cap (2 new per Bell, 3 live) keeps the worst Bell for any hero the same as today; with about 1.3 new monster telegraphs per hero per Bell at 6 players and 0.11 harmful ally Fuses, a Fuse is refused for the cap on well under 1 in 20 attempts, and the preview says which ally is full. Own Fuses do not count against your own cap, so lighting them cannot steer monsters off you.

## 5. Open sockets: fill rates

A Python Monte Carlo of each class's dice as [dice](../rules/dice.md#2-die-types) gives them (`tools/balance/dice/fuse_fill.py`: six-faced dice, auto-rolling groups, the starter bag of 2 Cog, 8 s faces, Tray of 6, or 8 for the Kitchen Witch, waiting Blanks rerolled once the rest of their roll is spent; seed 42, 3,000 plays per row). Other card plays spend faces at random, at 0.35 faces per second (light) or 0.8 (heavy). "At play" is the chance a matching face is in the Tray when the card is played; "by close" adds faces that land before the socket closes, 1 s before the Fuse resolves.

| Card | Socket | Fuse | At play (light / heavy) | By close (light / heavy) |
|---|---|---|---|---|
| Packed Lunch | [W] | 4 | 86% / 74% | 95% / 90% |
| Boil-Over | [W] | 3 | 85% / 71% | 93% / 85% |
| Long Wick | [F] 2+ | 3 | 49% / 35% | 61% / 49% |
| Gas Main | **charge** [F] | 5 | 94% / 82% | 99% / 98% |
| Floodgate Hook | [F] 2+ | 3 | 30% / 24% | 39% / 33% |
| Sluice Timer | [F] 2+ | 4 | 30% / 22% | 43% / 35% |
| Postdated Clause | [F] 2+ | 4 | 43% / 33% | 60% / 53% |
| Power of Attorney | [W] | 3 | 75% / 60% | 85% / 78% |
| Wake-Up Chime | [W] | 2.5 | 66% / 57% | 74% / 69% |
| Cracked Bell | [W] | 3 | 67% / 56% | 78% / 72% |
| Hot Coal in the Pocket | [F] 2+ | 3 | 70% / 57% | 81% / 74% |
| Rind Wrap | [W] | 3 | 74% / 58% | 84% / 76% |
| Washed-Rind Parcel | [F] 2+ | 4 | 26% / 22% | 38% / 38% |
| Lamb in a Crate | [M] | 3 | 67% / 58% | 78% / 74% |
| Overwound | [M] | 3 | 67% / 57% | 77% / 73% |
| Futures Contract | [S] | 5 | 37% / 30% | 56% / 54% |
| Hold Your Breath | **charge** [F] 2+ | 4 | 69% / 56% | 85% / 79% |

- **An open socket is worth 5 to 20 points of fill** over the same socket at play, more for longer Fuses and for rarer faces. That is the "hope the right die lands in time" feeling, and why open sockets are valued at their by-close rate in the budget.
- **Charge sockets** are kept to faces a class rolls often enough that a Fuse gutters at most about 2 times in 5 (the rule is 60%+ from the class's own dice). Both charge cards pass in the heavy case.
- **[F] 2+ sockets are the hard ones** (38 to 85% by close): most dice carry one `force x2` face at most, so they reward holding a big face. The Scrap Shepherd, whose Cogs carry almost no big Force, opens [M] sockets instead.
- **Lantern Ghost gifts** add a few points to these rows. Every symbol fits some socket on every class's cards, so any face a Ghost passes is useful; a Ghost matters most when the ally's own Tray has been spent. A charge never depends on a Ghost.
- Rare faces always carry a common symbol, so they count towards these rows through it (the Fork face is also `force x1`). Rerun this table when the dice change.

## 6. Why Fuses help the anti-spam goal

The goal is that firing every card the moment it is ready loses (core rules 14.3). Fuses add to the price of firing blind and to the reward for planning:

- A Set Fuse fired at the nearest monster without reading the Bell lands after that monster has moved about half the time at 2.5 to 3 s, and always at 5 s unless the monster is pinned by a Slow intent.
- Carried and Clung areas hit allies and the caster wherever they are when the Fuse ends; Backfire, fused Recoil and fused Fall Backs resolve where the board has moved to, which no preview at play can promise.
- A planned Fuse is judged at resolution, so it can land as a detonator, beside an ally's hit or onto a monster that already carries the statuses it lacks, and a Clung Fuse on an ally can be an Answer that unlocks its slot early.

These are expected effects, not measurements: the `asap` and `batch` win rates with Fuse cards in the class decks should be measured when Fuse is implemented. The `batch` rule will need one addition: light a Set Fuse only on monsters pinned until it lands, and light Carried and ally-clung Fuses only when the aiming preview shows no ally in the final area if nothing moves.
