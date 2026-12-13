# Dice

This document is the source of truth for dice: symbols, faces, die types, tuned dice, bags, reloading and the Tray. The rest of the combat loop is in [core rules](core-rules.md). Data fields are in [data formats](../data-formats.md#dicedata).

Dice carry **symbols only**. No face shows a number to add up, and no face carries an element: every card scales in whole symbol steps, and each card states the element it applies ([elements](elements.md)).

## 1. Symbols and faces

A **face** is a list of symbols, each with a count. This document writes a face as its symbol ids with counts, for example `force x2` or `force x1, hook x1`. The face's art shows each symbol icon as many times as its count.

### 1.1 Symbols

| Id | Name | Kind | Icon | Rule |
|---|---|---|---|---|
| `force` | Force | common | a brass piston | One step of power. Fills [F] sockets. A card says what each Force in its [F] sockets gives (most often +2 damage per Force) or how much Force it needs ("[F] 2+"). A face carries 1 to 3 Force. |
| `motion` | Motion | common | teal arrow | Fills [M] sockets, **or tap it to make your class Move at once**, ignoring its cooldown and paying with the face instead of the Move's cost. |
| `ward` | Ward | common | steel shield | Fills [W] sockets, **or tap it to gain 2 Ward.** |
| `star` | Star | wild | gold star | Becomes one copy of any common symbol when used: `force x1`, `motion x1` or `ward x1`. It fills any socket a common symbol could fill, and can be tapped as Motion or Ward. It never becomes a rare symbol or a Crack. |
| `blank` | Blank | empty | faint dashed ring | No effect. Discarded on landing. |
| `crack` | Crack | hazard | red crack line | Resolves on landing: **Backlash**, you take 1 damage and the next cooldown of the group that rolled it grows by 1 s. Then it is discarded. Some class traits keep Cracks in the Tray instead; only then can a Crack fill a [Crack] socket. |
| `hook` | Hook | rare | iron grapnel | After the card resolves, its first unit hit is pulled 1 hex towards you. |
| `fork` | Fork | rare | tuning fork | The card's first damage also hits the nearest other monster within 2 hexes of its first unit hit, for half that damage, rounded up. |
| `ratchet` | Ratchet | rare | pawl on a cog | The card's hand slot locks 2 s less, never below half its cooldown. |
| `poppet` | Poppet | rare | stitched witch's doll | After the card resolves, the hero nearest its first target (you included) gains 3 Ward. |
| `key` | Skeleton Key | rare | long brass key | The card ignores Riposte and breaks the Barnacle shell of every unit it hits ([core rules section 6.5](core-rules.md#65-guards-riposte-and-barnacle)). |

### 1.2 How faces fill sockets

- A face fills **one socket**. That socket reads only its own symbol: Force in an [F] socket, Motion in an [M] socket, Ward in a [W] socket. Several faces stack only by filling several sockets.
- An [F] socket's Force is the Force on the face in it. A card with two [F] sockets adds both.
- **Rare faces.** A face with a rare symbol fits any optional socket and any [Any] socket. Its rare symbol always applies to the card. Its common symbols count only if that socket reads them, so `force x1, hook x1` in an [F] socket gives 1 Force and the Hook, and in a [W] socket gives the Hook only. A rare face fills a **needs** socket only when that socket reads one of its common symbols. A card applies each rare symbol once, however many faces carry it.
- A rare face cannot be tapped.
- A card's **first unit hit** is the unit it was aimed at; for a line or an area, it is the unit hit that stands nearest the hero. Hook, Fork and Poppet use it.
- "[F] 2+" needs one face with 2 or more Force, so a Star (1 Force) never meets it alone.

### 1.3 Bright faces

A face is **bright** when it carries a rare symbol or 2 or more Force. Bright faces have a thin brass rim inside the die's window, so a player sees at once which faces can make Doubles (section 4.5).

## 2. Die types

Dice have no element. Each face is one entry, in face order; repeated faces are written out.

| Die | Faces |
|---|---|
| Plain d6 | `force x1`; `force x1`; `force x1`; `force x2`; `force x2`; `force x3` |
| Cog d4 | `force x1`; `force x1`; `motion x1`; `ward x1` |
| Brass d6 | `force x1`; `force x1`; `force x2`; `motion x1`; `ward x1`; `blank x1` |
| Copper d8 | `force x1`; `force x1`; `force x1`; `force x2`; `force x2`; `motion x1`; `ward x1`; `crack x1` |
| Witchbone d10 | `force x1`; `force x2`; `force x2`; `force x3`; `force x3`; `motion x1`; `ward x1`; `star x1`; `crack x1`; `crack x1` |
| Moon d12 | `force x1`; `force x1`; `force x1`; `force x2`; `force x2`; `force x3`; `motion x1`; `motion x1`; `ward x1`; `ward x1`; `star x1`; `crack x1` |
| Bent Coin d2 | `star x1`; `crack x1` |
| Grapnel d6 | `force x1`; `force x1`; `force x1`; `motion x1`; `ward x1`; `force x1, hook x1` |
| Fork d8 | `force x1`; `force x1`; `force x2`; `force x2`; `motion x1`; `ward x1`; `force x1, fork x1`; `crack x1` |
| Clockwork d6 | `force x1`; `force x1`; `force x1`; `motion x1`; `ward x1`; `ratchet x1` |
| Poppet d6 | `force x1`; `force x1`; `force x1`; `ward x1`; `ward x1`; `poppet x1` |
| Lockpick d8 | `force x1`; `force x1`; `force x2`; `force x2`; `force x3`; `motion x1`; `crack x1`; `force x1, key x1` |

Force is on every die but the Bent Coin. Motion and Ward are on most dice, one face each, with more on the Cog d4, the Moon d12 and the Poppet d6. Stars sit only on the risky dice (Witchbone, Moon, Bent Coin). Each rare symbol is on one die type only, so every die has one clear identity:

| Die | Avg Force per roll | P(Force) | P(Motion) | P(Ward) | P(Star) | P(Crack) | P(rare) | Identity |
|---|---|---|---|---|---|---|---|---|
| Plain d6 | 1.67 | 100% | 0% | 0% | 0% | 0% | 0% | Baseline for pricing |
| Cog d4 | 0.50 | 50% | 25% | 25% | 0% | 0% | 0% | Safe, reactive |
| Brass d6 | 0.67 | 50% | 16.7% | 16.7% | 0% | 0% | 0% | Safe, light |
| Copper d8 | 0.88 | 62.5% | 12.5% | 12.5% | 0% | 12.5% | 0% | Workhorse |
| Witchbone d10 | 1.10 | 50% | 10% | 10% | 10% | 20% | 0% | Heavy Force, risky |
| Moon d12 | 0.83 | 50% | 16.7% | 16.7% | 8.3% | 8.3% | 0% | A bit of everything |
| Bent Coin d2 | 0 | 0% | 0% | 0% | 50% | 50% | 0% | Pure gamble |
| Grapnel d6 | 0.67 | 66.7% | 16.7% | 16.7% | 0% | 0% | 16.7% Hook | Pulls |
| Fork d8 | 0.88 | 62.5% | 12.5% | 12.5% | 0% | 12.5% | 12.5% Fork | Echoing hits |
| Clockwork d6 | 0.50 | 50% | 16.7% | 16.7% | 0% | 0% | 16.7% Ratchet | Tempo |
| Poppet d6 | 0.50 | 50% | 0% | 33.3% | 0% | 0% | 16.7% Poppet | Guards a friend |
| Lockpick d8 | 1.25 | 75% | 12.5% | 0% | 0% | 12.5% | 12.5% Key | Breaks guards; Satchel only |

The Grapnel, Fork, Clockwork and Poppet dice each sit in one class's dice group ([core rules section 16.2](core-rules.md#162-dice)) and can also be drawn as Satchel dice. The Lockpick d8 is only a Satchel die. Odds for every class group are in the [class overview](../classes/overview.md#dice-group-figures).

## 3. Tuned dice

A tuned die differs from a plain die in one or both of these ways:

- **Re-faced:** custom faces, for example a d3 with faces `force x2`; `force x2`; `force x3`.
- **Weighted:** each face has a weight, a small whole number. Weights [2, 1, 1, 1, 1, 1] make the first face twice as likely as each other face. Weights are never percentages or decimals, so the host's seeded rolls stay deterministic: a roll draws a whole number below the total weight and walks the faces.

A die can be both re-faced and weighted. A plain die has every weight 1.

### 3.1 Value budget

Every die is priced on one **value budget**, so a tuned die feels good to roll but is never strictly better than a plain one.

- **Face price** = the sum of its symbols' prices × their counts. `force x2, hook x1` costs 2 × 2.4 + 2.0 = 6.8.
- **Die price, alone in a bag** = the weighted mean of its face prices.
- **Die price, in a bag of 2 or 3** = that mean + **3.0 × Σ P(f)²**, summed over its bright faces f (section 1.3), where P(f) is the chance of rolling that face. 3.0 is the Star price: the term is the Doubles and Jackpot Stars the die adds. Two bright faces count as the same f only if they are identical.
- **Bag price** = the sum of its dice prices.
- **Budget:** every bag has 6.0. A bag is legal when its price is 6.0 or less.

**Symbol prices:**

| Symbol | `force` | `motion` | `ward` | `star` | `blank` | `crack` | `hook` | `fork` | `ratchet` | `poppet` | `key` |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Price per count | 2.4 | 1.0 | 0.5 | 3.0 | 0 | −1.5 | 2.0 | 2.0 | 1.5 | 1.5 | 1.5 |

**Example dice** (exact; `tools/balance/dice/symbols.py` prints the shipped dice):

| Die | Weights | Avg Force | Alone | In a bag of 2 or 3 |
|---|---|---|---|---|
| Plain d6 | flat | 1.67 | 4.00 (baseline) | 4.42 |
| Plain d6 | 1, 1, 1, 1, 1, 2 | 1.86 | 4.46 (legal) | 4.95 (a second die must cost 1.05 or less) |
| `force x1`; `force x3` | flat | 2.00 | 4.80 (legal) | 5.55 |
| `force x2`; `force x3`; `star x1` | flat | 1.67 | 5.00 (legal) | 5.67 |
| `force x2`; `force x2`; `force x3` | flat | 2.33 | 5.60 (legal) | 7.27 (illegal) |
| `force x2`; `force x3` | flat | 2.50 | 6.00 (legal) | 7.50 (illegal) |
| `force x3`; `force x1, hook x1` | flat | 2.00 | 5.80 (legal) | 7.30 (illegal) |
| `force x1`; `force x1`; `force x2`; `motion x1` | 2, 2, 1, 1 | 1.00 | 2.57 | 2.65 (two fit in a bag) |
| Cog d4 | flat | 0.50 | 1.57 | 1.57 (three fit in a bag: 4.71) |
| Copper d8 + Moon d12 | flat | | | 2.29 + 2.48 = 4.77 (legal bag) |

## 4. Bags

Every hero has:

- **Class dice group:** 2 to 4 dice fixed by class, with the class cooldown ([core rules section 16.2](core-rules.md#162-dice)).
- **Satchel:** the hero's **bags**. A bag holds 1 to 3 dice and is one dice group with its own cooldown. Every hero starts with one bag of 2 Cog d4. More bags come from rewards between fights ([menus](../ui/menus.md)).

A rule, card or trait that names "the Satchel group" acts on the hero's first bag (leftmost on the HUD).

### 4.1 Rolling and reloading

- A dice group **rolls itself** when its cooldown ends and puts all its faces in the Tray (section 5).
- A **bag reloads only after all its dice are spent.** A face is spent when it leaves the Tray for any reason: filling a socket, being tapped, being Gifted or Spoiled, expiring or being pushed out by overflow. The bag's cooldown starts on the tick its last face is spent.
- So holding faces back is **greed**: it keeps options in the Tray but delays that bag's next roll.
- Bags reload independently of each other and of the class group.
- **Bigger bags reload slightly faster** than small ones, because they take longer to spend. A bag's reload is 4.0 s times its size multiplier:

| Bag size | 1 die | 2 dice | 3 dice |
|---|---|---|---|
| Multiplier | 1.0 | 0.93 | 0.85 |
| Reload | 4.0 s | 3.72 s | 3.4 s |

### 4.2 How many bags

- There is no belt limit: a hero may hold any number of bags.
- The number of bags held never affects rewards outside combat.
- **In combat, each bag beyond the first makes all of that hero's card cooldowns 10% slower.** The slowdown is additive: three bags give +20%. It applies to hand slots only, not to dice groups or the Move ([core rules section 3](core-rules.md#3-hero-kit)).

### 4.3 Quality against quantity

The value budget (section 3.1) is **per bag** and is shared across its dice.

- A **1-die bag** spends the whole budget on one die, so it is most likely a strong special: re-faced, weighted, a rare die or all three.
- **2- and 3-die bags** spread the budget, so their dice are mostly plain.

Bag generation for rewards must follow this.

### 4.4 Names, wear and HUD

- The player can name each bag. An unnamed bag shows a generated name.
- A bag shows wear over a run (scuffs, patches, a fraying cord). Wear is cosmetic.
- On the table HUD every dice group has its own **colour and pattern**, and its faces in the Tray carry the same edge, so a player can see which group a face came from and which bag is still waiting to be spent. The pattern alone tells groups apart, so the scheme is colour-blind safe; colours are checked like the signal colours in the [art and audio guide](../art-audio-guide.md).

### 4.5 Doubles and Jackpot

Matching is by symbols, never by numbers.

- **Doubles:** one roll of a dice group shows **two identical bright faces**: the same symbols and the same counts. Gain 1 Star.
- **Jackpot:** one roll shows **three identical bright faces**. Gain 2 Stars, and that group's next cooldown is skipped. For a bag, this reset happens at most once per Bell.
- Faces that are not bright (`force x1`, Motion, Ward, Star, Blank, Crack) never match. A 1-die bag cannot roll either; a 2-die bag cannot roll a Jackpot.

Every class group rolls Doubles on under 20% of rolls and a Jackpot on under 1% ([class overview](../classes/overview.md#dice-group-figures)).

### 4.6 Lantern Ghosts

A Lantern Ghost keeps its bags. They reload by the rules above at double cooldown, and the Ghost can Gift their faces ([core rules section 10](core-rules.md#10-downed-revive-and-defeat)). The class group does not roll for a Ghost.

## 5. The Tray

- Holds up to **6 faces** (Kitchen Witch 8). If a roll would overflow it, the oldest faces are discarded.
- Each face lasts **8 s**, shown as a ring that drains.
- Faces are spent by filling sockets on cards, or by tapping (Motion, Ward, Star).
- Faces never move between heroes unless a card says so (Gift).

## 6. Sink cards

Some cards accept **several faces at once**, so a hero can empty a big bag in one play and start its reload. A sink card deals its base 3 plus 1 per Force on the faces it takes; its other symbols count only where the card says so. About 1 card in 8 is a sink.
