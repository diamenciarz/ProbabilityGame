# Affineur

*"Twelve months in the cave. Harder than iron and twice as stubborn."*

The Affineur ages cheese in the cellars under the Brewery Wharves, and has the forearms of someone who turns forty-kilo wheels every morning. They fight with the stock: wheels as cover and as bowling balls, rinds that harden on a friend's back, brine that softens monsters' blows. Nothing pushes them. Positioning is their damage stat: the further a wheel rolls, the harder it hits. Their trait, Move, dice and HP are in the [class overview](overview.md#7-affineur); this page is their whole deck.

## Kit at a glance

| | |
|---|---|
| Role | Defender |
| Elements | **Cheese** (Curdled: it cannot walk, 1 Bell per stack) and **Brine** (Salted: its attacks deal 1 less per stack) |
| HP | 24 |
| Dice | Cellar, Copper × 2 + Poppet, 4.5 s: Ward on most rolls, a Poppet on one in five |
| Trait | **Heavy:** they cannot be pushed or pulled |
| Move | **Ride the Wheel** (4 s; the wheel loses 3 HP): step onto an adjacent wheel and ride it until it strikes something (up to 6 hexes) |
| Hand | 5 slots, one of them Roll Out a Wheel's |
| Keepsake | Roll Out a Wheel |
| Deck | 9 drawn cards, two copies each: 18 cards ([core rules 16.3](../rules/core-rules.md#163-cards-hand-and-deck)) |

## How to read a card

- **Cost** is what the card needs before it can fire: a **needs** socket must be filled, and some cards need one of their wheels on the board. Every other socket is optional and only adds.
- **Cooldown** is how long the card's hand slot locks after it is played (half that when it is an Answer, [core rules 5.3](../rules/core-rules.md#53-answers)).
- [F] Force, [M] Motion, [W] Ward, [S] Spring; "[F] 2+" needs one face with 2 or more Force ([dice 1.2](../rules/dice.md#12-adding-faces-to-a-card)). **Fuse N**, **Clung** and **open** sockets are in [core rules 5.9](../rules/core-rules.md#59-fuse-delayed-effects).
- A **bold element** is the status the card puts on every monster it hits. Statuses never land on heroes, summons or objects, and never interact with each other ([elements](../rules/elements.md)).
- **Wheels** are objects (8 HP, at most 2, they stay until destroyed) that block movement and lines. **Rind** absorbs damage after Ward and persists across Bells, max 8 ([core rules 9](../rules/core-rules.md#9-damage-health-and-protection)).
- **Free Ride the Wheel.** An [M] socket that says "a Step" gives their next Ride the Wheel before the next Bell free of cooldown and wheel HP, with that face in its [M] socket.
- **Rare slot.** Every Affineur card has one. A rare face there gives the card its rider ([dice 1.1](../rules/dice.md#11-symbols)) **and** does its basic use (Haul, Spark, Stand-in or Pick) as the card resolves. Their Poppet die makes the Poppet's 3 Ward the rare they see most.
- No Affineur card has a drawback. Their risk is friendly fire: rolled wheels, the Grater and the Washed-Rind Parcel hit allies in the way.

## The deck

| Card | Category | Cooldown | Cost | Element | In data | In one line |
|---|---|---|---|---|---|---|
| Roll Out a Wheel (keepsake) | Calls | 8 s | an empty adjacent hex | none | yes | A cheese wheel: cover, and a ball to bowl |
| Bowl | Arts | 4.5 s | an adjacent wheel | Cheese | yes | Rolls a wheel into a unit: more damage the further it goes |
| Aged Rind | Rites | 12 s | none | none | yes | Rind on a friend that grows every Bell |
| Rind Wrap | Arts | 4 s | none | none | no | Rind and immovability that set 3 s later |
| Washed-Rind Parcel | Arts | 5.5 s | none | Cheese | no | A stinking parcel stuck to a monster that bursts 4 s later |
| Cheese Iron | Arts | 3 s | none | Brine | no | A jab with the tasting iron: damage and Salted |
| Turn the Wheels | Arts | 3.5 s | a wheel within 6 | Cheese | no | Every wheel rolls 1 hex the same way |
| Brine Wash | Arts | 4 s | none | Brine | no | Heals a friend or a wheel, salts the monsters beside it |
| Pungent Rind | Rites | 10 s | none | none | no | Monsters near them have to aim at them |
| Grater | Arts | 5 s | a wheel within 3 | Cheese | no | Shaves a wheel: shards hit everyone beside it |

### Roll Out a Wheel (keepsake)

- **Calls, 8 s.** Cost: an empty adjacent hex.
- Place a cheese wheel (an object, 8 HP, at most 2, a third replaces the oldest) on the hex. It lands for 2 damage to each adjacent monster, then blocks movement and lines.
- [F] 2+: the wheel has 12 HP.
- Friendly fire: none. The landing hits monsters only.
- *Art and sound:* a waxed wheel the size of a cartwheel thumps down and wobbles flat; a heavy thud and a creak of rind.

### Bowl

- **Arts, 4.5 s.** Cost: one of their wheels adjacent to them.
- **Cheese.** Push the wheel away from them; it rolls up to 6 hexes until it strikes a unit, object or wall. The struck unit takes 4 + hexes travelled damage; a struck monster is Curdled. The wheel stops beside it.
- [F]: +2 damage per Force.
- [M]: it rolls 1 more hex per Motion.
- Friendly fire: allies in the path get bowled too.
- *Art and sound:* the wheel spins up in a blur of rind, leaving crumbs; a rumble that rises with every hex, then a crunch.
- *"Strike."*

### Aged Rind

- **Rites, 12 s, lasts 4 Bells.** Cost: none. Target: an ally within 3, or them.
- The hero gains Rind 3, and +1 Rind at each Bell (max 8).
- [W]: +3 Rind per Ward.
- [S]: lasts 1 more Bell per Spring.
- Friendly fire: none.
- *Art and sound:* a pale waxy crust spreads over the hero's coat and darkens each Bell; a slow crackle like a cheese cracking open.

### Rind Wrap

- **Arts, 4 s. Fuse 3, Clung to an ally or them, within 3.**
- Wrap them in cloth and wax. When it sets, they gain Rind 4 and cannot be pushed or pulled until the next Bell.
- Open [W]: Rind 6 instead.
- Friendly fire: none. Time it for the push that would throw them in the canal.
- *Art and sound:* muslin cloth winds round the hero and a drip of wax seals it; a soft wrapping rustle, then a firm pat.

### Washed-Rind Parcel

- **Arts, 5.5 s. Fuse 4, Clung to a unit within 3.**
- **Cheese.** A parcel of over-ripe cheese stuck to a monster. When it bursts, 4 damage to that unit and 1 to every unit adjacent to it, allies included; every monster hit is Curdled.
- Open [F] 2+: **Brine**, monsters hit are also Salted.
- Friendly fire: the 1-damage splash hits allies beside the monster. If the monster dies first, the burst becomes Set on its hex.
- *Art and sound:* an orange, sweating parcel tied with string, with stink lines; a gurgle that swells, then a wet pop.

### Cheese Iron

- **Arts, 3 s.** Cost: none. Target: one unit within 2 in a straight line.
- **Brine.** Drive the long tasting iron in: 2 damage, and a monster is Salted.
- [F]: +2 damage per Force.
- [S]: the slot locks 2 s less per Spring (never below 1.5 s).
- Friendly fire: an ally targeted is hit; nobody else is touched.
- *Art and sound:* a long hollow steel iron with a T-handle, drawn back with a plug of cheese on it; a firm push and a squelch.

### Turn the Wheels

- **Arts, 3.5 s.** Cost: one of their wheels within 6.
- **Cheese.** Every one of their wheels within 6 rolls 1 hex in one direction they choose, the same for all. A wheel that rolls into a unit strikes it for 2 damage and stops; a struck monster is Curdled.
- [M]: +1 hex per Motion for every wheel, and a Step.
- [S]: the slot locks 2 s less per Spring.
- Friendly fire: an ally in a wheel's way is struck.
- Moves cover to where the next telegraph will land, or closes a gap a walker was heading for.
- *Art and sound:* both wheels lurch and turn together, as if shoved by an unseen hand; a double rumble.

### Brine Wash

- **Arts, 4 s.** Cost: none. Target: an ally or them within 3, or one of their wheels within 3.
- **Brine.** Wash them down with brine: a hero heals 3, a wheel heals 4 HP. Every monster adjacent to the target is Salted.
- [W]: the hero gains 3 Ward per Ward (a wheel: +3 HP per Ward).
- Friendly fire: none.
- *Art and sound:* a wooden bucket sloshes salt water over the target and a white crust glitters; a splash and a hiss of salt.

### Pungent Rind

- **Rites, 10 s, lasts 2 Bells.** Cost: none. Area: every monster within 2 of them at each Bell.
- The cellar smell rolls off them. At each Bell while it runs, every monster within 2 that declares an aimed or single-target intent declares it at the Affineur if it can reach them; one that cannot reach them declares as normal.
- [W]: they gain 3 Rind per Ward.
- [S]: lasts 1 more Bell per Spring.
- Friendly fire: none. It pulls attacks onto them, so keep Rind up.
- *Art and sound:* a green-gold haze curls off them and the monsters' heads turn; a low bubbling and a monster snort.

### Grater

- **Arts, 5 s.** Cost: one of their wheels within 3. Area: every unit adjacent to that wheel.
- **Cheese.** Shave the wheel: it loses 2 HP, and every unit adjacent to it takes 2 damage from flying rind; every monster hit is Curdled.
- [F]: +2 damage per Force to each unit hit.
- [W]: allies adjacent to the wheel take no damage and gain 3 Ward per Ward.
- Friendly fire: allies beside the wheel are hit unless a Ward face is in the [W] socket.
- *Art and sound:* a giant box grater scrapes down the wheel and a spray of hard rind shards bursts out; a harsh rasp and a rattle of shards.

## Rule G check

[Core rules 5.11](../rules/core-rules.md#511-a-die-on-a-card-beats-the-die-alone): a face spent on a card must beat its basic use. Charge is counted on the same card (+1 to its main number per Force); Step is a free Ride the Wheel at once (half Bowl damage to what it strikes, no wheel HP lost); Cover is 2 Ward per Ward on them; Wind is 1 s off one locked clock. Each check assumes the card is played at a target it affects, and an area as 1.5 units hit.

| Card | Socket | With the die on the card | The die alone | Result |
|---|---|---|---|---|
| Roll Out a Wheel | [F] 2+ | 12 HP instead of 8 | Charge: +2 or +3 to the landing damage | passes: 4 HP of cover, rated +1.2 |
| Bowl | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Bowl | [M] | +1 hex per Motion: +1 damage per hex and a longer reach | Step: a free Ride the Wheel | passes only when the extra hex reaches the target; rated on the expected roll |
| Aged Rind | [W] | 3 Rind per Ward on any hero within 3 | Cover: 2 Ward per Ward on them | passes: Rind also outlasts the Bell |
| Aged Rind | [S] | +1 Bell per Spring: another +1 Rind | Wind: 1 s | passes |
| Rind Wrap | open [W] | +2 Rind on any hero within 3 | Cover: 2 Ward on them | passes: Rind lasts and can go on an ally |
| Washed-Rind Parcel | open [F] 2+ | Salted on every monster hit | Charge: +2 or +3 on one card | passes at 2 monsters hit; rated on 1.5 |
| Cheese Iron | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Cheese Iron | [S] | up to 1.5 s less lock | Wind: 1 s | passes |
| Turn the Wheels | [M] | +1 hex for every wheel per Motion, and a Step | Step | passes |
| Turn the Wheels | [S] | 2 s less lock per Spring (never below 1.75 s) | Wind: 1 s | passes |
| Brine Wash | [W] | 3 Ward per Ward on any hero within 3 | Cover: 2 Ward per Ward on them | passes |
| Pungent Rind | [W] | 3 Rind per Ward | Cover: 2 Ward per Ward | passes |
| Pungent Rind | [S] | +1 Bell per Spring | Wind: 1 s | passes |
| Grater | [F] | +2 damage per Force to each unit hit | Charge: +1 per Force to each | passes |
| Grater | [W] | allies beside the wheel spared, and 3 Ward per Ward | Cover: 2 Ward per Ward | passes |
| Every card | rare slot | the rider and the rare's basic use, both | the basic use alone | passes: the rider is always on top |

Bowl's [M] passes when the target is out of the wheel's base reach or the extra hex adds a point of damage; the checker already rates it on the expected roll.

## Deck numbers

Expected damage per play counts an [F] socket at +2 per Force as +1.7 per unit, an area as 1.5 units hit, and Bowl at 3 hexes rolled. Rind, Ward, healing and taunts count as 0.

| Card | Expected damage per play | Per second of cooldown |
|---|---|---|
| Roll Out a Wheel | 3.0 | 0.38 |
| Bowl | 8.7 | 1.93 |
| Aged Rind | 0 (Rind) | 0 |
| Rind Wrap | 0 (Rind) | 0 |
| Washed-Rind Parcel | 5.0 | 0.91 |
| Cheese Iron | 3.7 | 1.23 |
| Turn the Wheels | 2.0 | 0.57 |
| Brine Wash | 0 (heal) | 0 |
| Pungent Rind | 0 (taunt) | 0 |
| Grater | 5.6 | 1.11 |

The deck averages 0.61 damage per second of cooldown, in the 0.45 to 0.65 range. Bowl does most of it, and only when the wheel is placed with room to roll.

## Play pattern

- **Wheels first, then everything.** Roll Out a Wheel is always in hand; Bowl, Turn the Wheels, Grater and their Move all need a wheel. Two wheels on the board is the steady state.
- **Room to roll.** Bowl hits for 4 + hexes travelled. Leave a long lane between wheel and target, and keep allies out of it.
- **Hold the line.** Pungent Rind pulls aimed attacks onto them; Aged Rind and Rind Wrap keep the friend who still gets hit alive. Heavy means no telegraph can push them out of position.
- **Move the cover.** Turn the Wheels and Ride the Wheel bring cover to where the next telegraph lands.

## In a party

- **With the Lamplighter.** Wheels block lines too: place them beside her lamp lines, never on them. Her Exposed makes guarded monsters safe to bowl into.
- **With the Kitchen Witch.** Both own Cheese; Curdled stacks to 3, so a monster Curdled by Rennet and a Bowl stays put for three Bells.
- **With the Half-Drowned.** Pungent Rind takes the hits while she fills her gauge; Brine Wash heals what her Corruption drains.

## Against the pillars

| Pillar ([vision](../vision.md#pillars)) | Where the deck meets it |
|---|---|
| 1. Co-op dopamine | A six-hex Bowl down a lane that the Lockkeeper just washed clear |
| 3. Telegraphs you can exploit | Wheels block lines; Pungent Rind decides who a monster aims at |
| 4. Dice and cards feed each other | The Poppet's 3 Ward lands on the friend nearest the target |
| 5. Strange, specific heroes | Wheels, tasting irons, graters, brine buckets, washed rinds: a cheesemonger, not a warrior |
| 6. Scale to the table | Aged Rind, Rind Wrap and Brine Wash go on any friend in range |
| 8. Fuses | Rind Wrap and Washed-Rind Parcel: one timed shield, one delayed stink bomb |
