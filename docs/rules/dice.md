# Dice

This document is the source of truth for dice: symbols, faces, die types, tuned dice, bags, reloading and the Tray. The rest of the combat loop is in [core rules](core-rules.md). Data fields are in [data formats](../data-formats.md#dicedata).

Dice carry **symbols only**. No face shows a number to add up, no face carries an element (each card prints its own, see [elements](elements.md)), and **no face can hurt its owner**: the worst a die can do is land a Blank, which costs time and nothing else. Every symbol has a use for every class, so any die is worth rolling for any hero and a Lantern Ghost can pass any face to anyone.

## 1. Symbols and faces

A **face** is a list of symbols, each with a count. This document writes a face as its symbol ids with counts, for example `force x2` or `force x1, hook x1`. The face's art shows each symbol icon as many times as its count. A **Blank** is a face with no symbols.

### 1.1 Symbols

There are four **common** symbols, one for each job a hero has in a fight, and four **rare** symbols, each found on one die type only. Every symbol does two things: it boosts a card when added to it, and it has a **basic use** the hero can always take with no card at all, so no face is ever stuck in the Tray.

| Id | Name | Kind | Icon | Added to a card | Basic use (no card selected) |
|---|---|---|---|---|---|
| `force` | Force | common: power | brass piston | Fills [F] sockets. The card says what each Force gives (most often +2 damage per Force) or how much it needs ("[F] 2+": one face with 2 or more Force). | **Charge:** your next card's main number gains +1 per Force (core rules 5.3). Charge waits on the hero until a card is played, up to +3. |
| `motion` | Motion | common: position | teal arrow | Fills [M] sockets. The card says what each Motion gives (most often +1 range, +1 push or +1 hex moved). | **Step:** make your class Move at once, ignoring its cooldown and its cost. The face also fills the Move's [M] socket. |
| `ward` | Ward | common: protection | steel shield | Fills [W] sockets. The card says what each Ward gives (most often you gain 2 Ward per Ward, or a protective rider). | **Cover:** gain 2 Ward per Ward. |
| `spring` | Spring | common: tempo | coiled mainspring | Fills [S] sockets. The card says what each Spring gives (most often its hand slot locks 2 s less per Spring, never below half the cooldown, or a Rite lasts 1 more Bell). | **Wind:** 1 s off one of your clocks per Spring: a locked hand slot or your Move. Clicking the face winds the locked slot with the most time left; dragging it onto the Move winds that instead. |
| `hook` | Hook | rare | iron grapnel | After the card resolves, its first unit hit is pulled 1 hex towards you per Hook. | **Haul:** the nearest monster within 3 is pulled 1 hex towards you per Hook. |
| `fork` | Fork | rare | tuning fork | The card's first damage also hits the nearest other monster within 2 hexes of its first unit hit, for half that damage, rounded up. | **Spark:** 1 damage per Fork to the nearest monster within 2. |
| `poppet` | Poppet | rare | stitched witch's doll | After the card resolves, the hero nearest its first target (you included) gains 3 Ward per Poppet. | **Stand-in:** the hero with the least HP within 4 (you included) gains 3 Ward per Poppet. |
| `key` | Skeleton Key | rare | long brass key | The card ignores Riposte and breaks the Barnacle shell of every unit it hits ([core rules section 6.5](core-rules.md#65-guards-riposte-and-barnacle)). | **Pick:** the nearest guarded monster within 3 loses its Riposte and Barnacle shell until the next Bell. |
| `blank` | Blank | none | faint dashed ring | Never enters the Tray (section 4.1). | None needed: it rerolls by itself once the rest of its roll is spent. |

- Counts always add. `force x3` is three Force; a welded `ward x2` (section 4.5) Covers for 4.
- A basic use whose target is missing (Haul or Spark with no monster in reach, Wind with every clock ready) still spends the face and does nothing. The game greys that face's basic-use icon so the player can see it would be wasted.
- A **first unit hit** is the unit a card was aimed at; for a line or an area, the unit hit that stands nearest the hero. Hook, Fork and Poppet use it.

### 1.2 Adding faces to a card

The full input flow is in [core rules section 5.5](core-rules.md#55-sockets-dice-modify-cards). In short: select a card, click the faces to add, then fire.

- A face goes into **one socket** that reads one of its symbols, and that socket reads only its own symbol: Force in [F], Motion in [M], Ward in [W], Spring in [S]. A card with two [F] sockets adds both faces' Force.
- An **[Any]** socket takes any face. The card says what each symbol gives in it, as in "[Any]: +2 damage per Force, +1 range per Motion, 2 Ward per Ward, 2 s less lock per Spring".
- **Rare faces.** Every card has one **rare slot** that takes any face with a rare symbol. In the rare slot only the rare symbol counts. A rare face in a socket that reads its common symbol counts both. A card applies each rare symbol once, unless a welded face carries it twice.
- "[F] 2+" needs one face with 2 or more Force. Two `force x1` faces in two [F] sockets do not meet it.

### 1.3 Bright faces

A face is **bright** when it carries a rare symbol or a count of 2 or more of one common symbol. Bright faces have a thin brass rim inside the die's window, so a player sees at once which faces can weld (section 4.5).

## 2. Die types

**Every die is a d6.** A die type is a themed name for one set of exactly six faces; there are no other die shapes. A die's identity and quality come only from its six faces: which symbols they carry, and how many are Blank. Every face is equally likely. Each face is one entry, in face order; repeated faces are written out.

| Die | Id | Faces |
|---|---|---|
| Plain | `plain` | `force x1`; `force x1`; `force x1`; `force x2`; `force x2`; `force x3` |
| Cog | `cog` | `force x1`; `force x1`; `motion x1`; `ward x1`; `spring x1`; `blank` |
| Brass | `brass` | `force x1`; `force x2`; `motion x1`; `ward x1`; `spring x1`; `blank` |
| Copper | `copper` | `force x1`; `force x1`; `force x2`; `motion x1`; `ward x1`; `spring x1` |
| Witchbone | `witchbone` | `force x2`; `force x3`; `motion x1`; `ward x1`; `blank`; `blank` |
| Moon | `moon` | `force x1`; `force x2`; `motion x1`; `motion x1`; `ward x1`; `ward x1` |
| Bent Coin | `bent_coin` | `force x1`; `force x1`; `force x1`; `blank`; `blank`; `blank` |
| Clockwork | `clockwork` | `force x1`; `force x1`; `motion x1`; `ward x1`; `spring x1`; `spring x1` |
| Grapnel | `grapnel` | `force x1`; `force x1`; `motion x1`; `ward x1`; `spring x1`; `force x1, hook x1` |
| Fork | `fork` | `force x1`; `force x2`; `motion x1`; `ward x1`; `force x1, fork x1`; `blank` |
| Poppet | `poppet` | `force x1`; `force x1`; `ward x1`; `spring x1`; `ward x1, poppet x1`; `blank` |
| Lockpick | `lockpick` | `force x1`; `force x2`; `force x2`; `force x3`; `force x1, key x1`; `blank` |

Each rare symbol sits on one die type only and always shares its face with a common symbol, so a rare face fits a socket as well as the rare slot. Blanks set how fast a die delivers: the more Blanks, the more often it makes its owner wait. Odds per die (from `tools/balance/dice/symbols.py`; "Avg Force" is per face that lands, since a Blank rerolls until it lands one):

| Die | Avg Force | P(Force) | P(Force 2+) | P(Motion) | P(Ward) | P(Spring) | P(rare) | P(Blank) | Identity |
|---|---|---|---|---|---|---|---|---|---|
| Plain | 1.67 | 100% | 50% | 0% | 0% | 0% | 0% | 0% | Baseline for pricing |
| Cog | 0.40 | 33% | 0% | 17% | 17% | 17% | 0% | 17% | A bit of everything, light: the starter die |
| Brass | 0.60 | 33% | 17% | 17% | 17% | 17% | 0% | 17% | Light and even |
| Copper | 0.67 | 50% | 17% | 17% | 17% | 17% | 0% | 0% | Workhorse, never waits |
| Witchbone | 1.25 | 33% | 33% | 17% | 17% | 0% | 0% | 33% | Heavy Force, slow |
| Moon | 0.50 | 33% | 17% | 33% | 33% | 0% | 0% | 0% | Moving and guarding, never waits |
| Bent Coin | 1.00 | 50% | 0% | 0% | 0% | 0% | 0% | 50% | Gamble on time |
| Clockwork | 0.33 | 33% | 0% | 17% | 17% | 33% | 0% | 0% | Tempo |
| Grapnel | 0.50 | 50% | 0% | 17% | 17% | 17% | 17% Hook | 0% | Pulls |
| Fork | 0.80 | 50% | 17% | 17% | 17% | 0% | 17% Fork | 17% | Echoing hits |
| Poppet | 0.40 | 33% | 0% | 0% | 33% | 17% | 17% Poppet | 17% | Guards a friend |
| Lockpick | 1.80 | 83% | 50% | 0% | 0% | 0% | 17% Key | 17% | Breaks guards; Satchel only |

The Grapnel, Fork and Poppet dice each sit in one class's dice group ([core rules section 16.2](core-rules.md#162-dice)) and can also be drawn as Satchel dice. The Lockpick is only a Satchel die. Odds for every class group are in the [class overview](../classes/overview.md#dice-group-figures).

### 2.1 How a die is shown

- **In a fight** the class dice group shows its dice as d6 bodies in the group's colour and pattern, seen from above, with the landed face in each window ([the table HUD](../design/ui-table.md)). A Satchel bag is shown by its **name only**; hovering over it shows its dice as 2 × 3 face grids ([HUD](../ui/hud.md)).
- **Between games** (loadout, rewards, the Satchel, the Codex) a die is shown as a **2 × 3 grid of its six face pictures**, in face order, left to right and top to bottom, framed in its bag's colour and pattern. Blanks show the faint dashed ring. A player reads a die's whole identity at a glance: how much Force, which other symbols, and how many Blanks. Hovering a face shows its symbols with counts and their rules.

## 3. Tuned dice

A tuned die is **re-faced**: it has custom faces, for example `force x3`; `force x3`; `blank`; `blank`; `blank`; `blank`. Like every die it has exactly six faces, each equally likely: there are no weights. A die's quality is tuned by its symbols and by **how many Blanks** it has, so a strong face is paid for with waiting, never with harm. A die has at most 4 Blank faces.

### 3.1 Value budget

Every die is priced on one **value budget**, so a tuned die feels good to roll but is never strictly better than a plain one.

- **Face price** = the sum of its symbols' prices × their counts. `force x2` costs 4.8; `force x1, hook x1` costs 4.4. A Blank has no price.
- **Blank factor.** A Blank costs time, not a face: it rerolls once the rest of its roll is spent. With b the share of the die's faces that are Blank, the die keeps **1 − 0.15 b − 0.25 b²** of its value. With 1 to 4 Blanks of 6 the die keeps 0.97, 0.92, 0.86 and 0.79. The curve is fitted to a timed model of a 1-die bag (`symbols.py`, 0.5 faces spent per second, which measures 0.98, 0.94, 0.89 and 0.80); a 2-die bag loses less, so the curve is the cautious one.
- **Die price, alone in a bag** = the mean price of its faces that are not Blank × its Blank factor.
- **Die price, in a bag of 2 or 3** = that price + **Σ P(f)² × price(f)**, summed over its bright faces f (section 1.3), where P(f) is the chance of rolling that face. The term is the value of welding (section 4.5). Two bright faces count as the same f only if they are identical.
- **Bag price** = the sum of its dice prices.
- **Budget:** every bag has 6.0. A bag is legal when its price is 6.0 or less.

**Symbol prices:**

| Symbol | `force` | `motion` | `ward` | `spring` | `hook` | `fork` | `poppet` | `key` | `blank` |
|---|---|---|---|---|---|---|---|---|---|
| Price per count | 2.4 | 1.0 | 0.5 | 1.0 | 2.0 | 2.0 | 1.5 | 1.5 | 0 |

**Example dice** (exact; `tools/balance/dice/symbols.py` prints the shipped dice):

| Die (six faces) | Avg Force per landed face | Alone | In a bag of 2 or 3 |
|---|---|---|---|
| Plain | 1.67 | 4.00 (baseline) | 4.73 |
| `force x1` ×2, `motion x1`, `blank` ×3 | 0.67 | 1.67 | 1.67 (three fit in a bag) |
| `force x2` ×2, `motion x1` ×2, `spring x1` ×2 | 0.67 | 2.27 | 2.80 (two fit in a bag) |
| `force x3` ×2, `blank` ×4 | 3.00 | 5.68 (legal) | 6.48 (illegal) |
| `force x3` ×3, `blank` ×3 | 3.00 | 6.21 (illegal) | 8.01 (illegal) |
| `force x2` ×3, `force x3` ×3 | 2.50 | 6.00 (legal) | 9.00 (illegal) |
| Cog | 0.40 | 1.41 | 1.41 (three fit in a bag: 4.23) |
| Copper + Witchbone | | | 2.15 + 3.45 = 5.60 (legal bag) |

## 4. Bags

Every hero has:

- **Class dice group:** 2 to 4 dice fixed by class, with the class cooldown ([core rules section 16.2](core-rules.md#162-dice)).
- **Satchel:** the hero's **bags**. A bag holds 1 to 3 dice and is one dice group with its own cooldown. Every hero starts with one bag of 2 Cog dice, which between them show every common symbol. More bags come from rewards between fights ([menus](../ui/menus.md)).

A rule, card or trait that names "the Satchel group" acts on the hero's first bag (leftmost on the HUD).

### 4.1 Rolling, Blanks and reloading

- A dice group **rolls itself** when its cooldown ends and puts all its faces in the Tray (section 5).
- **Blanks wait on the die.** A die that lands a Blank stays in its group's frame showing the dashed ring; the Blank never enters the Tray and never expires.
- **Blanks reroll by themselves.** Once every other face of that roll has been spent, every waiting Blank of the group rerolls at once, with no player action (a 0.5 s tumble), and the faces it lands join the Tray. A Blank that lands again waits again and rerolls once the faces from that reroll are spent. A roll that lands only Blanks rerolls them at once.
- A **bag reloads only after all its dice are spent**: every face it put in the Tray has left the Tray, and no Blank of it is waiting. A face is spent when it leaves the Tray for any reason: added to a card that fires, used for its basic use, Gifted, Spoiled, expired or pushed out by overflow. The bag's cooldown starts on the tick its last face is spent.
- The class group rolls on its own cooldown. If that cooldown ends while a Blank of it is still waiting, the new roll replaces it.
- So holding faces back is **greed**: it keeps options in the Tray but delays that bag's Blanks and its next roll.
- There is no reroll button. A face leaves the Tray only by being used or lost, and only a card verb (core rules 5.7: Flip, Set, Gift) changes or moves one.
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

- A **1-die bag** spends the whole budget on one die, so it is most likely a strong special: a re-faced die with big faces and several Blanks, or a rare die.
- **2- and 3-die bags** spread the budget, so their dice are mostly plain.

Bag generation for rewards must follow this.

### 4.4 Names, wear and HUD

- **Every bag has a name.** When a player adds a bag to their loadout they are asked to name it, with all its dice shown below the name field as 2 × 3 face grids ([menus](../ui/menus.md#naming-a-bag)). The field starts with a generated name, so pressing Enter keeps it. The bag's name is shown wherever the bag appears: in combat the bag is shown by its name alone, on its tag; between games it heads the bag's dice grids in the Satchel, reward and loadout screens. The player can rename a bag from the Satchel at any time between fights.
- A bag shows wear over a run (scuffs, patches, a fraying cord). Wear is cosmetic.
- **Every bag has a look: a colour and a pattern** (stripes, dots, checks, waves and so on; 8 colours × 8 patterns). The bag and **every die in it** are drawn in that colour and pattern, so a die is tied to its bag at a glance, and its faces in the Tray carry the same edge. The look is set when the bag is named: the first look whose colour and pattern both differ from the hero's other groups is offered, and the player can change it. In a party, a group whose look another group already has is shown with a free pattern for that fight, so no two groups in a fight look alike. Class dice groups have looks too. The pattern alone tells groups apart, so the scheme is colour-blind safe ([art and audio guide](../art-audio-guide.md#24-dice-bags)).
- A waiting Blank shows as a dashed ring on its die in the class group frame, or beside the bag's name for a bag, with a small ring that fills as the rest of the roll is spent.

### 4.5 Doubles and Jackpot: welding

Matching is by symbols, never by numbers, and is judged on the roll as it first lands.

- **Doubles:** one roll of a dice group shows **two identical bright faces** (the same symbols and the same counts). They **weld** into one face carrying both faces' symbols: two `force x2` become one `force x4`; two `force x1, hook x1` become `force x2, hook x2`.
- **Jackpot:** one roll shows **three identical bright faces**. All three weld into one face, and that group's next cooldown is skipped. For a bag, this reset happens at most once per Bell.
- Faces that are not bright (one Motion, Ward, Spring or Force, or a Blank) never match. A 1-die bag cannot weld; a 2-die bag cannot roll a Jackpot.
- A welded face is one face: it fills one socket with its whole count, and it is spent as one face.

Every class group welds on under 8% of rolls and rolls a Jackpot on under 1% ([class overview](../classes/overview.md#dice-group-figures)).

### 4.6 Lantern Ghosts

A Lantern Ghost keeps its bags. They reload by the rules above at double cooldown, and the Ghost can Gift their faces ([core rules section 10](core-rules.md#10-downed-revive-and-defeat)). The class group does not roll for a Ghost. Every face a Ghost passes is useful to its receiver: every common symbol has a socket in every class's cards, every rare fits any card's rare slot, and every symbol has a basic use.

## 5. The Tray

- Holds up to **6 faces** (Kitchen Witch 8). If a roll would overflow it, the oldest faces are discarded.
- Each face lasts **8 s**, shown as a ring that drains.
- Faces are spent by adding them to a card that fires, or by their basic use (section 1.1).
- Faces never move between heroes unless a card says so (Gift).

## 6. Sink cards

Some cards accept **several faces at once** in [Any] sockets, so a hero can empty a big bag in one play and start its reload. A sink card deals its base 3, plus 1 per Force on the faces it takes, and each card says what its other symbols give. About 1 card in 8 is a sink.

## 7. Why these symbols

Each symbol answers one design pillar ([vision](../vision.md)) and has one job no other symbol does.

| Symbol | Pillar | Why it earns its place |
|---|---|---|
| Force | Dice modify cards | The one scaling resource. Every class's damage, HP and size numbers grow with it in whole steps, and Charge lets it feed any card. |
| Motion | Telegraphs and friendly fire | Getting out of a line, or pushing a monster into one, is half of every fight. Step turns any Motion into a free Move. |
| Ward | Telegraphs | The answer when moving is wrong: brace for a Dread hit, cover a friend with a card's rider. Cover never needs a target. |
| Spring | Cooldown timing | The clock is the game's core tension; Spring is the only face that buys time back, so holding or spending it is a timing choice. |
| Hook, Fork, Poppet, Key | Co-op, telegraphs, guards | Each rare adds one effect any card can carry, gives its die a clear identity, and has a basic use that needs no card. |
| Blank | Cooldown timing | The only cost a die can have: waiting. It never harms and always comes back as a real face. |

Candidates that were cut:

- **Star (wild):** a face that is every face makes every choice the same and blurs die identity. Cards that reward a player give a `force x2` face or a Hasten.
- **Crack:** a face that hurts breaks the rule that ignoring a die only wastes it, so no face and no trait punishes a roll.
- **Essence (element faces):** elements live on cards, so a party's elements come from its classes, not its luck.
- **Ratchet** (rare tempo): Spring does its job as a common.
- **Mirror** (copy another face): a Star by another name.
- **Echo** (replay the card): doubles a card's output for free and undercuts card cooldowns.
- **Lantern** (a common for helping allies): dead in solo play. Gift, Poppet and co-op bonuses carry the co-op pillar instead.
- **Lens** (rotate an aimed card): overlaps Ink's Blotted and the Notary's identity.
