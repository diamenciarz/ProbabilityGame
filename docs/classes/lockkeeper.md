# Lockkeeper

*"The canal has been trying to get into this city for three hundred years. Tonight I'm letting it, on my terms."*

The Lockkeeper runs the gates, paddles and sluices that hold Lockhaven's canals at the right height. She fights with water and iron: she opens the sluice to wash monsters down the street, hooks gate chains to them, floods the cobbles and drowns whatever cannot swim. She deals little damage by hand. Her kills come from the canal, from collisions and from where she leaves everyone standing. Her trait, Move, dice and HP are in the [class overview](overview.md#3-lockkeeper); this page is her whole deck.

## Kit at a glance

| | |
|---|---|
| Role | Displacement and terrain |
| Elements | **Brine** (Salted: its attacks deal 1 less per stack) and **Rust** (Corroded: +1 damage from every hit per stack) |
| HP | 21 |
| Dice | Sluice, Copper × 2 + Grapnel, 3 s: the fastest group in the game, never a Blank, a Hook on one roll in six |
| Trait | **Waterborn:** she can move into and stand in canal hexes, and being pushed into the canal deals her no damage |
| Move | **Lock Swim** (2.5 s; a street wade costs Recoil 1): up to 4 hexes through connected canal, or 2 on the street. A Canal-born unit in the way is shouldered 1 aside; if it ends on her landing hex, she stops at the last free hex of the swim |
| Hand | 5 slots |
| Keepsake | none: fully drawn |
| Deck | 10 drawn cards, two copies each: 20 cards ([core rules 16.3](../rules/core-rules.md#163-cards-hand-and-deck)) |

## How to read a card

- **Cost** is what the card needs before it can fire: a **needs** socket must be filled, or a board state (Bow Wave needs her in the canal). Every other socket is optional and only adds.
- **Cooldown** is how long the card's hand slot locks after it is played (half that when it is an Answer, [core rules 5.3](../rules/core-rules.md#53-answers)).
- [F] Force, [M] Motion, [W] Ward, [S] Spring; "[F] 2+" needs one face with 2 or more Force ([dice 1.2](../rules/dice.md#12-adding-faces-to-a-card)). **Fuse N**, **Set**, **Clung** and **open** sockets are in [core rules 5.9](../rules/core-rules.md#59-fuse-delayed-effects); **Fall Back N** is in [core rules 5.8](../rules/core-rules.md#58-drawbacks). Projectiles are in [projectiles](../rules/projectiles.md).
- A **bold element** is the status the card puts on every monster it hits. Statuses never land on heroes, summons or objects, and never interact with each other ([elements](../rules/elements.md)).
- **Pushes.** "1 damage per hex moved" is dealt as the unit moves; a unit stopped by another unit, an object or a wall Bumps as usual ([core rules 8](../rules/core-rules.md#8-movement-pushes-and-terrain)). A unit pushed into the canal follows the canal rules: small monsters drown, heroes who are not Waterborn take canal damage. **Knocked down** means its live intent is cancelled.
- **Free Lock Swim.** An [M] socket that says "a Step" gives her next Lock Swim before the next Bell free of cooldown and Recoil, with that face in its [M] socket.
- **Rare slot.** Every Lockkeeper card has one. A rare face there gives the card its rider ([dice 1.1](../rules/dice.md#11-symbols)) **and** does its basic use (Haul, Spark, Stand-in or Pick) as the card resolves. Her Grapnel makes the Hook the rare she sees most: every push card she owns can end with a pull back.
- No Lockkeeper card has a drawback. Her risk is friendly fire: her pushes move allies too, and a careless push sends a friend into the canal.

## The deck

| Card | Category | Cooldown | Cost | Element | In data | In one line |
|---|---|---|---|---|---|---|
| Open the Sluice | Arts | 2 s | none | Brine | yes | Washes a line of 4 down the street |
| High Water | Rites | 12 s | street hexes beside a canal | none | yes | Floods the street for 3 Bells |
| Rusted Lock Gate | Calls | 4 s | 2 empty adjacent hexes | Rust | yes | A gate that blocks and corrodes what hits it |
| Floodgate Hook | Arts | 3.5 s | none | Rust | yes | A gate chain that yanks a unit 3 s later |
| Sluice Timer | Arts | 5.5 s | none | Brine | yes | A sluice set to open on a line 4 s later |
| Drift Log | Arts | 5.5 s | none | Brine | yes | A slow log that rams the first unit it meets |
| Quant Pole | Arts | 3 s | none | Rust | yes | Poles a unit 2 hexes away from her |
| Tow Rope | Arts | 4 s | none | Brine | yes | Hauls a unit 3 hexes in; a rescue line for allies |
| Bow Wave | Arts | 4.5 s | she stands in canal | Brine | yes | Surges out of the canal and shoves everyone beside her |
| Oilskins | Rites | 9 s | none | none | yes | She takes less by the water and Wards up in it |

### Open the Sluice

- **Arts, 2 s.** Cost: none. Target: a line of 4 hexes from her, in a direction she chooses.
- **Brine.** Push every unit on the line 1 hex along it; each takes 1 damage per hex moved, and every monster pushed is Salted. A unit that is not Canal-born and is pushed 2 or more hexes is knocked down. Then she **Falls Back 1**.
- [M]: +1 push per Motion, and a Step.
- [W]: allies on the line are not pushed or damaged.
- Friendly fire: allies on the line are pushed and take the damage unless a Ward face is in the [W] socket.
- *Art and sound:* a gate paddle cranks open and a wall of green water sweeps down the line; a ratchet clatter, then a rushing roar.
- *"Mind your feet. The canal's coming through."*

### High Water

- **Rites, 12 s, lasts 3 Bells.** Cost: up to 3 connected street hexes beside a canal, from a hex within 4.
- The hexes flood and become canal. Units on them are treated as pushed into the canal: small monsters drown, heroes who are not Waterborn take canal damage and are moved to the nearest street hex.
- [F] 2+: flood 5 hexes, and she gains 2 Ward.
- Friendly fire: allies standing on the hexes are treated as pushed into the canal. Pick hexes no friend stands on.
- *Art and sound:* water wells up between the cobbles and laps over them; a slow gurgle, then the slap of small waves for as long as it lasts.

### Rusted Lock Gate

- **Calls, 4 s, lasts 4 Bells.** Cost: 2 empty adjacent hexes, one of them within 2 of her.
- Swing a gate across the 2 hexes (an object, 10 HP) that blocks movement and lines. A unit bumped into it takes 1 extra Bump damage. **Rust:** a monster bumped into it gains Corroded 1.
- [F] 2+: Corroded 2 instead.
- [S]: lasts 2 more Bells per Spring.
- Friendly fire: an ally pushed into it takes the extra Bump damage too.
- *Art and sound:* an iron gate thick with rust and weed rises out of the stones; a long screech of hinges and a clang.

### Floodgate Hook

- **Arts, 3.5 s. Fuse 3, Clung to any unit within 4.** Direction: chosen at play.
- **Rust.** Hook a gate chain to the unit. When the Fuse ends it is pushed 2 hexes in the direction chosen; Bump and canal rules apply.
- Open [F] 2+: a monster pushed gains Corroded 1.
- Friendly fire: on an ally it is a delayed rescue out of a telegraph that lands after it, and a disaster if they step into the push.
- *Art and sound:* a heavy chain with a gate hook trails from the unit to the nearest canal edge; a rattling tighten, then a snap and a drag.

### Sluice Timer

- **Arts, 5.5 s. Fuse 4, Set on a line of 4 from her.**
- When the Fuse ends, every unit on the line is pushed 2 along it, taking 1 damage per hex moved; a unit that is not Canal-born moved 2 or more is knocked down. Then she **Falls Back 1 (Fuse 4)** from wherever she stands.
- Open [F] 2+: **Brine**, every monster pushed is Salted.
- Friendly fire: pushes and hurts every ally on the line.
- *Art and sound:* a wet rope runs along the line to a little brass timer that ticks down; a clockwork tick, then a gush.

### Drift Log

- **Arts, 5.5 s. Projectile.** Cost: none. Target: a line from a hex beside her, on street or canal.
- **Brine.** Float a waterlogged log along the line. It is a projectile (one hex every 2.5 s, range 6) that hits the first unit in its way for 1 damage and pushes it 2 along the line; a unit that is not Canal-born pushed 2 or more is knocked down. A monster hit is Salted. She pushes off the log and **Falls Back 1**.
- [M]: +1 push per Motion, and a Step.
- [W]: an ally it hits takes no damage and is not pushed, and she gains 3 Ward per Ward.
- Friendly fire: hits the first unit in its way, ally or monster, unless a Ward face is in the [W] socket.
- *Art and sound:* a black, dripping log bobbing on a wake that isn't there; a slosh at each step and a heavy thud on impact.

### Quant Pole

- **Arts, 3 s.** Cost: none. Target: a unit adjacent to her or 2 away in a straight line.
- **Rust.** Pole it off: push it 2 hexes directly away from her, 1 damage per hex moved. A monster pushed is Corroded 1. An ally is pushed but takes no damage.
- [F]: +2 damage per Force to a monster.
- [M]: +1 push per Motion, and a Step.
- [S]: the slot locks 2 s less per Spring (never below 1.5 s).
- Friendly fire: allies are pushed (unharmed), which can carry them into a telegraph or the canal. Pushed out of a telegraph, it is an Answer.
- *Art and sound:* a long punt pole with an iron shoe jabs out and shoves; a wooden knock and a grunt.
- *"Off my lock."*

### Tow Rope

- **Arts, 4 s.** Cost: none. Target: a unit up to 4 away in a straight line.
- **Brine.** Throw a rope and haul: pull the unit up to 3 hexes towards her, stopping against a unit in the way or next to her. A monster takes 1 damage per hex moved and is Salted. An ally takes no damage, and the pull stops short of any canal hex they would end on.
- [F]: +2 damage per Force to a monster.
- [W]: the pulled ally, or she when she pulls a monster, gains 3 Ward per Ward.
- Friendly fire: allies are never hurt. Pulled out of a telegraph, an ally is an Answer.
- *Art and sound:* a coil of wet rope with a cork float snakes out and snaps taut; a whip-crack and a creak of hemp.

### Bow Wave

- **Arts, 4.5 s.** Cost: she stands in a canal hex. Area: every unit adjacent to her.
- **Brine.** She surges up out of the water: every adjacent unit is pushed 1 directly away from her, taking 1 damage per hex moved; every monster pushed is Salted.
- [M]: +1 push per Motion, and a Step.
- [W]: adjacent allies are neither pushed nor damaged, and she gains 3 Ward per Ward.
- Friendly fire: pushes and hurts adjacent allies unless a Ward face is in the [W] socket.
- *Art and sound:* a ring of canal water heaves up around her and crashes outwards; a deep swell, then a slap of spray.

### Oilskins

- **Rites, 9 s, lasts 3 Bells.** Cost: none.
- She buttons her oilskins. While it runs she takes 1 less from each hit while she stands in or beside a canal hex (Recoil is not reduced), and at each Bell she ends in a canal hex she gains 2 Ward.
- [W]: she gains 3 Ward per Ward now.
- [S]: lasts 1 more Bell per Spring.
- Friendly fire: none.
- *Art and sound:* her coat takes a dark waxed sheen and water beads off it; a rustle of oilcloth and a drip.

## Rule G check

[Core rules 5.11](../rules/core-rules.md#511-a-die-on-a-card-beats-the-die-alone): a face spent on a card must beat its basic use. Charge is counted on the same card (+1 to its main number per Force); Step is a free Lock Swim at once (no Recoil, no cooldown); Cover is 2 Ward per Ward on her; Wind is 1 s off one locked clock. Each check assumes the card is played at a target it affects.

| Card | Socket | With the die on the card | The die alone | Result |
|---|---|---|---|---|
| Open the Sluice | [M] | +1 push on every unit on the line per Motion, and a Step | Step | passes |
| Open the Sluice | [W] | every ally on the line spared a push and its damage | Cover: 2 Ward per Ward | passes when an ally is on the line; the checker rates it +0.6 |
| High Water | [F] 2+ | 2 more flooded hexes, and 2 Ward | Charge (no main number) | passes |
| Rusted Lock Gate | [F] 2+ | Corroded 2 instead of 1 on each monster bumped | Charge: +1 HP on the gate per Force | passes |
| Rusted Lock Gate | [S] | +2 Bells per Spring | Wind: 1 s | passes |
| Floodgate Hook | open [F] 2+ | Corroded 1 on the monster | Charge (no main number) | passes |
| Sluice Timer | open [F] 2+ | Salted on every monster pushed | Charge: +1 per Force to each unit | passes at 2 monsters or more; rated on 1.5 |
| Drift Log | [M] | +1 push per Motion on the unit hit, and a Step | Step | passes: Step plus a push |
| Drift Log | [W] | an ally hit is spared the damage and the push, and 3 Ward per Ward on her | Cover: 2 Ward per Ward | passes |
| Quant Pole | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Quant Pole | [M] | +1 push per Motion, and a Step | Step | passes |
| Quant Pole | [S] | up to 1.5 s less lock | Wind: 1 s | passes |
| Tow Rope | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Tow Rope | [W] | 3 Ward per Ward on the pulled ally | Cover: 2 Ward per Ward on her | passes |
| Bow Wave | [M] | +1 push on every adjacent unit per Motion, and a Step | Step | passes |
| Bow Wave | [W] | 3 Ward per Ward, and adjacent allies spared | Cover: 2 Ward per Ward | passes |
| Oilskins | [W] | 3 Ward per Ward | Cover: 2 Ward per Ward | passes |
| Oilskins | [S] | +1 Bell per Spring: another Bell of reduction and Ward | Wind: 1 s | passes |
| Every card | rare slot | the rider and the rare's basic use, both | the basic use alone | passes: the rider is always on top |

Open the Sluice's [W] passes only when an ally is in the way; the checker rates it on the expected board.

## Deck numbers

Expected damage per play counts an [F] socket at +2 per Force as +1.7, a line or area as 1.5 units hit, and a push as its per-hex damage. Drowning, Bumps and knock-downs are left out.

| Card | Expected damage per play | Per second of cooldown |
|---|---|---|
| Open the Sluice | 1.5 | 0.75 |
| High Water | 0 (drowns, floods) | 0 |
| Rusted Lock Gate | 1.0 | 0.25 |
| Floodgate Hook | 1.0 | 0.29 |
| Sluice Timer | 3.0 | 0.55 |
| Drift Log | 2.0 | 0.36 |
| Quant Pole | 3.7 | 1.23 |
| Tow Rope | 3.7 | 0.93 |
| Bow Wave | 1.5 | 0.33 |
| Oilskins | 0 (defence) | 0 |

The deck averages 0.47 damage per second of cooldown, at the low end of the 0.45 to 0.65 range. Her real damage is drownings, Bumps into gates and knocked-down intents, none of which are counted.

## Play pattern

- **Push towards water.** Open the Sluice, Quant Pole, Bow Wave and Drift Log all push; High Water brings the canal to the monsters when they won't come to it. Small monsters drown in it.
- **Build the walls first.** A Rusted Lock Gate turns every push into a Bump with Corroded on top; push monsters into the gate, not past it.
- **Live in the canal.** Lock Swim is cheapest in the canal, Bow Wave needs it, and Oilskins pays her for standing in it.
- **Rescue with the same tools.** Tow Rope and Floodgate Hook move allies out of telegraphs; the Hook is three seconds late, so hook the ally before the telegraph you can see coming.

## In a party

- **With the Kitchen Witch.** Pushes onto her butter turn into long skids; Ladle Lob's [M] and Quant Pole line up a monster for two collisions in one Bell.
- **With the Stoker.** She pushes monsters into his Blow the Valve ring; Tow Rope pulls him out after he vents. Salted on top of his Corroded softens and weakens the same monster.
- **With the Lamplighter.** Push monsters onto lamp lines for Gas Curfew and Gas Main, never allies.

## Against the pillars

| Pillar ([vision](../vision.md#pillars)) | Where the deck meets it |
|---|---|
| 1. Co-op dopamine | A monster washed down a street into a gate, into the canal, or into another monster's attack |
| 3. Telegraphs you can exploit | Knock-downs cancel intents; Tow Rope and Floodgate Hook move friends out of them |
| 4. Dice and cards feed each other | The Grapnel's Hook pulls back what her pushes send away; no Blanks, so she always has a face |
| 5. Strange, specific heroes | Sluices, gates, a punt pole, a tow rope, oilskins: a canal worker, not a warrior |
| 8. Fuses | Floodgate Hook and Sluice Timer: one delayed shove, one delayed wave with a planned exit |
