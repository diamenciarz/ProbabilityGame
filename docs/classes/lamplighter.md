# Lamplighter

*"Every lamp I light is a street they can't hide in."*

The Lamplighter walks Lockhaven's streets at dusk with a pole, a ladder and a can of lamp oil. She never aims at a monster: she plants lamps, and her flame runs only along the lines between them. She builds a geometry of light, waits for monsters to walk onto it, and strips the guards off everything it touches so the rest of the party can hit it. Her trait, Move, dice and HP are in the [class overview](overview.md#2-lamplighter); this page is her whole deck.

## Kit at a glance

| | |
|---|---|
| Role | Zone control |
| Elements | **Gaslight** (Exposed: its Riposte and Barnacle are off, and it cannot submerge or hide) and **Steam** (Pressure: 1 damage at each Bell per stack) |
| HP | 18 |
| Dice | Wick, Brass × 2 + Fork, 4.5 s: light and even, with a Fork on one roll in five |
| Trait | **Lamp Network:** her lamps are objects (4 HP, last 4 Bells, max 3). Placing a lamp deals 1 damage to each adjacent monster. At each Bell, every monster adjacent to a lamp becomes Exposed |
| Move | **Wick Jump** (3 s; the lamp loses 2 HP): jump beside one of her lamps within 6; the flame flashes along the line crossed for 1 damage to every unit on it, allies included |
| Hand | 4 slots, one of them Light a Lamp's |
| Keepsake | Light a Lamp |
| Deck | 9 drawn cards, two copies each: 18 cards ([core rules 16.3](../rules/core-rules.md#163-cards-hand-and-deck)) |

## How to read a card

- **Cost** is what the card needs before it can fire: a **needs** socket must be filled, and many of her cards need one or two of her lamps on the board. Every other socket is optional and only adds.
- **Cooldown** is how long the card's hand slot locks after it is played (half that when it is an Answer, [core rules 5.3](../rules/core-rules.md#53-answers)).
- [F] Force, [M] Motion, [W] Ward, [S] Spring; "[F] 2+" needs one face with 2 or more Force ([dice 1.2](../rules/dice.md#12-adding-faces-to-a-card)). **Fuse N**, **Set**, **Clung** and **open** and **charge** sockets are in [core rules 5.9](../rules/core-rules.md#59-fuse-delayed-effects); drawbacks are in [core rules 5.8](../rules/core-rules.md#58-drawbacks). Projectiles are in [projectiles](../rules/projectiles.md).
- A **bold element** is the status the card puts on every monster it hits. Statuses never land on heroes, summons or objects, and never interact with each other ([elements](../rules/elements.md)).
- **A lamp line** is the straight hex line between two of her lamps, or between her and a lamp, up to 6 hexes, ending at the lamps. Walls and buildings break a line; units do not.
- **Flame is heat.** Every flame on her cards melts the butter it touches ([core rules 8.1](../rules/core-rules.md#81-butter)).
- **Free Wick Jump.** An [M] socket that says "a Step" gives her next Wick Jump before the next Bell free of cooldown and lamp HP, with that face in its [M] socket.
- **Rare slot.** Every Lamplighter card has one. A rare face there gives the card its rider ([dice 1.1](../rules/dice.md#11-symbols)) **and** does its basic use (Haul, Spark, Stand-in or Pick) as the card resolves. Her Fork die makes the Fork's echo the rare she sees most.
- One card has a drawback: Pilot Flame's **Recoil 1**. Her other risk is friendly fire: every flame line and every flare hurts allies standing on it.
- **In data** in the deck table says whether the card is in `data/cards` today.

## The deck

| Card | Category | Cooldown | Cost | Element | In data | In one line |
|---|---|---|---|---|---|---|
| Light a Lamp (keepsake) | Calls | 5 s | an empty hex within 3 | Gaslight | yes | Plants a lamp |
| Arc the Wick | Arts | 2 s | a lamp line | Gaslight | yes | Flame runs along a lamp line |
| Pilot Flame | Rites | 8 s | none | Steam | yes | Lamps reach 2 hexes and add Pressure |
| Long Wick | Arts | 5 s | a lamp within 6 | Steam | yes | A slow wick that flares round one lamp |
| Gas Main | Calls | 8 s | a lamp line between two lamps | Gaslight | yes | Gas pools on a line and waits for a spark |
| Will-o'-the-Wick | Arts | 4.5 s | a lamp within 6 | Gaslight | yes | A lamp spits a slow ember down a lane |
| Carry the Flame | Arts | 3.5 s | a lamp within 2 | Gaslight | yes | Lifts a lamp and plants it somewhere new |
| Mantle Glare | Arts | 4 s | a lamp within 6 | Gaslight | yes | One lamp glares: damage and Exposed 2 round it |
| Gas Curfew | Rites | 10 s | 2 lamps | Steam | yes | Lamp lines burn monsters standing on them at each Bell |
| Glass Chimney | Arts | 4.5 s | none | none | yes | A glass chimney of Ward, thicker beside a lamp |

### Light a Lamp (keepsake)

- **Calls, 5 s.** Cost: an empty hex within 3.
- Place a lamp (an object, 4 HP, lasts 4 Bells; at most 3, a fourth puts out the oldest). Placing it deals 1 damage to each adjacent monster. At each Bell, every monster adjacent to a lamp is Exposed (**Gaslight**).
- [F] 2+: the lamp has 8 HP.
- [M]: +2 range per Motion, and a Step.
- [S]: the lamp lasts 2 more Bells per Spring.
- Friendly fire: none. The landing damage hits monsters only.
- *Art and sound:* a brass lamp-post pops up out of the cobbles with a match-strike flare; a scratch, a soft whoomph, a glass ting.
- *"Light's on. Somebody's home."*

### Arc the Wick

- **Arts, 2 s.** Cost: a lamp line. Target: the line between her and a lamp, or between two lamps.
- **Gaslight.** Flame runs the length of the line: 1 damage to every unit on it, and every monster on it is Exposed.
- [F]: +2 damage per Force to each unit on the line.
- [W]: allies on the line take no damage, and she gains 3 Ward per Ward.
- Friendly fire: allies on the line take the damage unless a Ward face is in the [W] socket.
- *Art and sound:* a thin amber flame races along the line like a lit fuse, leaving soot on the stones; a fast rising hiss ending in a pop at the far lamp.
- *"Mind the line. I said mind the line."*

### Pilot Flame

- **Rites, 8 s, lasts 2 Bells.** Cost: none.
- **Steam.** Her lamps affect monsters within 2 hexes instead of 1 (the Exposed at each Bell, and Light a Lamp's landing damage), and at each Bell every monster within 2 of a lamp gains 1 Pressure.
- [S]: lasts 1 more Bell per Spring.
- **Recoil 1.**
- Friendly fire: none. Pressure lands on monsters only.
- *Art and sound:* every lamp's flame turns blue and roars low; a steady gas purr under the music for as long as it runs.

### Long Wick

- **Arts, 5 s. Fuse 3, Clung to one of her lamps within 6.** Area: every unit adjacent to that lamp when the Fuse ends.
- **Steam.** Light a slow wick on the lamp. When the Fuse ends the lamp flares: 2 damage to every unit adjacent to it, allies included, and the butter on those hexes melts.
- Open [F] 2+: +1 damage per Force to every unit hit, and monsters hit gain 2 Pressure.
- Friendly fire: hits allies beside the lamp, the Lamplighter included. If the lamp is destroyed first, the flare becomes Set on its hex.
- Light it, then Wick Jump away from that lamp before it goes.
- *Art and sound:* a glowing cord crawls up the lamp-post as the countdown drains; a crackle that speeds up, then a flat bang of gas.

### Gas Main

- **Calls, 8 s. Fuse 5, Set on the line between two of her lamps (up to 6 hexes).** Cost: two lamps in line.
- **Gaslight.** Crack the main and let gas pool along the line. **Charge [F]:** the spark. When the Fuse ends with the spark in, 5 damage to every unit on the line, allies included, and every monster on it is Exposed.
- With no spark by the time the socket closes, the gas drifts away: the Fuse gutters and the slot unlocks at half its cooldown.
- Friendly fire: hits every ally on the line, the Lamplighter included.
- A Ghost's Gift, or any Force face that turns up during the 5 s, can be the spark.
- *Art and sound:* a shimmer of green-grey gas lies along the line; a long, low hiss, then a deep whump and a shower of glass from both lamps.

### Will-o'-the-Wick

- **Arts, 4.5 s. Projectile.** Cost: one of her lamps within 6.
- **Gaslight.** The lamp spits an ember from a hex beside it along a line she chooses. It is a projectile (one hex every 2.5 s, range 6) that hits the first unit in its way for 2 damage; a monster it hits is Exposed. It melts butter on every hex it crosses.
- [F]: +2 damage per Force.
- [M]: the ember starts 1 hex further along its line per Motion, to time a shoot-down, and a Step.
- Friendly fire: hits the first unit in its way, ally or monster. It clashes with any projectile it meets.
- *Art and sound:* a wisp of blue flame with a face that is almost there; a little whistle at each step and a soft puff when it lands.

### Carry the Flame

- **Arts, 3.5 s.** Cost: one of her lamps within 2.
- **Gaslight.** Lift the lamp on her pole and plant it on an empty hex within 4 of her. It keeps its HP and Bells. As it lands it deals 1 damage to each adjacent monster, and each is Exposed.
- [M]: +2 range per Motion, and a Step.
- [W]: the lamp heals 4 HP per Ward (it can go over its starting HP, up to 8).
- [S]: the slot locks 2 s less per Spring.
- Friendly fire: none. The landing damage hits monsters only.
- Moving a lamp redraws every line it was part of, so a line can be swung onto a monster that thought it was safe.
- *Art and sound:* the lamp swings on the pole hook, trailing sparks; a creak of the pole, a clank as the post seats.

### Mantle Glare

- **Arts, 4 s.** Cost: one of her lamps within 6. Area: every hex within 2 of that lamp.
- **Gaslight.** Turn the mantle up full. Every monster within 2 of the lamp takes 1 damage and is Exposed 2.
- [F]: +2 damage per Force to each monster hit.
- [W]: every ally within 2 of the lamp gains 3 Ward per Ward.
- Friendly fire: none. The glare hurts monsters only.
- *Art and sound:* the lamp flares white and casts long hard shadows across the hexes; a rising gas roar and a glassy ring.

### Gas Curfew

- **Rites, 10 s, lasts 2 Bells.** Cost: two of her lamps on the board.
- **Steam.** Curfew is called. At each Bell while it runs, after intents resolve, every monster standing on a lamp line between two of her lamps takes 1 damage and gains 1 Pressure.
- [F]: +1 damage per Force to each monster at each Bell, and each one hit is also Exposed.
- [S]: lasts 1 more Bell per Spring.
- Friendly fire: none. Only monsters are checked.
- The lines are drawn where the lamps are at each Bell, so Carry the Flame and Light a Lamp move the curfew.
- *Art and sound:* faint amber rails glow between the lamps; a watchman's rattle at each Bell as the rails flare.

### Glass Chimney

- **Arts, 4.5 s.** Cost: none. Target: an ally or her, within 4.
- Lower a glass chimney over them: they gain 3 Ward, or 5 Ward if they stand beside one of her lamps.
- [W]: they gain 3 more Ward per Ward.
- [S]: the slot locks 2 s less per Spring.
- Friendly fire: none.
- *Art and sound:* a tall glass chimney drops over the hero and fades to a faint sheen; a bright glass clink.

## Rule G check

[Core rules 5.11](../rules/core-rules.md#511-a-die-on-a-card-beats-the-die-alone): a face spent on a card must beat its basic use. Charge is counted on the same card (+1 to its main number per Force); Step is a free Wick Jump at once (1 damage to every unit on the line crossed, no lamp HP lost); Cover is 2 Ward per Ward on her; Wind is 1 s off one locked clock. Each check assumes the card is played at a target it affects, and an area as 1.5 monsters hit.

| Card | Socket | With the die on the card | The die alone | Result |
|---|---|---|---|---|
| Light a Lamp | [F] 2+ | the lamp has 8 HP instead of 4: it outlasts a hit that would break it | Charge: +2 or +3 to the landing damage | passes: the checker rates it +1.2 on main |
| Light a Lamp | [M] | +2 range per Motion and a Step | Step | passes: Step plus range |
| Light a Lamp | [S] | +2 Bells per Spring: two more Exposed ticks and two more Bells of lines | Wind: 1 s | passes |
| Arc the Wick | [F] | +2 damage per Force to each unit on the line | Charge: +1 per Force to each unit | passes |
| Arc the Wick | [W] | allies on the line spared, and 3 Ward per Ward | Cover: 2 Ward per Ward | passes |
| Pilot Flame | [S] | +1 Bell per Spring: another Pressure on every monster in reach | Wind: 1 s | passes |
| Long Wick | open [F] 2+ | +1 damage per Force to every unit hit, and +2 Pressure on each monster hit (2 damage over 2 Bells each) | Charge: +2 or +3 on one card | passes |
| Gas Main | charge [F] | the 5-damage blast on every unit on the line | Charge: +1 per Force | passes |
| Will-o'-the-Wick | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Will-o'-the-Wick | [M] | the ember starts 1 hex further per Motion, and a Step | Step | passes: Step plus a head start |
| Carry the Flame | [M] | +2 range per Motion and a Step | Step | passes |
| Carry the Flame | [W] | 4 lamp HP per Ward | Cover: 2 Ward per Ward | passes |
| Carry the Flame | [S] | 2 s less lock per Spring | Wind: 1 s | passes |
| Mantle Glare | [F] | +2 damage per Force to each monster hit | Charge: +1 per Force to each | passes |
| Mantle Glare | [W] | 3 Ward per Ward on every ally within 2 of the lamp | Cover: 2 Ward per Ward on her | passes |
| Gas Curfew | [F] | +1 damage per Force on each monster at each of 2 Bells, and Exposed | Charge: +1 per Force on one tick | passes |
| Gas Curfew | [S] | +1 Bell per Spring: another tick on every monster on a line | Wind: 1 s | passes |
| Glass Chimney | [W] | 3 Ward per Ward on any hero within 4 | Cover: 2 Ward per Ward on her | passes |
| Glass Chimney | [S] | 2 s less lock per Spring | Wind: 1 s | passes |
| Every card | rare slot | the rider and the rare's basic use, both | the basic use alone | passes: the rider is always on top |

No socket fails.

## Deck numbers

Expected damage per play counts an [F] socket at +2 per Force as +1.7 per unit, an area or line as 1.5 units hit, and Pressure as 1 damage per stack. Utility counts as 0.

| Card | Expected damage per play | Per second of cooldown |
|---|---|---|
| Light a Lamp | 1.5 | 0.30 |
| Arc the Wick | 4.1 | 2.03 |
| Pilot Flame | 4.0 (Pressure) | 0.50 |
| Long Wick | 3.0 | 0.60 |
| Gas Main | 3.2 | 0.40 |
| Will-o'-the-Wick | 3.7 | 0.82 |
| Carry the Flame | 1.5 | 0.43 |
| Mantle Glare | 4.1 | 1.01 |
| Gas Curfew | 6.0 (two ticks) | 0.60 |
| Glass Chimney | 0 (Ward) | 0 |

The deck averages 0.67 damage per second of cooldown, just above the 0.45 to 0.65 range because Arc the Wick is cheap; it only lands when two lamps line up on monsters, and its friendly fire keeps it honest.

## Play pattern

- **Lamps first.** Light a Lamp is always in hand. Two lamps make a line, three make a triangle of lines; every damage card she has needs them. Plant them where monsters will walk, not where they stand.
- **Let them walk in.** Gas Curfew and Gas Main reward monsters for stepping onto her lines; Carry the Flame swings a line onto a monster that stopped short.
- **Expose for the party.** Every Bell a monster stands beside a lamp it is Exposed; Mantle Glare and Arc the Wick add more. Exposed strips Riposte and Barnacle, so the heavy hitters swing safely.
- **Keep friends off the lines.** Arc the Wick, Long Wick, Gas Main and her Wick Jump hurt allies on their hexes. A Ward face in Arc the Wick spares them; the others need a call.

## In a party

- **With the Kitchen Witch.** Rennet and Soufflé Curdle monsters onto a lamp line, and they stay there for Gas Curfew. Flame melts butter, so the Witch lays her trails off the lines.
- **With the Stoker.** He drags and shoves monsters (Coal Hook, Shovel) onto her lines; her Exposed lets him hit guarded monsters without eating a Riposte. His Steam and her Pressure stack on the same monster.
- **With the Lockkeeper and Affineur.** Gates and wheels block lines: plant lamps so the cover stands beside the line, not on it.

## Against the pillars

| Pillar ([vision](../vision.md#pillars)) | Where the deck meets it |
|---|---|
| 1. Co-op dopamine | A Gas Main blast down a lane a friend just shoved monsters into |
| 2. Turns on a clock | Gas Curfew and Gas Main pay off at the Bell; the spark arrives or it doesn't |
| 3. Telegraphs you can exploit | Her own Fuse telegraphs show allies where not to stand; monsters walk onto lines she drew |
| 4. Dice and cards feed each other | The Fork echoes a line hit onto a monster off the line; the charge socket waits for a Force |
| 5. Strange, specific heroes | Lamps, poles, mantles, gas mains, a curfew: never a fireball |
| 8. Fuses | Long Wick and Gas Main: one lamp-bound trap, one line that waits for its spark |
