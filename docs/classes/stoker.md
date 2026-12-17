# Stoker

*"Hit me again. No, really. Please."*

The Stoker shovels coal into the pumping-station boilers that keep Lockhaven's locks moving. He fights like the boiler: he soaks up punishment, turns it into pressure, and lets it out all at once on whatever is standing too close. His trait, Move, dice and HP are in the [class overview](overview.md#6-stoker); this page is his whole deck.

## Kit at a glance

| | |
|---|---|
| Role | Tank and burst |
| Elements | **Steam** (Pressure: 1 damage at each Bell per stack) and **Rust** (Corroded: +1 damage from every hit) |
| HP | 32 |
| Dice | Firebox, Witchbone × 2 + Cog, 3.5 s: the most Force of any group, and a Blank on 63% of rolls |
| Trait | **Boiler:** a gauge from 0 to 10, +1 per HP he loses, except to an Overheat (his own or another Stoker's), so Overheats never chain. At 10 he **Overheats**: 6 damage to every adjacent unit, allies included, 3 to himself, Boiler to 0 |
| Move | **Steam Dash** (4 s; 2 Boiler, or 2 HP below Boiler 2): dash up to 3 hexes through units, 2 damage and 1 Pressure to each, allies included |
| Hand | 5 slots, two of them keepsakes |
| Keepsakes | Shovel and Blow the Valve |
| Deck | 8 drawn cards, two copies each: 16 cards ([core rules 16.3](../rules/core-rules.md#163-cards-hand-and-deck)) |

## How to read a card

- **Cost** is what the card needs before it can fire: a **needs** socket must be filled, or a Boiler level. Every other socket is optional and only adds.
- **Cooldown** is how long the card's hand slot locks after it is played (half that when it is an Answer, [core rules 5.3](../rules/core-rules.md#53-answers)).
- [F] Force, [M] Motion, [W] Ward, [S] Spring; "[F] 2+" needs one face with 2 or more Force ([dice 1.2](../rules/dice.md#12-adding-faces-to-a-card)). **Fuse N**, **Carried** and **open** sockets are in [core rules 5.9](../rules/core-rules.md#59-fuse-delayed-effects); drawbacks and **Fall Back N** are in [core rules 5.8](../rules/core-rules.md#58-drawbacks). Projectiles are in [projectiles](../rules/projectiles.md).
- A **bold element** is the status the card puts on every monster it hits. Statuses never land on heroes, summons or objects, and never interact with each other ([elements](../rules/elements.md)).
- **Steam is heat.** Every Steam hit, Shovel a Clinker's path and Tap the Slag's line melt the butter they touch ([core rules 8.1](../rules/core-rules.md#81-butter)).
- **Free Steam Dash.** Some [M] sockets say "a free Steam Dash". That is the Motion face's Step folded into the card: the Dash happens at once, ignoring its cooldown and its Boiler or HP cost, with that face in its [M] socket (+1 hex), and the card adds something on top.
- **Rare slot.** Every Stoker card has one. A rare face there gives the card its rider ([dice 1.1](../rules/dice.md#11-symbols)) **and** does its basic use (Haul, Spark, Stand-in or Pick) as the card resolves.
- One card has a drawback: Shovel a Clinker's **Enrage**, which the Stoker usually wants, because the Enraged hit is the one he steps in front of.

## The deck

| Card | Category | Cooldown | Cost | Element | In one line |
|---|---|---|---|---|---|
| Shovel (keepsake) | Arts | 3 s | none | Steam | His shovel: a hit and a shove |
| Blow the Valve (keepsake) | Calls | 4 s | Boiler 4+ | Steam | Vents the whole Boiler as damage on everyone beside him |
| Banked Coals | Rites | 10 s | none | Rust | He takes part of the hits meant for the hero beside him |
| Hot Coal in the Pocket | Arts | 6 s | none | Steam | A coal in his coat that bursts 3 s later, on him and everyone near |
| Shovel a Clinker | Arts | 4.5 s | none | Steam | A slow white-hot projectile; Enrage |
| Shift Whistle | Arts | 4 s | none | none | Turns monsters' aimed attacks onto himself |
| Tap the Slag | Arts | 5.5 s | none | Rust | A line of molten slag, then he jumps back |
| Bleed the Line | Arts | 3.5 s | Boiler 1+ | none | Turns Boiler into Ward for him or an ally |
| Coal Hook | Arts | 4 s | none | Rust | Drags a unit to his side |
| Riddle the Grate | Arts | 3 s | none | none | Shakes the ash out: his Firebox Blanks reroll now |

### Shovel (keepsake)

- **Arts, 3 s.** Cost: none. One adjacent unit.
- **Steam.** 2 damage and push 1; a monster gains 2 Pressure.
- [F]: +2 damage per Force.
- [M]: a free Steam Dash after the shove, and the shove pushes 1 more per Motion.
- *"Coal goes in the firebox. You go in the canal."*

### Blow the Valve (keepsake)

- **Calls, 4 s.** Cost: Boiler 4 or more. Every adjacent unit.
- **Steam.** Every adjacent unit takes damage equal to the Boiler, allies included, and is pushed 1; then the Boiler drops to 0. Monsters hit gain 2 Pressure.
- [W]: adjacent allies are neither damaged nor pushed, and you gain 3 Ward per Ward.
- [S]: the slot locks 2 s less per Spring.
- *"Stand back. No, further. No, further than that."*

### Banked Coals

- **Rites, 10 s, lasts 3 Bells.** Cost: none.
- You take 1 less from each hit that is not your own (Overheat and Recoil are not reduced). Another hero within 1 hex takes 1 less from each such hit, and you take that 1 instead; Ward on you can absorb it, and your own reduction does not apply to it. Every hit you take adds 1 extra to the Boiler, and each HP that hit costs you adds 1 more. The nearest living hero who has Banked Coals guards; the lowest id wins a tie. A downed hero does not guard, and summons are not guarded.
- **Rust:** each monster that damages you gains Corroded 1.
- [W]: you and each hero within 1 gain 3 Ward per Ward.
- [S]: lasts 1 more Bell per Spring.
- *"Stand behind me. Closer. It's warm."*

### Hot Coal in the Pocket

- **Arts, 6 s. Fuse 3, Carried.** Cost: none.
- **Steam.** Drop a live coal in your coat. When the Fuse ends it bursts: every unit within 1 of you takes 2 damage, you included (your share feeds the Boiler); monsters gain 1 Pressure.
- Open [F]: +2 damage per Force to each unit, you included.
- Light it, Steam Dash into the pack, and hope nothing shoves you out before it goes.
- *"It's not a burn if you meant it."*

### Shovel a Clinker

- **Arts, 4.5 s. Projectile.** Cost: none.
- **Steam.** Shovel a white-hot clinker onto a hex beside you; it rolls away along that line as a projectile (one hex every 2.5 s, range 6) and hits the first unit in its way for 3 damage. A monster hit gains 1 Pressure. It melts butter on every hex it crosses. **Enrage.**
- [F]: +2 damage per Force.
- [M]: a free Steam Dash before you shovel; the clinker rolls from where you land, along the line you picked. If you do not Dash before the next Bell, it rolls from where you stand then.
- Roll it down the lane a monster is walking up, or stand in front of a shot meant for a friend and roll one back at it.
- *"Return to sender."*

### Shift Whistle

- **Arts, 4 s.** Cost: none. Up to 2 monsters within 3.
- Pull the cord. Each chosen monster's live aimed intent that does not cover you turns, 60° at a time about the monster, the shortest way that makes it cover you. An intent that no turn can bring onto you does not move. Marked intents never move.
- [W]: you gain 3 Ward per Ward.
- [S]: the slot locks 2 s less per Spring.
- The turned attacks fill the Boiler. An attack that covered two heroes and now covers only you is an Answer.
- *"End of shift. Everyone look at me."*

### Tap the Slag

- **Arts, 5.5 s.** Cost: none. A line of 3 hexes from you.
- **Rust.** Knock out the tap: every unit on the line takes 2 damage, allies included; monsters are Corroded 1. The 3 hexes glow until the next Bell, and any unit that enters one takes 1 damage. Then you **Fall Back 1**.
- [F]: +2 damage per Force to each unit on the line.
- [S]: +1 Corroded per Spring on each monster hit (Corroded stacks to 3).
- *"Mind your boots. Mind your feet. Mind where your feet were."*

### Bleed the Line

- **Arts, 3.5 s.** Cost: Boiler 1 or more. Range 2: an ally or you.
- Open the bleed cock: lose up to 4 Boiler. That hero gains 2 Ward per Boiler lost.
- [W]: they gain 3 more Ward per Ward.
- [S]: the slot locks 2 s less per Spring.
- *"A little hiss now saves a big bang later."*

### Coal Hook

- **Arts, 4 s.** Cost: none. A unit up to 3 hexes away in a straight line.
- **Rust.** Pull it to the hex next to you. A monster takes 1 damage and is Corroded 1; an ally comes unharmed. Pulled out of a telegraph, an ally is an Answer.
- [F]: +2 damage per Force to a monster.
- *"Come here. It's warmer by the fire."*

### Riddle the Grate

- **Arts, 3 s.** Cost: none.
- Rattle the grate. Every Blank of your Firebox's latest roll rerolls at once, and the Firebox's cooldown is cut by 1 s (Hasten).
- [S]: the slot locks 2 s less per Spring (never below 1.5 s).
- His Firebox lands a Blank on 63% of rolls; the Riddle gets the next Force out now instead of after the rest of the roll is spent.
- In hand the card reads "Reroll N Blanks" while the Firebox shows Blanks and a dim "No Blanks" when none do (then only the Hasten happens).
- *"There's always more coal under the ash."*

## Rule G check

[Core rules 5.11](../rules/core-rules.md#511-a-die-on-a-card-beats-the-die-alone): a face spent on a card must beat its basic use. Charge is counted on the same card (+1 to its main number per Force); Step is a free Steam Dash at once (2 damage and 1 Pressure to each unit passed, no Boiler, no cooldown); Cover is 2 Ward per Ward on him; Wind is 1 s off one locked clock. Each check assumes the card is played at a target it affects.

| Card | Socket | With the die on the card | The die alone | Result |
|---|---|---|---|---|
| Shovel | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Shovel | [M] | the free Steam Dash, and +1 push per Motion on the shove | Step: the free Steam Dash | passes: Step plus a push |
| Blow the Valve | [W] | 3 Ward per Ward on him, and every adjacent ally spared damage equal to the Boiler (4 to 10 each) and the push | Cover: 2 Ward per Ward on him | passes, alone too |
| Blow the Valve | [S] | 2 s less lock per Spring | Wind: 1 s | passes |
| Banked Coals | [W] | 3 Ward per Ward to him | Cover: 2 Ward per Ward to him | passes, alone too |
| Banked Coals | [S] | +1 Bell of the guard per Spring | Wind: 1 s | passes |
| Hot Coal in the Pocket | open [F] | +2 damage per Force to each unit within 1 | Charge: +1 per Force to each unit within 1 | passes, with any Force count |
| Shovel a Clinker | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Shovel a Clinker | [M] | the free Steam Dash, and a clinker launched from where he lands | Step: the free Steam Dash | passes: Step plus a better launch hex |
| Shift Whistle | [W] | 3 Ward per Ward on him | Cover: 2 Ward per Ward on him | passes |
| Shift Whistle | [S] | 2 s less lock per Spring | Wind: 1 s | passes |
| Tap the Slag | [F] | +2 damage per Force to each unit on the line | Charge: +1 per Force to each unit on the line | passes |
| Tap the Slag | [S] | +1 Corroded per Spring on each monster hit: +1 damage on every hit it takes | Wind: 1 s | passes |
| Bleed the Line | [W] | 3 Ward per Ward on any hero within 2 | Cover: 2 Ward per Ward on him | passes |
| Bleed the Line | [S] | 2 s less lock per Spring | Wind: 1 s | passes |
| Coal Hook | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Riddle the Grate | [S] | 2 s less lock per Spring | Wind: 1 s | passes |
| Every card | rare slot | the rider and the rare's basic use, both | the basic use alone | passes: the rider is always on top |

No socket fails.

## Deck numbers

Expected damage per play counts an [F] socket at +2 per Force as +1.7 ([core rules 16.3](../rules/core-rules.md#163-cards-hand-and-deck)), an area card as 1.5 monsters hit, and Blow the Valve at Boiler 6. Utility counts as 0; Overheat and Pressure ticks are left out.

| Card | Expected damage per play | Per second of cooldown |
|---|---|---|
| Shovel | 3.7 | 1.23 |
| Blow the Valve | 9.0 | 2.25 |
| Banked Coals | 0 (a guard) | 0 |
| Hot Coal in the Pocket | 5.6 | 0.93 |
| Shovel a Clinker | 4.7 | 1.04 |
| Shift Whistle | 0 (a taunt) | 0 |
| Tap the Slag | 5.6 | 1.01 |
| Bleed the Line | 0 (Ward) | 0 |
| Coal Hook | 2.7 | 0.68 |
| Riddle the Grate | 0 (dice) | 0 |

The deck averages 0.71 damage per second of cooldown, above the 0.45 to 0.65 range because his two keepsakes come back fast; his Boiler, Overheat and Pressure ticks add to that. Mean drawn cooldown is 5.1 s, so with 3 drawn slots, Shovel and a Boiler-gated Valve he makes about 1.1 plays per second before Answer refunds.

## Play pattern

- **Get hit on purpose.** Shift Whistle and Banked Coals put the hits on him, and Shovel a Clinker's Enrage makes the next one bigger. Every HP lost is a point of Boiler.
- **Choose the release.** At Boiler 4 or more, Blow the Valve vents it as damage on everyone beside him; Bleed the Line spends it as Ward on a friend instead; at 10 he Overheats whether he likes it or not, on friends beside him too, so they keep a hex away when his Boiler runs high. Holding the Valve for a crowd is worth more than firing it at one monster.
- **Bring them close.** Coal Hook drags a monster in, Steam Dash and Hot Coal in the Pocket take the burst to the pack, and Tap the Slag lays a line he then jumps back from.
- **Fix his dice.** His Firebox is heavy and slow, with a Blank on most rolls; Riddle the Grate rerolls the Blanks, which never reroll by themselves, so the big Force arrives while the pack is still beside him.

## With the Kitchen Witch

The Witch keeps him alive and gives his shoves somewhere to go; he takes the hits meant for her.

- **Take her hits.** Shift Whistle turns aimed attacks off her and onto him, and Banked Coals takes part of every hit she takes while she stands beside him. Bleed the Line turns his Boiler into Ward on her when he cannot vent.
- **Shove onto her butter.** Shovel, Coal Hook and Blow the Valve push and pull. A monster pushed onto her butter skids into its friends and turns its aimed attack as it goes. His heat melts butter, so he pushes monsters out onto the trail rather than hitting them while they stand on it, and Steam Dashes round her trail, not through it.
- **Burn what she pins.** Her Rennet and Soufflé Curdle monsters so they cannot walk away from his Hot Coal and his Valve. Second Helping turns his `force x2` into a `force x3`.
- **Refill the tank.** Packed Lunch and Simmer heal what he banked, so the same HP can fill the Boiler twice. He keeps her out of the hex ring the Valve and Overheat will hit; a Ward face in the Valve spares her, but she glides out when he has none.

## Against the pillars

| Pillar ([vision](../vision.md#pillars)) | Where the deck meets it |
|---|---|
| 1. Co-op dopamine | A full Valve on a packed crowd; shoves that skid monsters across the Witch's butter; a monster Steamed, Corroded, Curdled and Lulled at once |
| 2. Turns on a clock | The Valve is worth most held for the crowd, Bleed the Line for the Bell a friend is about to be hit, Riddle the Grate for the moment the Firebox stalls |
| 3. Telegraphs you can exploit | Shift Whistle turns aimed attacks onto him, Coal Hook pulls an ally out of one, Enrage tells him which hit to step in front of |
| 4. Dice and cards feed each other | Riddle the Grate bends his own dice; his heavy Force makes [F] the socket that matters on most cards |
| 5. Strange, specific heroes | Shovels, clinkers, a shift whistle, a slag tap, a bleed cock: a boiler-room worker, not a warrior; he is the only class that wants to be hit |
| 6. Scale to the table | Banked Coals, Shift Whistle and Bleed the Line protect more the more friends stand near; solo they still pay in Boiler and Ward |
| 8. Fuses | Hot Coal in the Pocket; his Boiler is already a delayed bomb of its own, so one Fuse card is enough |
