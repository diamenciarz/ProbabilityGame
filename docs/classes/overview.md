# Classes

Ten classes defend Lockhaven. Each one is a trade of the city turned into a way of fighting, and each has one rule that no other class has (its **trait**). Card names below are the class's signature cards; each is in the class's starter deck, and every class has a larger pool to draft from. Each class has one hand with a fixed number of slots, sized to the speed of its cards: classes built on short cards get small hands, classes built on long cards get large ones (see core rules sections 5.2 and 14.1). Some classes have **keepsakes**: cards with their own slot that never enter the deck and return to that slot after their cooldown. The others draw every card.

Notation: [P] Pips, [E] any Essence, [E:Ink] a specific Essence, [M] Motion, [W] Ward, [Any] any face, [Star] only a Star, [Crack] a Crack face (only classes whose trait keeps Cracks in the Tray can fill it). "Needs" means the socket must be filled. See [core rules](../rules/core-rules.md) and [elements](../rules/elements.md).

## At a glance

| Class | Role | Elements | HP | Hand | Keepsakes | Trait in one line |
|---|---|---|---|---|---|---|
| Kitchen Witch | Support: sustain and buffs | Milk, Cheese, Ferment | 22 | 5 | 1 | Bigger Tray; cooks three-ingredient recipes |
| Lamplighter | Zone control | Gaslight, Steam | 18 | 4 | 1 | Damage runs only along lines between lamps |
| Lockkeeper | Displacement and terrain | Brine, Rust | 22 | 5 | 0 | Walks in the canal; floods the streets |
| Notary of the Deep | Intent control | Ink, Brine | 18 | 4 | 1 | Sees monsters' next intents a Bell early; rewrites them |
| Bellringer | Tempo and cooldown support | Milk, Gaslight | 20 | 6 | 0 | The only hero who touches the Bell |
| Stoker | Tank and burst | Steam, Rust | 32 | 4 | 2 | Boiler gauge fills when hit; vents on everyone nearby |
| Affineur | Defender | Cheese, Brine | 24 | 5 | 1 | Rolls cheese wheels as cover and bowling balls |
| Scrap Shepherd | Swarm summoner | Rust, Steam | 18 | 5 | 1 | Herds up to five clockwork lambs |
| Underwriter | Dice support | Ink, Stars | 18 | 6 | 0 | Keeps Cracks and turns them into Stars for others |
| The Half-Drowned | Risk bruiser | Ink, Ferment | 24 | 4 | 0 | Cracks feed Corruption; at full, the deep takes control |

Every element appears in two or three classes. Roles never repeat.

---

## 1. Kitchen Witch

*"Nobody fights well on an empty stomach, least of all against the end of the world."*

- **Role:** support (healing, Rind, essence supply). **Elements:** Milk, Cheese, Ferment. **HP:** 22.
- **Dice:** Pantry, Moon d12 (Milk) + Moon d12 (Cheese) + Moon d12 (Ferment), 5 s.
- **Trait, Larder:** your Tray holds 8 faces instead of 6.
- **Hand:** 5 slots. Why: counter space: ingredients wait in hand for the right recipe.
- **Keepsake:** Simmer (Rites). Why: the cauldron is always on the fire, and every meal depends on it.
- **Active, Ladle Lob** (Arts, 3 s): throw stew at a unit up to 3 hexes away: 2 damage (an ally is not damaged). Up to two [E] sockets: applies each element in turn. **If the two Essences form a combo, the combo fires from this single card.**
- **Passive, Simmer** (Rites, 10 s, lasts 3 Bells). Needs [E]. Set a cauldron (6 HP object) on an adjacent hex. Each Bell, every ally adjacent to it heals 2 and gains one Essence face of the socketed element.
- **Combo, Three-Course Supper** (Calls, 12 s). Needs [E:Milk], [E:Cheese], [E:Ferment]. All allies within 2 hexes heal 4 and gain Rind 3; all monsters within 2 hexes take 3 damage, are Curdled and gain 2 Proving. Chance of all three ingredients: 7% on one Pantry roll, 37% across two rolls held in the Tray.
- **Plays differently:** hoards specific faces against the 8 s expiry clock, plans meals two rolls ahead, and feeds the party faces as well as health.

## 2. Lamplighter

*"Every lamp I light is a street they can't hide in."*

- **Role:** zone control. **Elements:** Gaslight, Steam. **HP:** 18.
- **Dice:** Wick, Brass d6 (Gaslight) × 2 + Copper d8 (Steam), 5 s.
- **Trait, Lamp Network:** your lamps are objects (4 HP, last 4 Bells, max 3). At each Bell, every monster adjacent to a lamp becomes Exposed.
- **Hand:** 4 slots. Why: one hand holds the pole; each card is placed with care around the lamps.
- **Keepsake:** Light a Lamp (Calls). Why: every other card needs lamps on the board, so the lamp is never out of reach.
- **Summon, Light a Lamp** (Calls, 10 s): place a lamp on an empty hex within 3. [E:Gaslight]: the lamp has 8 HP.
- **Active, Arc the Wick** (Arts, 4 s): flame runs along a straight line between you and a lamp, or between two lamps (up to 6 hexes): 1 damage to every unit on it, allies included. [P] adds pips to the damage. [E:Gaslight]: applies Exposed (which the next lamp-adjacent hit cashes in).
- **Passive, Pilot Flame** (Rites, 8 s, lasts 2 Bells): lamps affect monsters within 2 hexes instead of 1 and add 1 Pressure at each Bell to every monster in range. [E:Steam]: lasts 1 more Bell.
- **Plays differently:** never aims at monsters directly. Builds a geometry of lamps, then waits for monsters to walk onto the lines, and must keep allies off them.

## 3. Lockkeeper

*"The canal has been trying to get into this city for three hundred years. Tonight I'm letting it, on my terms."*

- **Role:** displacement and terrain. **Elements:** Brine, Rust. **HP:** 22.
- **Dice:** Sluice, Copper d8 (Brine) + Copper d8 (Rust) + Cog d4, 5 s.
- **Trait, Waterborn:** you can Step into and stand in canal hexes, and being pushed into the canal deals you no damage.
- **Hand:** 5 slots. Why: terrain cards are slow to come back, so a few must wait ready for the right push.
- **Keepsake:** none, fully drawn. Why: the canal gives what it gives; terrain cards come and go with the tide.
- **Active, Open the Sluice** (Arts, 4 s): choose a direction; push every unit in the 4 hexes of that line 1 hex along it; each takes 1 damage per hex moved. A unit that is not Canal-born and is pushed 2 or more hexes is knocked down: its live intent is cancelled. Each [M] adds 1 to the push. [E:Brine]: every pushed unit is Salted.
- **Passive, High Water** (Rites, 10 s, lasts 3 Bells): up to 3 connected street hexes beside a canal flood and become canal. Units on them are treated as pushed into the canal (small monsters drown). [P] 4+: flood 5 hexes.
- **Summon, Rusted Lock Gate** (Calls, 12 s): a gate across 2 adjacent hexes (10 HP, lasts 4 Bells) that blocks movement and lines. Units bumped into it take 1 extra Bump damage and gain Corroded 1. [E:Rust]: Corroded 2.
- **Plays differently:** deals almost no direct damage. Kills with drowning, collisions and terrain, and decides where everyone else fights.

## 4. Notary of the Deep

*"Sign here, here, and here. No, the tentacle is fine."*

- **Role:** intent control. **Elements:** Ink, Brine. **HP:** 18.
- **Dice:** Seal, Moon d12 (Ink) × 2 + Brass d6 (Brine), 5 s. Chance of an Ink face or Star on a roll: 66%.
- **Trait, Fine Print:** for monsters within 3 hexes you see, faintly, the intent they currently plan to declare at the next Bell. It can still change if the board changes before then.
- **Hand:** 4 slots. Why: a slim case, one clause always on top; the Notary wins with a few precise edits, not volume.
- **Keepsake:** Amend the Clause (Arts). Why: redirecting an intent is the class; it must be there when the right telegraph appears.
- **Active, Amend the Clause** (Arts, 5 s). Blot a monster within 4 hexes and choose the rotation (60° either way). The amended intent deals +2 damage to every monster it hits, and if it hits one the Notary gains a Star. [E:Ink] or [P] 4+: up to 120°; [E:Ink] also Exposes the target.
- **Passive, Binding Contract** (Rites, 12 s, lasts 2 Bells). Needs [Any]. Bind two monsters within 4 hexes: whenever one takes damage, the other takes the same (no chains). [E:Brine]: both are Salted.
- **Combo, Countersigned** (Calls, 10 s). Needs [E:Ink] and [P]. Swap the order numbers of two intents, or swap the hexes of two marked intents (each keeps its own damage).
- **Also in the pool:** Quill Flick (Arts, 3.5 s): 1 damage at range 3; [P] adds pips; [E] applies.
- **Plays differently:** barely damages anything. Wins by editing telegraphs so the monsters fight each other, and is the party's Turnabout engine.

## 5. Bellringer

*"The Bell is not the monsters' clock. It's mine."*

- **Role:** tempo and cooldown support. **Elements:** Milk, Gaslight. **HP:** 20.
- **Dice:** Carillon, Brass d6 (Milk) × 2 + Brass d6 (Gaslight) + Cog d4, 6 s.
- **Trait, Resonance:** every time the Bell rings, your Satchel group's remaining cooldown drops by 1 s.
- **Hand:** 6 slots. Why: six bells in the tower; long tempo cards need more slots to stay responsive.
- **Keepsake:** none, fully drawn. Why: change-ringing is a sequence that never repeats; the deck cycles through peals.
- **Active, Toll** (Arts, 3.5 s): 2 damage to every monster within 2 hexes. [E:Milk]: they are all Lulled. [P] 4+: radius 3.
- **Passive, Change-Ringing** (Rites, 12 s, lasts 2 Bells): allies within 3 hexes (and you) have every cooldown run 25% faster. [E:Gaslight]: at the next Bell, every monster adjacent to an ally becomes Exposed.
- **Combo, Early Bell** (Calls, 16 s). Needs [Any] and [Any]. The next Bell rings 1.5 s from now instead of when due, with a distinct chime the whole party hears. Bells then continue every 4 s from that one.
- **Plays differently:** the only hero who changes the shared clock. Early Bell cashes in redirected attacks before monsters can re-aim, but also lands attacks on allies who haven't moved yet. Needs voice or ping communication.

## 6. Stoker

*"Hit me again. No, really. Please."*

- **Role:** tank and burst. **Elements:** Steam, Rust. **HP:** 32.
- **Dice:** Firebox, Witchbone d10 (Steam) × 2 + Cog d4, 5 s.
- **Trait, Boiler:** a gauge from 0 to 10. +1 per point of HP you lose (damage stopped by Ward does not count, nor does Overheat's own damage). Your Cracks add 2 to the Boiler instead of causing Backlash. At 10 you **Overheat**: 6 damage to every adjacent unit, 3 to yourself, Boiler to 0.
- **Hand:** 4 slots. Why: two hands and a shovel; short, brutal cards come back fast.
- **Keepsakes:** Shovel (Arts) and Blow the Valve (Calls). Why: Boiler management needs a guaranteed hit and a guaranteed release valve, or the Stoker cooks the party.
- **Active, Shovel** (Arts, 5 s): 2 damage to an adjacent unit and push 1. [P] adds pips. [E:Steam]: +2 Pressure.
- **Passive, Banked Coals** (Rites, 10 s, lasts 3 Bells): take 1 less damage from every hit; every hit adds 1 extra to the Boiler. [E:Rust]: anything that damages you gains Corroded 1.
- **Combo, Blow the Valve** (Calls, 8 s). Needs Boiler 4+. Deal damage equal to the Boiler to every adjacent unit and push them 1; Boiler to 0. [E:Steam]: everything hit gains 2 Pressure.
- **Plays differently:** walks into telegraphs on purpose. A walking bomb the party must give space to, and the only class that wants its own Cracks (36% of rolls).

## 7. Affineur

*"Twelve months in the cave. Harder than iron and twice as stubborn."*

- **Role:** defender. **Elements:** Cheese, Brine. **HP:** 24.
- **Dice:** Cellar, Copper d8 (Cheese) × 2 + Brass d6 (Brine), 5 s.
- **Trait, Heavy:** you cannot be pushed or pulled.
- **Hand:** 5 slots. Why: wheels and Rind take time to age, so the cellar keeps a few in reserve.
- **Keepsake:** Roll Out a Wheel (Calls). Why: Bowl and the class's cover game need a wheel to exist.
- **Summon, Roll Out a Wheel** (Calls, 8 s): place a cheese wheel object (8 HP, max 2, stays until destroyed) on an adjacent hex; it lands for 2 damage to adjacent monsters, then blocks movement and lines. [E:Cheese]: 12 HP.
- **Active, Bowl** (Arts, 5 s): push an adjacent wheel away from you; it rolls up to 6 hexes until it strikes a unit, object or wall. The struck unit takes 3 + hexes travelled damage and is Curdled; the wheel stops beside it. [P] adds pips. Allies in the path get bowled too.
- **Passive, Aged Rind** (Rites, 12 s, lasts 4 Bells): an ally within 3 (or you) gains Rind 4, and +1 Rind each Bell (max 8). [E:Brine]: also removes all statuses from them.
- **Plays differently:** moves cover around the board and does more damage the further the wheel travels, so positioning is the damage stat.

## 8. Scrap Shepherd

*"Easy, girls. Easy. That one's not grass."*

- **Role:** swarm summoner. **Elements:** Rust, Steam. **HP:** 18.
- **Dice:** Flock, Cog d4 × 3 + Copper d8 (Rust), 6 s. Rich in Motion faces (expected 0.875 per roll).
- **Trait, Flock:** you can have up to 5 lambs. When a lamb dies, a Motion face drops into your Tray.
- **Hand:** 5 slots. Why: a whistle and four commands for the flock; cheap cards cycle quickly.
- **Keepsake:** Whistle (Arts). Why: the whistle hangs on a lanyard; the flock is chaos without it.
- **Summon, Wind a Lamb** (Calls, 6 s): a tin lamb (3 HP, lasts 5 Bells) on an adjacent hex. At each Bell it moves 1 towards the nearest monster and nibbles an adjacent monster: 1 damage and Corroded 1. [E:Steam]: it bursts on death for 2 damage to adjacent units.
- **Active, Whistle** (Arts, 3 s): every lamb moves up to 2 hexes in one direction you choose, at once. Each [M] adds 1 hex. Lambs that run into things Bump.
- **Passive, Flocking** (Rites, 10 s, lasts 3 Bells): lambs adjacent to 2 or more other lambs take no Bump damage and nibble for 2. [E:Rust]: nibbles apply Corroded 2.
- **Plays differently:** controls five bodies at once, body-blocks telegraphs with lambs, and stacks Corroded so the rest of the party hits harder.

## 9. Underwriter

*"I don't fight monsters. I fight odds."*

- **Role:** dice support. **Elements:** Ink and Stars. **HP:** 18.
- **Dice:** Ledger, Bent Coin × 2 + Moon d12 (Ink), 5 s. At least one Star on 77% of rolls, at least one Crack on 77%.
- **Trait, Bad Debt:** your Cracks cause no Backlash. They stay in your Tray (expiring normally) and a Flip turns them into Stars.
- **Hand:** 6 slots. Why: a full table of open bets; long support cards need room to wait for the right moment.
- **Keepsake:** none, fully drawn. Why: a gambler's hand is never the same twice.
- **Active, Adjust the Odds** (Arts, 3 s): Flip, Reroll or Gift one face in your Tray or in an ally's Tray within 4 hexes. Flipping a Crack into a Star also deals 3 damage to a monster within 4 (collecting the debt). [P] 3+: two faces.
- **Passive, Policy** (Rites, 10 s, lasts 3 Bells): insure an ally within 4. Once per Bell, when they take damage, they gain a Star and you gain an Ink face. [E:Ink]: lasts 1 more Bell.
- **Combo, Double or Nothing** (Calls, 12 s): choose a hero within 4 and toss a coin. Heads (50%): every Pips face in their Tray doubles (max 6), and a monster within 4 takes damage equal to the Pips gained. Tails: every Pips face halves, rounding down (0 becomes Blank and is discarded). [Star]: toss twice and keep the better (75% heads).
- **Plays differently:** hardly touches the board. Plays everyone else's dice, turns bad luck into Stars, and makes the whole party's probability visible and exciting.

## 10. The Half-Drowned

*"The canal took my sister. It took half of me. I'm here for the rest."*

- **Role:** risk bruiser. **Elements:** Ink, Ferment. **HP:** 24.
- **Dice:** Undertow, Witchbone d10 (Ink) + Witchbone d10 (Ferment) + Bent Coin, 5 s. At least one Crack on 68% of rolls.
- **Trait, Corruption:** a gauge from 0 to 10. Each Crack you roll adds 1 Corruption instead of Backlash and stays in your Tray. Every 2 Corruption gives +1 damage on your Arts. At 10 the deep **takes hold**: at the next Bell you declare a monster intent (aimed, 3 hexes in front of you towards the nearest unit, 6 damage, ally or enemy) and cannot act until it resolves. Then Corruption returns to 0.
- **Hand:** 4 slots. Why: the canal took half of them: fewer cards, harder hits.
- **Keepsake:** none, fully drawn. Why: the deep gives what it wants, when it wants.
- **Active, Grasp of the Deep** (Arts, 5 s): pull a unit up to 3 hexes away in a line to the hex next to you; 3 damage. [P] adds pips. [E:Ink]: Blot it.
- **Passive, Let It In** (Rites, 10 s, lasts 2 Bells): gain 2 Corruption now. Your hits apply 1 Proving. Heal 1 whenever a Proving unit within 2 hexes dies.
- **Combo, Spore Bloom** (Calls, 10 s). Needs [E:Ferment]. Every monster within 2 hexes bursts its Proving now as if it had died (they survive; Proving is removed). [Crack]: radius 3.
- **Plays differently:** manages a meter that rises with bad luck. Hits harder the closer it gets to losing control, and its bursts hurt anyone standing too close. The serious heart of the cast.

---

## Dice group figures

Calculated by full enumeration of every face combination. "Doubles" uses the rule in core rules (same Essence, or same Pips value of 3+).

| Dice group | Cooldown | Avg pips | P(1+ Essence) | P(1+ Star) | P(1+ Crack) | P(Doubles) | P(Jackpot) |
|---|---|---|---|---|---|---|---|
| Satchel (starter): 2 Cog d4 | 4 s | 1.50 | 0% | 0% | 0% | 0.0% | 0.00% |
| Kitchen Witch, Pantry: Moon d12 (Milk), Moon d12 (Cheese), Moon d12 (Ferment) | 5 s | 5.25 | 70% | 23% | 23% | 7.9% | 0.23% |
| Lamplighter, Wick: 2 Brass d6 (Gaslight), Copper d8 (Steam) | 5 s | 3.25 | 48% | 0% | 12% | 9.0% | 0.35% |
| Lockkeeper, Sluice: Copper d8 (Brine), Copper d8 (Rust), Cog d4 | 5 s | 3.25 | 44% | 0% | 23% | 3.1% | 0.00% |
| Notary, Seal: 2 Moon d12 (Ink), Brass d6 (Brine) | 5 s | 4.50 | 63% | 16% | 16% | 16.4% | 0.12% |
| Bellringer, Carillon: 2 Brass d6 (Milk), Brass d6 (Gaslight), Cog d4 | 6 s | 3.75 | 42% | 0% | 0% | 10.2% | 0.46% |
| Stoker, Firebox: 2 Witchbone d10 (Steam), Cog d4 | 5 s | 4.75 | 36% | 19% | 36% | 8.0% | 0.00% |
| Affineur, Cellar: 2 Copper d8 (Cheese), Brass d6 (Brine) | 5 s | 3.50 | 53% | 0% | 23% | 13.0% | 0.26% |
| Scrap Shepherd, Flock: 3 Cog d4, Copper d8 (Rust) | 6 s | 3.50 | 25% | 0% | 12% | 0.0% | 0.00% |
| Underwriter, Ledger: 2 Bent Coin, Moon d12 (Ink) | 5 s | 1.75 | 33% | 77% | 77% | 0.0% | 0.00% |
| Half-Drowned, Undertow: Witchbone d10 (Ink), Witchbone d10 (Ferment), Bent Coin | 5 s | 4.00 | 36% | 60% | 68% | 4.0% | 0.00% |

Reading the table: the Stoker, Underwriter and Half-Drowned roll the most Cracks, and all three have a trait that turns Cracks into something useful. The safest dice groups (Satchel, Bellringer) roll no Cracks at all. The Scrap Shepherd and Underwriter never roll Doubles; their reward comes from Motion faces and Stars instead.
