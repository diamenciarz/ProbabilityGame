# Dice

This document is the source of truth for dice: faces, die types, tuned dice, bags, reloading and the Tray. The rest of the combat loop is in [core rules](core-rules.md). Data fields are in [data formats](../data-formats.md#dicedata).

## 1. Faces

| Face | Symbol | What it does |
|---|---|---|
| **Pips** (a number) | 1 to 6 | Fills [P] sockets; adds its value. |
| **Essence** | element icon | Fills [E] sockets; applies that element (see [elements](elements.md)). The element is fixed by the die's attunement. |
| **Motion** | arrow | Fills [M] sockets, **or tap it to make your class Move at once**, ignoring its cooldown and paying with the face instead of the Move's cost. |
| **Ward** | shield | Fills [W] sockets, **or tap it to gain 2 Ward.** |
| **Star** | star | Wild. Becomes any face you choose: Pips 4, any Essence, Motion or Ward. |
| **Blank** | none | Nothing. Discarded on landing. |
| **Crack** | crack | Resolves immediately when rolled: **Backlash**, you take 1 damage and the next cooldown of the group that rolled it grows by 1 s. Then it is discarded. Some classes change this. |

## 2. Die types

A die with an Essence face is attuned to one element, written as e.g. "Copper d8 (Brine)". These are the plain dice.

| Die | Faces | Avg pips per roll | P(Essence) | P(Star) | P(Crack) | Identity |
|---|---|---|---|---|---|---|
| Cog d4 | 1, 2, Motion, Ward | 0.75 | 0% | 0% | 0% | Safe, reactive |
| Brass d6 | 1, 2, 3, X, Ward, Blank | 1.00 | 16.7% | 0% | 0% | Safe, light element |
| Copper d8 | 1, 2, 3, 4, X, X, Motion, Crack | 1.25 | 25.0% | 0% | 12.5% | Workhorse |
| Witchbone d10 | 2, 3, 4, 5, 6, X, X, Star, Crack, Crack | 2.00 | 20.0% | 10.0% | 20.0% | High pips, risky |
| Moon d12 | 1, 2, 3, 4, 5, 6, X, X, X, X, Star, Crack | 1.75 | 33.3% | 8.3% | 8.3% | Essence-rich |
| Bent Coin d2 | Star, Crack | 0 | 0% | 50.0% | 50.0% | Pure gamble |

## 3. Tuned dice

A tuned die differs from a plain die in one or both of these ways:

- **Re-faced:** custom face values, for example a d6 with faces 2, 3, 4, 5, 6, 6.
- **Weighted:** each face has a weight, a small whole number. Weights [2, 1, 1, 1, 1, 1] make the first face twice as likely as each other face. Weights are never percentages or decimals, so the host's seeded rolls stay deterministic: a roll draws a whole number below the total weight and walks the faces.

A die can be both re-faced and weighted. A plain die has every weight 1.

### 3.1 Value budget

Every die is priced on one **value budget** that combines its mean and its variance. A tuned die feels good to roll but is never strictly better than a plain one: what it gains on one side of the budget it pays for on the other.

> **TBD (Playtest & Balance):** the formula that turns a die's faces and weights into its value, and the budget each bag size gets.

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
- **Bigger bags reload slightly faster** than small ones, because they take longer to spend. The starter bag (2 dice) reloads in 4.0 s.

> **TBD (Playtest & Balance):** the reload cooldown for 1-, 2- and 3-die bags. The curve must keep 3 dice faster than 2, and 2 faster than 1.

### 4.2 How many bags

- There is no belt limit: a hero may hold any number of bags.
- The number of bags held never affects rewards outside combat.
- **In combat, each bag beyond the first makes all of that hero's card cooldowns 5% slower.** The slowdown is additive: three bags give +10%. It applies to hand slots only, not to dice groups or the Move ([core rules section 3](core-rules.md#3-hero-kit)).

### 4.3 Quality against quantity

The value budget (section 3.1) is **per bag** and is shared across its dice.

- A **1-die bag** spends the whole budget on one die, so it is most likely a strong special: re-faced, weighted or both.
- **2- and 3-die bags** spread the budget, so their dice are mostly plain.

Bag generation for rewards must follow this.

### 4.4 Names, wear and HUD

- The player can name each bag. An unnamed bag shows a generated name.
- A bag shows wear over a run (scuffs, patches, a fraying cord). Wear is cosmetic.
- On the table HUD every dice group has its own **colour and pattern**, and its faces in the Tray carry the same edge, so a player can see which group a face came from and which bag is still waiting to be spent. The pattern alone tells groups apart, so the scheme is colour-blind safe; colours are checked like the signal colours in the [art and audio guide](../art-audio-guide.md).

### 4.5 Doubles and Jackpot

If one roll shows two identical faces that are either the same Essence or the same Pips value of 3 or more, gain 1 bonus Star. **Jackpot:** three identical such faces: gain 2 Stars and that group's next cooldown is skipped. A 1-die bag cannot roll either; a 2-die bag cannot roll a Jackpot.

Reference figures for every class group are in the [class overview](../classes/overview.md#dice-group-figures).

### 4.6 Lantern Ghosts

A Lantern Ghost keeps its bags. They reload by the rules above at double cooldown, and the Ghost can Gift their faces ([core rules section 10](core-rules.md#10-downed-revive-and-defeat)). The class group does not roll for a Ghost.

## 5. The Tray

- Holds up to **6 faces** (Kitchen Witch 8). If a roll would overflow it, the oldest faces are discarded.
- Each face lasts **8 s**, shown as a ring that drains.
- Faces are spent by filling sockets on cards, or by tapping (Motion, Ward, Star).
- Faces never move between heroes unless a card says so (Gift).

## 6. Sink cards

A few uncommon cards accept **several faces at once**, so a hero can empty a big bag in one play and start its reload. They are uncommon in draft offers, so they are rare in fights.
