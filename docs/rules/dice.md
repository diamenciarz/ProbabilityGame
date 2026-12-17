# Dice

This document is the source of truth for dice: symbols, faces, die types, tuned dice, bags, reloading and the Tray. The rest of the combat loop is in [core rules](core-rules.md). Data fields are in [data formats](../data-formats.md#dicedata).

Dice carry **symbols only**. No face shows a number to add up, no face carries an element (each card prints its own, see [elements](elements.md)), and **no face can hurt its owner**: the worst a die can do is land a Blank, which costs time and nothing else. Every symbol has a use for every class, so any die is worth rolling for any hero and a Lantern Ghost can pass any face to anyone.

## 1. Symbols and faces

A **face** is a list of symbols, each with a count. This document writes a face as its symbol ids with counts, for example `force x2` or `force x1, hook x1`. The face's art shows each symbol icon as many times as its count. A **Blank** is a face with no symbols.

### 1.1 Symbols

There are four **common** symbols, one for each job a hero has in a fight, and four **rare** symbols. Among the named die types each rare sits on one type only; the bag generator can put any rare on a tuned die (section 8.3), at most one rare face per die. Every symbol does two things: it boosts a card when added to it, and it has a **basic use** the hero can always take with no card at all, so no face is ever stuck in the Tray.

| Id | Name | Kind | Icon | Added to a card | Basic use (no card selected) |
|---|---|---|---|---|---|
| `force` | Force | common: power | brass piston | Fills [F] sockets. The card says what each Force gives (most often +2 damage per Force) or how much it needs ("[F] 2+": one face with 2 or more Force). | **Charge:** your next card's main number gains +1 per Force (core rules 5.3). Charge waits on the hero until a card is played, up to +3. |
| `motion` | Motion | common: position | teal arrow | Fills [M] sockets. The card says what each Motion gives (most often +1 range, +1 push or +1 hex moved). | **Step:** make your class Move at once, ignoring its cooldown and its cost. The face also fills the Move's [M] socket. |
| `ward` | Ward | common: protection | steel shield | Fills [W] sockets. The card says what each Ward gives (most often you gain 3 Ward per Ward, or a protective rider). | **Cover:** gain 2 Ward per Ward. |
| `spring` | Spring | common: tempo | coiled mainspring | Fills [S] sockets. The card says what each Spring gives (most often its hand slot locks 2 s less per Spring, never below half the cooldown, or a Rite lasts 1 more Bell). | **Wind:** 1 s off one of your clocks per Spring: a locked hand slot or your Move. Clicking the face winds the locked slot with the most time left; dragging it onto the Move winds that instead. |
| `hook` | Hook | rare | iron grapnel | After the card resolves, its first unit hit is pulled 1 hex towards you per Hook. | **Haul:** the nearest monster within 3 is pulled 1 hex towards you per Hook. |
| `fork` | Fork | rare | tuning fork | The nearest other monster within 2 hexes of the card's first unit hit (of you, if the card hits no monster) takes half the card's first damage, rounded up, and at least 2. | **Spark:** 1 damage per Fork to the nearest monster within 2. |
| `poppet` | Poppet | rare | stitched witch's doll | After the card resolves, the hero nearest its first target (you included) gains 3 Ward per Poppet. | **Stand-in:** the hero with the least HP within 4 (you included) gains 3 Ward per Poppet. |
| `key` | Skeleton Key | rare | long brass key | The card ignores Riposte and breaks the Barnacle shell of every unit it hits ([core rules section 6.5](core-rules.md#65-guards-riposte-and-barnacle)). | **Pick:** the nearest guarded monster within 3 loses its Riposte and Barnacle shell until the next Bell. |
| `blank` | Blank | none | faint dashed ring | Never enters the Tray (section 4.1). | None: it counts as used. It stays on its die until the group rolls again. |

- Counts always add. `force x3` is three Force; a welded `ward x2` (section 4.5) Covers for 4.
- A basic use whose target is missing (Haul or Spark with no monster in reach, Wind with every clock ready) still spends the face and does nothing. The game greys that face's basic-use icon so the player can see it would be wasted.
- A **first unit hit** is the unit a card was aimed at; for a line or an area, the unit hit that stands nearest the hero. Hook, Fork and Poppet use it.

### 1.2 Adding faces to a card

The full input flow is in [core rules section 5.5](core-rules.md#55-sockets-dice-modify-cards). In short: select a card, click the faces to add, then fire.

- A face goes into **one socket** that reads one of its symbols, and that socket reads only its own symbol: Force in [F], Motion in [M], Ward in [W], Spring in [S]. A card with two [F] sockets adds both faces' Force.
- An **[Any]** socket takes any face. The card says what each symbol gives in it, as in "[Any]: +2 damage per Force, +1 range per Motion, 2 Ward per Ward, 2 s less lock per Spring".
- **Rare faces.** Every card has one **rare slot** that takes any face with a rare symbol. In the rare slot only the rare symbol counts. A Hook, Poppet or Skeleton Key there gives the card its rider and also does its basic use (Haul, Stand-in or Pick) as the card resolves; a Fork gives its rider. A rare face in a socket that reads its common symbol counts both. A card applies each rare symbol once, unless a welded face carries it twice.
- "[F] 2+" needs one face with 2 or more Force. Two `force x1` faces in two [F] sockets do not meet it.
- **A Step on a card.** A card can say that a Motion face in its [M] socket also gives a **Step**: the hero's next class Move before the next Bell ignores its cooldown and its cost, and counts that face in its own [M] socket, exactly as Step does. An unused Step is lost at the Bell. This is how an [M] rider beats Step: the card gives Step and its own rider on top.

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

Among the named die types below, each rare symbol sits on one type only; generated bags put rares on any tuned die, at most one rare face per die (section 8.4). A rare always shares its face with a common symbol, so a rare face fits a socket as well as the rare slot. Blanks set how fast a die delivers: the more Blanks, the more often it makes its owner wait. Odds per die (from `tools/balance/dice/symbols.py`; "Avg Force" is per face that is not a Blank):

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
| Lockpick | 1.80 | 83% | 50% | 0% | 0% | 0% | 17% Key | 17% | Breaks guards; in no class group |

The Grapnel, Fork and Poppet dice each sit in one class's dice group ([core rules section 16.2](core-rules.md#162-dice)); the Lockpick sits in none. Their rares, and the Lockpick's Skeleton Key, also turn up on the tuned dice of generated bags (section 8.3). Odds for every class group are in the [class overview](../classes/overview.md#dice-group-figures).

### 2.1 How a die is shown

- **In a fight** the class dice group shows its dice as d6 bodies in the group's colour and pattern, seen from above, with the landed face in each window ([the table HUD](../design/ui-table.md)). A Satchel bag is shown by its **name only**; hovering over it shows its dice as 2 × 3 face grids ([HUD](../ui/hud.md)).
- **Between games** (loadout, rewards, the Satchel, the Codex) a die is shown as a **2 × 3 grid of its six face pictures**, in face order, left to right and top to bottom, framed in its bag's colour and pattern. Blanks show the faint dashed ring. A player reads a die's whole identity at a glance: how much Force, which other symbols, and how many Blanks. Hovering a face shows its symbols with counts and their rules.

## 3. Tuned dice

A tuned die is **re-faced**: it has custom faces, for example `force x3`; `force x3`; `blank`; `blank`; `blank`; `blank`. Like every die it has exactly six faces, each equally likely: there are no weights. A die's quality is tuned by its symbols and by **how many Blanks** it has, so a strong face is paid for with waiting, never with harm. A die has at most 4 Blank faces. Satchel bags are made of tuned dice by the bag generator (section 8).

### 3.1 Value model

A bag is valued by the **useful symbols per second** it gives its owner, counted in Force units. The same model prices every lever a bag generator can pull, so a bag's hidden score (section 8) means about the same value whether it went into cooldown, into more dice or into better faces.

**Symbol worth** is the symbol's price divided by Force's price:

| Symbol | `force` | `motion` | `ward` | `spring` | `hook` | `fork` | `poppet` | `key` | `blank` |
|---|---|---|---|---|---|---|---|---|---|
| Price per count | 2.4 | 1.0 | 0.5 | 1.0 | 2.0 | 2.0 | 1.5 | 1.5 | 0 |
| Worth per count | 1.00 | 0.42 | 0.21 | 0.42 | 0.83 | 0.83 | 0.63 | 0.63 | 0 |

- **Face worth** = the sum of its symbols' worth × their counts. `force x2` is worth 2.00; `force x1, hook x1` 1.83.
- **Die worth q** = the mean worth of its faces that are not Blank. The model prices every die as one landed face per roll and charges Blanks as time (R below).
- **Bag value** V = Q / T, with n dice and cooldown C:
  - **Q** = Σ q over its dice × the share of its faces the model counts as kept. A player spends one face every τ seconds over a pricing horizon of 8 s (`face_lifetime_seconds` in the generator config), so a roll keeps min(n, 8 / τ + 0.5) faces.
  - **T**, the seconds one cycle takes = C + (faces kept) × τ + R × 1.0 s − P(Doubles) × τ − P(Jackpot) × C.
  - **R** is the Blank penalty in rounds: the largest, over the bag's dice, of how many times each lands a Blank in a row. With b_i a die's Blank share, R = Σ over r ≥ 1 of (1 − Π_i (1 − b_i^r)). A round costs 1.0 s.
  - A Doubles weld spends two faces as one (saves τ); a Jackpot skips the next cooldown (saves C). P(Doubles) and P(Jackpot) are judged on the first landing (section 4.5).
- **Reference playstyle**: the worths above and τ = 1.5 s per face. A playstyle is a set of symbol worths and a τ: a hero whose cards want Motion values Motion higher, a hero with many cheap cards spends faces faster.
- The **starter bag** (2 Cog, 3.7 s) is worth 0.172 Force per second at the reference playstyle.

`tools/balance/dice/bag_gen.py` and `core/campaign/bag_generator.gd` compute V. V is a pricing score that ranks bags: in a fight faces never expire and Blanks never reroll (section 4.1), so V is not a bag's exact rate. A timed event sim of the model (faces spent at random times within the 8 s horizon, Blank rounds, welds, Jackpots) lands within −7% to +3% of V for 80% of bags, with a rank correlation of 0.997 ([balance](../balance.md#bag-rarity)).

### 3.2 Lever prices

A **point** is +1% of a bag's value at the reference playstyle. A lever costs the points it adds: log(V after / V before) / log(1.01). Prices therefore depend on the bag: a second off the cooldown is worth more to a bag that cycles fast, a better face is worth more on a die that rolls alone. On three reference bags of Brass dice (`force x1`; `force x2`; `motion x1`; `ward x1`; `spring x1`; `blank`):

| Lever | Tempo: 1 Brass, 3.0 s (score 1310) | Steady: 2 Brass, 5.0 s (1431) | Burst: 3 Brass, 7.0 s (1483) |
|---|---|---|---|
| Cooldown 1 s shorter | 24.0 | 12.9 | 8.8 |
| Cooldown 0.1 s shorter | 2.2 | 1.2 | 0.8 |
| Extra die (another Brass) | 39.7 | 23.7 | (3 dice is the most) |
| One less Blank (it becomes `force x1`) | 8.3 | 4.1 | 2.6 |
| Symbol upgrade (`force x1` to `force x2`) | 22.2 | 12.2 | 8.9 |
| Extra common symbol (`ward x1` to `motion x1, ward x1`) | 9.9 | 5.1 | 3.4 |
| Rare symbol (`force x1` to `force x1, hook x1`) | 18.8 | 9.9 | 6.7 |

- In the value model a Blank is cheap to keep: it costs one 1.0 s round each time it lands, never a face. So a Blank turned into a weak face can lower a die's worth. The generator does not buy Blanks off: a bag's Blank count comes from its class (section 8.3).
- An extra die is the dearest lever: it adds a whole face per roll for one τ of spending, and it spreads the cooldown over more faces.
- Points are additive in log value: 70 points double a bag's value.

## 4. Bags

Every hero has:

- **Class dice group:** 2 to 4 dice fixed by class, with the class cooldown ([core rules section 16.2](core-rules.md#162-dice)).
- **Satchel:** the hero's **bags**. A bag holds 1 to 3 dice and is one dice group with **its own cooldown**, 2.5 to 9.0 s. Every hero can always take the **starter bag**: 2 Cog dice with a 3.7 s cooldown, which between them show every common symbol; it never runs out. Every other bag comes from the campaign's **bag pool** (section 8.7), filled by clearing Nights; each is generated with a hidden score and a visible rarity class (section 8).

A rule, card or trait that names "the Satchel group" acts on the hero's first bag (leftmost on the HUD).

### 4.1 Rolling, Blanks and reloading

The same rule holds for every dice group: the class group and each bag.

- A dice group **rolls itself** when it is ready and puts all its faces in the Tray (section 5).
- **Blanks stay on the die.** A die that lands a Blank stays in its group's frame showing the dashed ring. The Blank never enters the Tray and **counts as used**. It never rerolls by itself; only a card does that (Riddle the Grate).
- **Faces never expire.** A rolled face waits in the Tray, or in a socket, until it is used.
- **A group waits until every die of its roll is used or Blank.** A face is used when it leaves the Tray for any reason: added to a card that fires, used for its basic use, Gifted, held as Collateral or pushed out by overflow. A face in a socket is used when its card fires; sent back to the Tray, it is unused again.
- **Then its cooldown starts**, on the tick the last face that is not a Blank is used: a bag's reload, or the class group's own cooldown. A roll that lands only Blanks starts the cooldown at once.
- When the cooldown ends the group is ready and rolls again. A new roll clears the Blanks of the last one.
- So holding faces back is **greed**: it keeps options in the Tray but delays that group's next roll.
- There is no reroll button. A face leaves the Tray only by being used or lost, and only a card verb (core rules 5.7: Flip, Set, Gift) changes or moves one.
- Every group runs independently: each bag and the class group has its own roll and its own clock.
- **Each bag has its own cooldown**, from 2.5 to 9.0 s in 0.1 s steps, set when the bag is generated and shown in the Satchel and on the bag's hover. Rarer bags cycle faster: the median cooldown runs from about 6 s for Hedge to 4 s for Aetherbound (section 8.3). Within a class a **burst** bag has more or stronger dice and a longer cooldown, a **tempo** bag fewer dice and a shorter one.

### 4.2 How many bags

- **Before each Night, each hero takes up to 4 bags** from the campaign's pool (or the starter bag); the lobby shows the pool split by rarity ([menus](../ui/menus.md)). A bag one hero takes is not in the pool for the others that Night.
- **Bags can be traded between fights** of a Night: any hero may hand a bag to another, who then holds it under the same limit (section 8.6). At the end of the Night, won or lost, every bag goes back to the pool.
- The number of bags held never affects rewards outside combat.
- **In combat, each bag beyond the first makes all of that hero's card cooldowns 10% slower.** The slowdown is additive: three bags give +20%. It applies to hand slots only, not to dice groups or the Move ([core rules section 3](core-rules.md#3-hero-kit)).

### 4.3 Rarity

Every bag has a **hidden score** and a **visible rarity class** (section 8). The score sets the bag's value; the class tells the player roughly how good it is. The class also sets the bag's shape: rarer bags have fewer Blanks and shorter cooldowns. Equal score means about equal value at the reference playstyle, whether the bag is one strong die or three lighter ones, slower or faster than its class's median, so no split is the right one for everyone: a hero who spends faces fast gets more from many dice and a short cooldown, a hero who spends them slowly from one strong die.

### 4.4 Names, wear and HUD

- **Every bag has a name.** When a player adds a bag to their loadout they are asked to name it, with all its dice shown below the name field as 2 × 3 face grids ([menus](../ui/menus.md#naming-a-bag)). The field starts with a generated name, so pressing Enter keeps it. The bag's name is shown wherever the bag appears: in combat the bag is shown by its name alone, on its tag; between games it heads the bag's dice grids in the Satchel, reward and loadout screens. The player can rename a bag from the Satchel at any time between fights.
- A bag shows wear the more Nights it has been carried in (scuffs, patches, a fraying cord). Wear is cosmetic.
- **Every bag has a look: a colour and a pattern** (stripes, dots, checks, waves and so on; 8 colours × 8 patterns). The bag and **every die in it** are drawn in that colour and pattern, so a die is tied to its bag at a glance, and its faces in the Tray carry the same edge. The look is set when the bag is named: the first look whose colour and pattern both differ from the hero's other groups is offered, and the player can change it. In a party, a group whose look another group already has is shown with a free pattern for that fight, so no two groups in a fight look alike. Class dice groups have looks too. The pattern alone tells groups apart, so the scheme is colour-blind safe ([art and audio guide](../art-audio-guide.md#24-dice-bags)).
- **Rarity shows on the bag's tag and drawstring, never on its colour or pattern**, which stay free to tell groups apart. The tag's metal and its number of rivets (1 to 6) give the class (section 8.5), the drawstring matches the tag, and the class name is printed small under the bag's name wherever the name is shown between games. In combat the tag carries the bag's name on the class's metal.
- A Blank shows as a dashed ring on its die in the class group frame, or beside the bag's name for a bag, until the group rolls again.

### 4.5 Doubles and Jackpot: welding

Matching is by symbols, never by numbers, and is judged on the roll as it first lands.

- **Doubles:** one roll of a dice group shows **two identical bright faces** (the same symbols and the same counts). They **weld** into one face carrying both faces' symbols: two `force x2` become one `force x4`; two `force x1, hook x1` become `force x2, hook x2`.
- **Jackpot:** one roll shows **three identical bright faces**. All three weld into one face, and that group's next cooldown is skipped: once its roll is used, it is ready at once. This happens at most once per Bell per group.
- Faces that are not bright (one Motion, Ward, Spring or Force, or a Blank) never match. A 1-die bag cannot weld; a 2-die bag cannot roll a Jackpot.
- A welded face is one face: it fills one socket with its whole count, and it is spent as one face.

Every class group welds on under 8% of rolls and rolls a Jackpot on under 1% ([class overview](../classes/overview.md#dice-group-figures)).

### 4.6 Lantern Ghosts

A Lantern Ghost keeps its bags. They reload by the rules above at double cooldown, and the Ghost can Gift their faces ([core rules section 10](core-rules.md#10-downed-revive-and-defeat)). The class group does not roll for a Ghost. Every face a Ghost passes is useful to its receiver: every common symbol has a socket in every class's cards, every rare fits any card's rare slot, and every symbol has a basic use.

## 5. The Tray

- Holds up to **6 faces** (Kitchen Witch 8). If a roll would overflow it, the oldest faces are discarded.
- Faces never expire. A face stays until it is used or pushed out by overflow.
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
| Ward | Telegraphs | The answer when moving is wrong: soak a heavy hit, cover a friend with a card's rider. Cover never needs a target. |
| Spring | Cooldown timing | The clock is the game's core tension; Spring is the only face that buys time back, so holding or spending it is a timing choice. |
| Hook, Fork, Poppet, Key | Co-op, telegraphs, guards | Each rare adds one effect any card can carry, gives its die a clear identity, and has a basic use that needs no card. |
| Blank | Cooldown timing | The only cost a die can have: waiting. It never harms and always comes back as a real face. |

## 8. Bag generation and rarity

Every bag a cleared Night awards is generated: a hidden **score** is rolled, the score becomes a **value target**, and the generator builds a bag that lands on it. The score's class sets the bag's shape (how many Blanks, how long a cooldown); the rest of the value goes into its faces. The reference implementation is `tools/balance/dice/bag_gen.py`; `bag_rarity_sim.py` checks it ([balance](../balance.md#bag-rarity)). These numbers are the generator's input.

### 8.1 Score and drift

- The score is on a high, smooth scale: about 1200 to 3000, in whole numbers. It is never shown.
- A new bag's score is drawn from a normal curve with **sd 300** around the **curve centre**. A draw under **1200** is reflected above it (1200 + the shortfall), so no drop sits below the floor and there is no pile of floor bags; a draw over 3400 is clamped.
- The centre rises slowly as the game goes on:
  - Campaign: **1350 + 100 × (Night − 1)**, so 1350 on Night 1 and 1750 on Night 5.
  - The Long Night: **1750 + 12 × wave**, at most 2700.
- **Difficulty** moves the curve up, so a party stuck on a Night can replay an easier one at a higher setting to get stronger: **+50 per Fathom level**. Omens, Easings, Burdens and Boons do not move it.
- Bags written by hand (the starter bag, story bags) carry the score their value gives (section 8.2). Bags are won only by clearing Nights and are saved in the campaign's pool (section 8.7); a new campaign starts with an empty pool. Nothing else unlocks dice or bags. The starter bag scores **1310**, a little above the median Hedge drop, so an early drop is a pick and never a plain downgrade.

### 8.2 Score to value

- **points = (score − 1000) / 10**.
- **Value target** = V₁₀₀₀ × 1.01^points: every point is +1% value at the reference playstyle (section 3.1), and every 70 points (700 score) double it.
- V₁₀₀₀ is set so the starter bag scores 1310: V₁₀₀₀ = V(starter) / 1.01³¹.
- So a 1200 bag is worth 0.90 of the starter bag, a 1500 bag 1.21, an 1800 bag 1.63, a 2200 bag 2.42 and a 3000 bag 5.4 (1.01 raised to (score − 1310) / 10).

### 8.3 Building a bag

1. **Dice count.** Draw 1, 2 or 3 dice (30%, 40%, 30%). Each die has a theme, a common symbol (Force 40%, Motion, Ward and Spring 20% each); 60% of bags give every die one theme, the rest draw a theme per die.
2. **Class shape.** The score sets two curves, straight lines between these points:

   | Score | 1200 | 2050 | 2800 |
   |---|---|---|---|
   | Mean Blanks per die | 2.3 | 0 | 0 |
   | Median cooldown | 6.3 s | 4.0 s | 3.8 s |

   Each die's Blank count is the mean plus a normal draw (sd 0.6), rounded and kept within 0 to 4; at a mean of 0 every die has no Blank. The cooldown is the median times a lognormal draw (sd 0.22), in 0.1 s steps within 2.5 to 9.0 s, which spreads burst and tempo bags around the class's median.
3. **Plain dice.** Each die starts as `theme x1`; `theme x1`; two other commons x1; `theme x1`; a third common x1, with its last faces turned Blank to its Blank count. If the plain dice are already worth more than the target, the bag drops a die until they are not, so low scores never get padded with empty dice.
4. **Faces.** Each die gets a focus weight (Gamma(1.2), so some bags pour most points into one star die). Until the target is reached, pick a die by focus and a lever on it, and keep the lever if the bag stays within 0.4% of the target:
   - **Symbol upgrade** (weight 3): +1 count on a face, its theme symbol when it has one.
   - **Extra common symbol** (weight 1): a common the face lacks, the theme half the time.
   - **Rare symbol** (weight 0.25 at score 1300 rising to 1.5 at 2300): a random rare joins a face that has a common, the theme face when there is one.
   When every face of every die is full and the bag has fewer than 3 dice, it takes another die with no Blanks.
5. **Close the gap.** Retune the cooldown to the target, moving it at most 15% from the drawn value. If still under, swap the weakest commons for Force one count at a time; if over, take a count off the strongest face. A step is kept only if it brings the value nearer the target. If the bag is still off, the cooldown may use its whole range.
6. **Face order.** Each die lists its faces strongest first, Blanks last, so its 2 × 3 grid reads at a glance.
7. **Class.** The class comes from the score (section 8.5) and is stored on the bag.

The result lands within 1% of the target value for over 99.5% of bags and within 1.2% for all of them.

### 8.4 Caps and legality

Every generated bag is legal:

| Rule | Limit |
|---|---|
| Dice | 1 to 3, every one a d6 |
| Cooldown | 2.5 to 9.0 s, in 0.1 s steps |
| Blanks | at most 4 per die, so every die has at least 2 faces that land |
| Commons on one face | at most 3 counts in all (`force x3`, or `force x2, motion x1`) |
| Rare symbols | at most 1 face per die, always beside a common |

The caps keep any one lever from running away: past score 2800 most bags have three dice with every face full, so the top of the curve buys Force for weaker commons and a shorter cooldown. The generator checks every bag against these rules; the sim has never produced an illegal one.

### 8.5 Rarity classes

The class is set by score bands that never move, so as the curve centre rises, higher classes drop more often.

| Class | Id | Score | Tag and drawstring | Rivets | Night 1 | Night 3 | Night 5 | Long Night wave 80 |
|---|---|---|---|---|---|---|---|---|
| **Hedge** | `hedge` | under 1400 | waxed card tag on twine | 1 | 44% | 28% | 11% | 0% |
| **Tinkered** | `tinkered` | 1400 to 1649 | tin tag on waxed cord | 2 | 38% | 35% | 25% | under 1% |
| **Hexed** | `hexed` | 1650 to 1849 | blackened iron tag scratched with a witch's hex ring, braided cord | 3 | 13% | 21% | 26% | under 1% |
| **Gilded** | `gilded` | 1850 to 2049 | gilt brass tag with a filigree edge, gold cord | 4 | 4% | 11% | 21% | 1% |
| **Aetherbound** | `aetherbound` | 2050 to 2399 | brass-and-glass tag with a faint aether glow, glowing thread | 5 | 1% | 5% | 15% | 14% |
| **Eldritch** | `eldritch` | 2400 and up | black glass in a verdigris frame, a sigil lit from within and a tiny drowned bell, tarred cord in witch's knots | 6 | under 1% | under 1% | 1% | 84% |

Eldritch is the deep Long Night class: 4% of drops by wave 10, 29% by wave 40, 84% by wave 80. Above 2400 the hidden score keeps rising, so later Eldritch bags are stronger still.

What a class looks like (Night 3 drops, from the sim):

| Class | Median value against a Hedge bag | Median cooldown (p10 to p90) | Blanks per die | 1 / 2 / 3 dice | Bags with a rare |
|---|---|---|---|---|---|
| Hedge | 1.00 | 5.9 s (4.4 to 7.8) | 2.0 | 22% / 54% / 24% | 29% |
| Tinkered | 1.24 | 5.4 s (4.0 to 7.0) | 1.3 | 19% / 55% / 26% | 56% |
| Hexed | 1.53 | 4.8 s (3.6 to 6.7) | 0.8 | 14% / 54% / 32% | 79% |
| Gilded | 1.85 | 4.3 s (3.2 to 5.8) | 0.4 | 12% / 54% / 34% | 88% |
| Aetherbound | 2.27 | 4.0 s (3.0 to 5.3) | 0 | 6% / 50% / 44% | 97% |
| Eldritch | 3.14 | 3.8 s (2.9 to 4.9) | 0 | 0% / 25% / 75% | 100% |

Example bags:

- **Hedge** (1250): 2 dice, 5.3 s. `force x1`; `motion x1`; `spring x1` ×3; `blank` and `force x2`; `spring x2`; `motion x1`; `spring x1`; `blank`; `blank`.
- **Tinkered** (1500): 1 die, 4.3 s. `force x2, poppet x1`; `force x2`; `force x1`; `motion x1`; `ward x1`; `blank`.
- **Hexed** (1750): 2 dice, 5.4 s. `force x1, ward x2, hook x1`; `force x1, motion x2`; `force x1, ward x1, spring x1`; `ward x3` ×2; `blank` and `force x2`; `force x1` ×2; `motion x1, spring x1`; `spring x1`; `ward x1`.
- **Aetherbound** (2200): 3 dice, 2.8 s, no Blanks. `force x3`; `force x2`; `force x1, hook x1`; `ward x3`; `motion x1`; `spring x1` and `force x2`; `force x1` ×2; `motion x1`; `spring x1`; `ward x1` and `force x1, poppet x1`; `force x1` ×2; `motion x1`; `spring x1`; `ward x2`.
- **Eldritch** (2600): 3 dice, 5.1 s, a burst bag: every face carries 3 commons and each die has a rare, such as `force x3, fork x1`, `motion x1, ward x1, spring x1, key x1` and `force x3, hook x1`.

### 8.6 Playstyle and trading

- A higher class is better for almost everyone, and how much better depends on the hero. For the same random playstyle, a random bag one class up beats a random bag one class down 83% to 95% of the time, two classes up 96% or more, three or more 99% to 100% ([balance](../balance.md#bag-rarity)).
- No bag of a higher class is worse than a bag one class below for every playstyle (0 of 3,000 sampled pairs per class step), and each class's median bag beats the class below it for every playstyle tested.
- At equal score no split dominates. Under random playstyles a split's value runs from about 0.78 to 1.20 of the average at its score (p10 to p90), and no split is the best for more than 39% of playstyles. Fast spenders favour 3-dice bags, slow spenders 1-die bags; 2-dice bags are the generalists, rarely the best and rarely far behind.
- **Bags can be traded** between players between fights (the Satchel's Give, [menus](../ui/menus.md#deck-view)), and the pool is shared, so before each Night every hero can take whichever bags suit them. The same bag is worth a median 1.30 times as much, against each player's own starter bag, to the party member it suits best as to the one it suits least, so a bag one player finds dull is often another's best.

### 8.7 The bag pool

- A campaign (one per save) keeps one **bag pool** shared by the whole team, saved with the campaign and split by rarity class.
- **Clearing a Night awards bags into the pool**, on its first clear and on every replay: one bag per hero in the party, each generated at that Night's curve centre with the difficulty in force (section 8.1). A failed Night awards none.
- **The Long Night** draws on the same pool: heroes take up to 4 bags from it before the run, and each boss wave cleared (every 5th wave) awards one bag per hero into the pool at the Long Night's centre for that wave.
- Bags are the only progression. Nothing else a hero has grows between Nights, so any hero can join a campaign at any Night with any squad.
