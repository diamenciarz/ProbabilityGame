# Classes

Ten classes defend Lockhaven. Each one is a trade of the city turned into a way of fighting, and each has one rule that no other class has (its **trait**). Card names below are the class's signature cards; each is in the class's starter deck, and every class has a larger pool to draft from. Each class has one hand with a fixed number of slots, sized to the speed of its cards: classes built on short cards get small hands, classes built on long cards get large ones (see core rules sections 5.2 and 14.1). Some classes have **keepsakes**: cards with their own slot that never enter the deck and return to that slot after their cooldown. The others draw every card. Every class also has its own **Move** (core rules section 3.1): there is no generic step, and every Move costs something.

Notation: [P] Pips, [E] any Essence, [E:Ink] a specific Essence, [M] Motion, [W] Ward, [Any] any face, [Star] only a Star, [Crack] a Crack face (only classes whose trait keeps Cracks in the Tray can fill it). "Needs" means the socket must be filled. **Bold keywords** after a card (Enrage, Jam, Kick, Spoil, Recoil, Exhaust, Corruption) are its drawback; see [core rules section 5.8](../rules/core-rules.md#58-drawbacks). **Fuse N** means the effect resolves N seconds after the play, on whatever is there then, the player and allies included; **Set**, **Carried** and **Clung** say what the Fuse follows, an **open** socket can still be filled during the countdown, and a **charge** socket must be or the Fuse gutters; see [core rules section 5.9](../rules/core-rules.md#59-fuse-delayed-effects). Each class has Fuse cards in its draft pool, written with the cooldown last, as in (Fuse 4, Clung; 4 s Arts); their full values are in core rules 16.10. The Fuse sim is in place; those draft cards are not in `data/cards` yet. About two thirds of each class's signature cards carry one, fitted to the class. See [core rules](../rules/core-rules.md) and [elements](../rules/elements.md).

## At a glance

| Class | Role | Elements | HP | Hand | Keepsakes | Trait in one line |
|---|---|---|---|---|---|---|
| Kitchen Witch | Support: sustain and buffs | Milk, Cheese, Ferment | 22 | 5 | 1 | Bigger Tray; cooks three-ingredient recipes |
| Lamplighter | Zone control | Gaslight, Steam | 18 | 4 | 1 | Damage runs only along lines between lamps |
| Lockkeeper | Displacement and terrain | Brine, Rust | 21 | 5 | 0 | Walks in the canal; floods the streets |
| Notary of the Deep | Intent control | Ink, Brine | 22 | 4 | 1 | Sees monsters' next intents a Bell early; rewrites them |
| Bellringer | Tempo and cooldown support | Milk, Gaslight | 20 | 6 | 0 | The only hero who touches the Bell |
| Stoker | Tank and burst | Steam, Rust | 32 | 4 | 2 | Boiler gauge fills when hit; vents on everyone nearby |
| Affineur | Defender | Cheese, Brine | 24 | 5 | 1 | Rolls cheese wheels as cover and bowling balls |
| Scrap Shepherd | Swarm summoner | Rust, Steam | 22 | 5 | 2 | Herds up to five clockwork lambs |
| Underwriter | Dice support | Ink, Stars | 18 | 6 | 0 | Keeps Cracks as debt (cooldown and Bell interest) and turns them into Stars |
| The Half-Drowned | Risk bruiser | Ink, Ferment | 24 | 4 | 0 | Cracks feed Corruption; at 4+ it drains 1 HP per Bell; at full, the deep takes control |

Every element appears in two or three classes. Roles never repeat.

## Campaign roster

Each hero is one person of Lockhaven, so **no class appears twice in a party**, in the campaign and in the Long Night.

**Open from the start** (the six easiest to learn): Kitchen Witch, Stoker, Lockkeeper, Affineur, Lamplighter, Bellringer. Each has one gauge or one kind of object to track, and its trait works without planning around other heroes.

**Joining one per night** (the four with the most complex mechanics), each a citizen met in that night's story who joins the defence when the night is won ([Nights 2 to 5](../campaign/nights-2-5.md#12-who-defends-the-city)):

| Unlocked by winning | Class | Story moment | Why it waits |
|---|---|---|---|
| Night 1, the Tallow Reach | Scrap Shepherd | Her clockwork lambs held her scrap-yard on Lamp Quay ([the First Night](../campaign/first-night.md#37-outro-and-the-night-2-hook)) | Up to five summons to steer, and a Tray fed by their deaths |
| Night 2, the Brewery Wharves | Underwriter | The brewery's insurer, who wants to know who paid the Choir | Dice debt with Bell interest: a long-term resource |
| Night 3, the Chancery Cut | Notary of the Deep | The clerk who refused to countersign the Choir's ledger | Reads next-Bell intents and rewrites them: needs a player who already reads telegraphs |
| Night 4, the Foundry Locks | The Half-Drowned | The hooded stranger, whose sister the Precentor took | Corruption that drains HP and can take control: the riskiest trait |

A class unlocked by a night can be picked from the next night on. The host's profile decides which classes the party can pick, in the campaign and in the Long Night.

---

## 1. Kitchen Witch

*"Nobody fights well on an empty stomach, least of all against the end of the world."*

- **Role:** support (healing, Rind, essence supply). **Elements:** Milk, Cheese, Ferment. **HP:** 22.
- **Dice:** Pantry, Moon d12 (Milk) + Moon d12 (Cheese) + Moon d12 (Ferment), 5 s.
- **Trait, Larder:** your Tray holds 8 faces instead of 6.
- **Move, Butter Glide** (3 s; costs a Milk or Cheese face, else Jam 2): lay butter on 3 hexes in a line from an adjacent hex and glide to any of them. Allies who enter butter glide along it; monsters who enter it, and heroes pushed onto it, skid until they hit something, colliding for 2, and monsters' aimed attacks turn with the skid (core rules 8.1). Butter melts after 3 Bells, or at once under heat such as Steam. [M]: 5 hexes.
- **Hand:** 5 slots. Why: counter space: ingredients wait in hand for the right recipe.
- **Keepsake:** Simmer (Rites). Why: the cauldron is always on the fire, and every meal depends on it.
- **Active, Ladle Lob** (Arts, 3 s): throw stew at a unit up to 3 hexes away: 2 damage (an ally is not damaged). Up to two [E] sockets: applies each element in turn; a Milk or Cheese face also butters the target's hex. **If the first Essence is a combo's primer and the second its detonator, the combo fires from this single card.**
- **Passive, Simmer** (Rites, 10 s, lasts 3 Bells). Needs [E]. Set a cauldron (6 HP object) on an adjacent hex. Each Bell, every ally adjacent to it heals 2 and gains one Essence face of the socketed element. **Spoil 1.**
- **Combo, Three-Course Supper** (Calls, 12 s). Needs [E:Milk], [E:Cheese], [E:Ferment]. All allies within 2 hexes heal 4 and gain Rind 3; all monsters within 2 hexes take 4 damage, are Curdled and gain 2 Proving. Chance of all three ingredients: 7% on one Pantry roll, 37% across two rolls held in the Tray. **Spoil 2.**
- **Fuse cards in the pool:**
  - **Packed Lunch** (Fuse 4, Clung; 4 s Arts): wrap a lunch for an ally or yourself within 3; when they open it, they heal 4. Open [E:Cheese]: also Rind 3. It follows them anywhere, so send it to whoever will be in trouble in four seconds, not whoever is hurt now.
  - **Boil-Over** (Fuse 3, Clung to your cauldron within 4; 5 s Arts): the pot boils over: 2 damage to every unit adjacent to the cauldron, allies included, then those hexes are buttered. Open [E]: everything hit gains that element (Milk heals allies and Lulls monsters). Herd monsters round the pot, and call your friends off it before it spits; anyone who slips back onto the fresh butter skids.
- **Plays differently:** hoards specific faces against the 8 s expiry clock, plans meals two rolls ahead, and feeds the party faces as well as health.

## 2. Lamplighter

*"Every lamp I light is a street they can't hide in."*

- **Role:** zone control. **Elements:** Gaslight, Steam. **HP:** 18.
- **Dice:** Wick, Brass d6 (Gaslight) × 2 + Copper d8 (Steam), 5 s.
- **Trait, Lamp Network:** your lamps are objects (4 HP, last 4 Bells, max 3). Placing a lamp deals 1 damage to each adjacent monster. At each Bell, every monster adjacent to a lamp becomes Exposed.
- **Move, Wick Jump** (3 s; the lamp loses 2 HP): jump to a hex beside one of your lamps within 6; the flame flashes along the line you crossed for 1 damage to every unit on it, allies included. With no lamp: 1 hex and Recoil 1. [E:Gaslight]: the lamp loses nothing.
- **Hand:** 4 slots. Why: one hand holds the pole; each card is placed with care around the lamps.
- **Keepsake:** Light a Lamp (Calls). Why: every other card needs lamps on the board, so the lamp is never out of reach.
- **Summon, Light a Lamp** (Calls, 10 s): place a lamp on an empty hex within 3. Placing it deals 1 damage to each adjacent monster. [E:Gaslight]: the lamp has 8 HP.
- **Active, Arc the Wick** (Arts, 4 s): flame runs along a straight line between you and a lamp, or between two lamps (up to 6 hexes): 1 damage to every unit on it, allies included. [P] adds pips to the damage. [E:Gaslight]: applies Exposed (which the next lamp-adjacent hit cashes in). **Jam 2.**
- **Passive, Pilot Flame** (Rites, 8 s, lasts 2 Bells): lamps affect monsters within 2 hexes instead of 1 and add 1 Pressure at each Bell to every monster in range. [E:Steam]: lasts 1 more Bell. **Recoil 1.**
- **Fuse cards in the pool:**
  - **Long Wick** (Fuse 3, Clung to one of your lamps within 6; 5 s Arts): light a slow wick on a lamp; it flares for 2 damage to every unit adjacent to that lamp, allies included, and melts butter there. Open [E:Steam]: +2 Pressure. Cast it, then Wick Jump away from the lamp before it goes.
  - **Gas Main** (Fuse 5, Set on the line between two of your lamps; 8 s Calls): crack the main and let gas pool along the line. **Charge [E]:** the spark: 5 damage to every unit on the line, allies included, and Exposed. Without a spark by the last second the gas drifts away and the card comes back early. The Satchel or a Ghost's Gift can be the spark you were waiting for.
- **Plays differently:** never aims at monsters directly. Builds a geometry of lamps, then waits for monsters to walk onto the lines, and must keep allies off them.

## 3. Lockkeeper

*"The canal has been trying to get into this city for three hundred years. Tonight I'm letting it, on my terms."*

- **Role:** displacement and terrain. **Elements:** Brine, Rust. **HP:** 22.
- **Dice:** Sluice, Copper d8 (Brine) + Copper d8 (Rust) + Cog d4, 5 s.
- **Trait, Waterborn:** you can move into and stand in canal hexes, and being pushed into the canal deals you no damage.
- **Move, Lock Swim** (2.5 s; Jam 2): swim up to 4 hexes through connected canal, shouldering Canal-born units in the way 1 hex aside; on the street, or into and out of the canal, 2 hexes. Every second swim that ends in the canal costs 1 HP. [M]: +2 canal hexes. [E:Brine]: no Jam.
- **Hand:** 5 slots. Why: terrain cards are slow to come back, so a few must wait ready for the right push.
- **Keepsake:** none, fully drawn. Why: the canal gives what it gives; terrain cards come and go with the tide.
- **Active, Open the Sluice** (Arts, 4 s): choose a direction; push every unit in the 4 hexes of that line 1 hex along it; each takes 1 damage per hex moved. A unit that is not Canal-born and is pushed 2 or more hexes is knocked down: its live intent is cancelled. Each [M] adds 1 to the push. [E:Brine]: every pushed unit is Salted. **Kick 1.**
- **Passive, High Water** (Rites, 10 s, lasts 3 Bells): up to 3 connected street hexes beside a canal flood and become canal. Units on them are treated as pushed into the canal (small monsters drown). [P] 4+: flood 5 hexes. **Exhaust** (Brine die).
- **Summon, Rusted Lock Gate** (Calls, 12 s): a gate across 2 adjacent hexes (10 HP, lasts 4 Bells) that blocks movement and lines. Units bumped into it take 1 extra Bump damage and gain Corroded 1. [E:Rust]: Corroded 2.
- **Fuse cards in the pool:**
  - **Floodgate Hook** (Fuse 3, Clung to any unit within 4; 3.5 s Arts): hook a gate chain to a unit; when it swings, the unit is pushed 2 hexes in the direction you chose. Open [E:Rust]: Corroded 1. On a monster it is a delayed shove into the canal; on an ally it drags them out of a telegraph that lands after it, which is a rescue if they hold still and a disaster if they step into the push.
  - **Sluice Timer** (Fuse 4, Set on a line of 4 from you; 5 s Arts): set the lock to open; every unit on the line is pushed 2 along it, 1 damage per hex moved, and a non-Canal-born unit moved 2 or more is knocked down. Open [E:Brine]: Salted. **Kick 1 (Fuse 4)**: the rush of water throws you back too, from wherever you stand when it opens.
- **Plays differently:** deals almost no direct damage. Kills with drowning, collisions and terrain, and decides where everyone else fights.

## 4. Notary of the Deep

*"Sign here, here, and here. No, the tentacle is fine."*

- **Role:** intent control. **Elements:** Ink, Brine. **HP:** 22.
- **Dice:** Seal, Moon d12 (Ink) × 2 + Brass d6 (Brine), 5 s. Chance of an Ink face or Star on a roll: 66%.
- **Trait, Fine Print:** for monsters within 3 hexes you see, faintly, the intent they currently plan to declare at the next Bell. It can still change if the board changes before then. The range is from you to where the monster stands now, and only while you can act. Nothing is shown when that monster will not declare: its live intent outlasts the next Bell, it will take Riposte, or no hero is free of its Dread. The faint picture is the declaration it would make on the hex it means to reach, with the damage it would declare. It does not play out a butter skid, and it does not apply the damage or push of an intent that resolves on that same Bell.
- **Move, Substitution** (4 s; an Ink face, else Recoil 2): swap places with an ally, summon or object within 4, or a monster within 2. The other unit takes your place in every telegraph, so a monster swapped into another's attack is a Turnabout, and an ally swapped carelessly takes your hit. [M]: +2 range.
- **Hand:** 4 slots. Why: a slim case, one clause always on top; the Notary wins with a few precise edits, not volume.
- **Keepsake:** Amend the Clause (Arts). Why: redirecting an intent is the class; it must be there when the right telegraph appears.
- **Active, Amend the Clause** (Arts, 5 s). Blot a monster within 4 hexes and choose the rotation (60° either way). The amended intent deals +2 damage to every monster it hits, and if it hits one the Notary gains a Star. When that aim has no other monster in it, the hit lands on the monster that made the intent for 50% of its damage, rounded down the way Brace halves damage. Redirecting an aimed intent gives the Notary Ward 3 until the next Bell, and heals them 4 when that intent resolves. [E:Ink] or [P] 4+: up to 120°; [E:Ink] also Exposes the target. **Enrage** (the Blotted monster).
- **Passive, Binding Contract** (Rites, 12 s, lasts 2 Bells). Needs [Any]. Bind a monster within 4 hexes and the monster nearest it (also within 4): whenever one takes damage, the other takes the same (no chains). [E:Brine]: both are Salted. **Jam 3.**
- **Combo, Countersigned** (Calls, 10 s). Needs [E:Ink] and [P]. Swap the order numbers of two intents, or swap the hexes of two marked intents (each keeps its own damage). **Recoil 2.**
- **Also in the pool:** Quill Flick (Arts, 3.5 s): 1 damage at range 3; [P] adds pips; [E] applies.
- **Fuse cards in the pool:**
  - **Postdated Clause** (Fuse 4, Clung to a monster within 4; 4 s Arts): an amendment that takes effect on its due date. When it resolves, the monster's live intent is Blotted 60° the way you chose, and deals +1 damage to every monster it hits. Open [E:Ink]: 120° (if chosen) and Exposed. If the monster has no live intent by then, the clause lapses. Pairs with Fine Print: date it for the intent you can see coming.
  - **Power of Attorney** (Fuse 3, Clung to an ally within 4; 8 s Calls): when the document comes into force, you and the ally swap places, each taking the other's place in every telegraph. Open [W]: both gain 2 Ward. **Jam 2 (Fuse 3).** Signed early, it is a rescue; if either of you moves into danger meanwhile, the deed still executes.
- **Plays differently:** barely damages anything. Wins by editing telegraphs so the monsters fight each other, and is the party's Turnabout engine.

## 5. Bellringer

*"The Bell is not the monsters' clock. It's mine."*

- **Role:** tempo and cooldown support. **Elements:** Milk, Gaslight. **HP:** 20.
- **Dice:** Carillon, Brass d6 (Milk) × 2 + Brass d6 (Gaslight) + Cog d4, 6 s.
- **Trait, Resonance:** every time the Bell rings, your Satchel group's remaining cooldown drops by 1 s.
- **Move, Carry on the Peal** (2.5 s; the Satchel group goes on cooldown without rolling): up to 3 hexes in the 1 s after a Bell, otherwise 1 hex. Moving on the beat is cheap for the Bellringer, because Resonance winds the Satchel back down at every Bell. [M]: +1 hex.
- **Hand:** 6 slots. Why: six bells in the tower; long tempo cards need more slots to stay responsive.
- **Keepsake:** none, fully drawn. Why: change-ringing is a sequence that never repeats; the deck cycles through peals.
- **Active, Toll** (Arts, 3.5 s): 2 damage to every monster within 2 hexes, and each gains **Knell** 1: +1 damage taken per stack, grows by 1 at every Bell (max 3), fades 1 Bell after the last Toll. [E:Milk]: they are all Lulled. [P] 4+: radius 3. Knell is the Bellringer's solo win condition: toll, keep the peal going, and every Bell makes the crowd softer.
- **Passive, Change-Ringing** (Rites, 12 s, lasts 2 Bells): allies within 3 hexes (and you) have every cooldown run 25% faster. [E:Gaslight]: at the next Bell, every monster adjacent to an ally becomes Exposed. **Exhaust** (Gaslight die).
- **Call, Early Bell** (Calls, 12 s): the next Bell rings 2 s sooner (at once if it is due within 2 s) and is a **Loud Bell**, with its own chime the whole party hears: every summon's attack at it deals +2 damage, and Proving, Knell and every other growing status grow twice. Bells then continue at the normal rhythm from that one. **Jam 2.**
- **Fuse cards in the pool:**
  - **Wake-Up Chime** (Fuse 2.5, Clung to an ally or yourself within 4; 4 s Arts): a chime set to ring in their ear; every locked hand slot of theirs is Hastened 1 s. On the beat (it lands within 1 s after a Bell) it Hastens 1.5 s and also their Move and both dice groups. Open [E]: Milk heals them 2, Gaslight gives them a Star. Light it on the half-Bell and it lands on the beat.
  - **Cracked Bell** (Fuse 3, Carried; 8 s Calls): carry a cracked handbell as it builds to a peal: 3 damage to every unit within 2 of you, you and allies included, and every monster hit is Lulled. Open [W]: you gain 4 Ward as it rings. Walk it into the crowd and away from your friends.
- **Plays differently:** the only hero who changes the shared clock. Early Bell cashes in redirected attacks before monsters can re-aim and doubles the party's growing statuses, but also lands attacks on allies who haven't moved yet. Needs voice or ping communication.

## 6. Stoker

*"Hit me again. No, really. Please."*

- **Role:** tank and burst. **Elements:** Steam, Rust. **HP:** 32.
- **Dice:** Firebox, Witchbone d10 (Steam) × 2 + Cog d4, 5 s.
- **Trait, Boiler:** a gauge from 0 to 10. +1 per point of HP you lose (damage stopped by Ward does not count, nor does Overheat's own damage). Your Cracks add 2 to the Boiler instead of causing Backlash. At 10 you **Overheat**: 6 damage to every adjacent unit, 3 to yourself, Boiler to 0. The blast melts the butter on your hex and the six adjacent hexes.
- **Move, Steam Dash** (4 s; 2 Boiler, or 2 HP when the Boiler is below 2): dash up to 3 hexes in a straight line through units; each takes 2 damage and 1 Pressure, allies included. The dash melts butter. [E:Steam]: +1 Pressure.
- **Hand:** 4 slots. Why: two hands and a shovel; short, brutal cards come back fast.
- **Keepsakes:** Shovel (Arts) and Blow the Valve (Calls). Why: Boiler management needs a guaranteed hit and a guaranteed release valve, or the Stoker cooks the party.
- **Active, Shovel** (Arts, 5 s): 2 damage to an adjacent unit and push 1. [P] adds pips. [E:Steam]: +2 Pressure. **Enrage.**
- **Passive, Banked Coals** (Rites, 10 s, lasts 3 Bells): you take 1 less from each hit that is not your own (Overheat, Recoil and Backlash are not reduced). Another hero within 1 hex takes 1 less from each such hit, and you take that 1 instead. Ward on you can absorb it, and your own reduction does not apply to it. Every hit you take adds 1 extra to the Boiler, and each HP that hit costs you adds 1 more. [E:Rust]: anything that damages you gains Corroded 1. The nearest living hero who has Banked Coals guards; the lowest id wins a tie. A downed hero does not guard. Summons are not guarded.
- **Combo, Blow the Valve** (Calls, 8 s). Needs Boiler 4+. Deal damage equal to the Boiler to every adjacent unit and push them 1; Boiler to 0. [E:Steam]: everything hit gains 2 Pressure. **Recoil 1** (it feeds the next Boiler).
- **Fuse card in the pool:**
  - **Hot Coal in the Pocket** (Fuse 3, Carried; 6 s Arts): drop a live coal in your coat; in 3 s it bursts: 2 damage and +1 Pressure to every unit within 1 of you, you included (your share feeds the Boiler). Open [P] 4+: +2 damage. Light it, Steam Dash into the pack, and hope nothing shoves you out before it goes.
- **Plays differently:** walks into telegraphs on purpose. A walking bomb the party must give space to, and the only class that wants its own Cracks (36% of rolls).

## 7. Affineur

*"Twelve months in the cave. Harder than iron and twice as stubborn."*

- **Role:** defender. **Elements:** Cheese, Brine. **HP:** 24.
- **Dice:** Cellar, Copper d8 (Cheese) × 2 + Brass d6 (Brine), 5 s.
- **Trait, Heavy:** you cannot be pushed or pulled.
- **Move, Ride the Wheel** (4 s; the wheel loses 3 HP): step onto an adjacent wheel and ride it until it strikes something (up to 6 hexes); the struck unit takes half Bowl damage and is Curdled. When no adjacent wheel can roll at least 1 hex: 1 hex and Jam 2. [M]: +2 hexes.
- **Hand:** 5 slots. Why: wheels and Rind take time to age, so the cellar keeps a few in reserve.
- **Keepsake:** Roll Out a Wheel (Calls). Why: Bowl and the class's cover game need a wheel to exist.
- **Summon, Roll Out a Wheel** (Calls, 8 s): place a cheese wheel object (8 HP, max 2, stays until destroyed) on an adjacent hex; it lands for 2 damage to adjacent monsters, then blocks movement and lines. [E:Cheese]: 12 HP.
- **Active, Bowl** (Arts, 5 s): push an adjacent wheel away from you; it rolls up to 6 hexes until it strikes a unit, object or wall. The struck unit takes 4 + hexes travelled damage and is Curdled; the wheel stops beside it. [P] adds pips. Allies in the path get bowled too. **Spoil 1.**
- **Passive, Aged Rind** (Rites, 12 s, lasts 4 Bells): an ally within 3 (or you) gains Rind 4, and +1 Rind each Bell (max 8). [E:Brine]: also removes all statuses from them. **Exhaust** (one Cheese die).
- **Fuse cards in the pool:**
  - **Rind Wrap** (Fuse 3, Clung to an ally or yourself within 3; 4 s Arts): wrap them in cloth and wax; when it sets, they gain Rind 4 and cannot be pushed or pulled until the next Bell. Open [E:Cheese]: Rind 6. Time it for the push that would throw them in the canal.
  - **Washed-Rind Parcel** (Fuse 4, Clung to a unit within 3; 5 s Arts): a parcel of over-ripe cheese stuck to a monster; when it bursts, 4 damage to that unit and 1 to every unit adjacent to it, allies included, all Curdled. Open [E:Brine]: Salted. **Spoil 1 (Fuse 4)**: the smell gets into your stores.
- **Plays differently:** moves cover around the board and does more damage the further the wheel travels, so positioning is the damage stat.

## 8. Scrap Shepherd

*"Easy, girls. Easy. That one's not grass."*

- **Role:** swarm summoner. **Elements:** Rust, Steam. **HP:** 22.
- **Dice:** Flock, Cog d4 × 3 + Copper d8 (Rust), 6 s. Rich in Motion faces (expected 0.875 per roll).
- **Trait, Flock:** you can have up to 5 lambs. When a lamb is killed, a Motion face drops into your Tray. A lamb that runs out of Bells does not, and a downed or ghost shepherd gains none.
- **Move, Shepherd's Crook** (3 s; that lamb loses 1 Bell): swap places with one of your lambs within 5; the lamb takes your place in every telegraph. Or vault 1 hex on the crook for Spoil 1, lambs or not. [M]: range 7.
- **Hand:** 5 slots. Why: a whistle and four commands for the flock; cheap cards cycle quickly.
- **Keepsakes:** Whistle (Arts) and Wind a Lamb (Calls). Why: the whistle hangs on a lanyard and the winding key never leaves the shepherd's pocket; the flock is the damage, so it must never stall.
- **Summon, Wind a Lamb** (Calls, 4 s): a tin lamb (5 HP, lasts 6 Bells) on an adjacent hex. At each Bell it moves 1 towards the nearest monster and nibbles an adjacent monster: 1 damage and Corroded 1. [E:Steam]: it bursts on death for 2 damage to adjacent units.
- **Active, Whistle** (Arts, 3 s): every lamb moves up to 2 hexes in one direction you choose, at once. Each [M] adds 1 hex. Lambs that run into things Bump; each lamb that Bumps an enemy also deals it 2 damage. Whistling the flock into the crowd is the Shepherd's main burst.
- **Passive, Flocking** (Rites, 10 s, lasts 4 Bells): lambs adjacent to another lamb take no Bump damage and nibble for 3. [E:Rust]: nibbles apply Corroded 2. **Jam 1.** Two lambs side by side are a flock.
- **Fuse cards in the pool:**
  - **Lamb in a Crate** (Fuse 3, Set on an empty hex within 4; 7 s Calls): post a crate; it springs open and a tin lamb (3 HP, 5 Bells) stands there, and every adjacent monster takes 1. If the hex is taken by then, the lamb lands on the nearest free hex and whatever stood there takes 1. Open [E:Rust]: the lamb's nibbles apply Corroded 2 for its whole life.
  - **Overwound** (Fuse 3, Clung to one of your lambs within 5; 4 s Arts): wind a lamb past its limit; its spring snaps for 2 damage to every unit adjacent to it, allies included, and the lamb is destroyed (it counts as killed, so a Motion face drops). Open [E:Rust]: Corroded 1 on everything hit. Whistle it into the pack before it goes.
- **Plays differently:** controls five bodies at once, body-blocks telegraphs with lambs, and stacks Corroded so the rest of the party hits harder.

## 9. Underwriter

*"I don't fight monsters. I fight odds."*

- **Role:** dice support. **Elements:** Ink and Stars. **HP:** 18.
- **Dice:** Ledger, Bent Coin × 2 + Moon d12 (Ink), 5 s. At least one Star on 77% of rolls, at least one Crack on 77%.
- **Trait, Bad Debt:** your Cracks deal no HP Backlash. They stay in your Tray (expiring normally), add 1 s to that dice group's cooldown, and a Flip turns them into Stars. Each Crack still in the Tray costs 1 HP at every Bell.
- **Move, Hedged Leap** (2.5 s; any 1 face, Cracks included): pick a free hex within 3 and toss a coin: heads, land there; tails, land on a random free hex beside it, which may be inside a telegraph. Paying with a Star skips the toss. [M]: range 4.
- **Hand:** 6 slots. Why: a full table of open bets; long support cards need room to wait for the right moment.
- **Keepsake:** none, fully drawn. Why: a gambler's hand is never the same twice.
- **Active, Adjust the Odds** (Arts, 3 s): Flip, Reroll or Gift one face in your Tray or in an ally's Tray within 4 hexes. Flipping a Crack into a Star deals 3 damage to a monster within 4 (collecting the debt) and 1 Backlash to you, at most 2 HP per Bell. [P] 3+: two faces.
- **Passive, Policy** (Rites, 10 s, lasts 3 Bells): insure an ally within 4. Once per Bell, when they take damage, they gain a Star and you gain an Ink face. [E:Ink]: lasts 1 more Bell. **Exhaust** (Ink die).
- **Combo, Double or Nothing** (Calls, 12 s): choose a hero within 4 and toss a coin. Heads (50%): every Pips face in their Tray doubles (max 6), and a monster within 4 takes damage equal to the Pips gained. Tails: every Pips face halves, rounding down (0 becomes Blank and is discarded). [Star]: toss twice and keep the better (75% heads). Tails also **Recoil 2**.
- **Fuse cards in the pool:**
  - **Futures Contract** (Fuse 5, Clung to an ally within 4; 4 s Arts): a bet that matures on them; when it does, they gain a Star. Open [Crack]: it pays 2 Stars instead, and a monster within 4 of them takes 3. Bad Debt keeps your Cracks, so you can pay one in late.
  - **Margin Call** (Fuse 4, Clung to a monster within 4; 5 s Arts): when the call comes, the monster takes 2 damage plus 2 for every Star in your Tray at that moment (at most 3 count). **Spoil 2 (Fuse 4)**: then your two oldest faces are called in. Hold your Stars until it lands; spend your old faces before it does.
- **Plays differently:** hardly touches the board. Plays everyone else's dice, turns bad luck into Stars, and makes the whole party's probability visible and exciting.

## 10. The Half-Drowned

*"The canal took my sister. It took half of me. I'm here for the rest."*

- **Role:** risk bruiser. **Elements:** Ink, Ferment. **HP:** 24.
- **Dice:** Undertow, Witchbone d10 (Ink) + Witchbone d10 (Ferment) + Bent Coin, 5 s. At least one Crack on 68% of rolls.
- **Trait, Corruption:** a gauge from 0 to 10. Each Crack you roll adds 1 Corruption instead of Backlash and stays in your Tray. Every 2 Corruption gives +1 damage on your Arts. At 4 or more, you lose 1 HP at every Bell. At 10 the deep **takes hold**: at the next Bell you declare a monster intent (aimed, 3 hexes in front of you towards the nearest enemy, 6 damage to enemies only) and cannot act until it resolves. Then Corruption returns to 0.
- **Move, Drag Under** (3 s; Corruption +1): sink and surface on a free hex within 4 that is canal, beside the canal, or beside a Proving unit, which gains 1 Proving. [M]: range 6.
- **Hand:** 4 slots. Why: the canal took half of them: fewer cards, harder hits.
- **Keepsake:** none, fully drawn. Why: the deep gives what it wants, when it wants.
- **Active, Grasp of the Deep** (Arts, 5 s): pull a unit up to 3 hexes away in a line to the hex next to you; 2 damage. [P] adds pips. [E:Ink]: Blot it. **Corruption +1.**
- **Passive, Let It In** (Rites, 6 s, lasts 2 Bells): gain 2 Corruption now and let the brine in. Your hits apply 1 Proving.
- **Call, Spore Bloom** (Calls, 10 s): every monster within 2 hexes gains Proving 2 and starts **Blooming**. At the next Bell, after Proving grows, each Blooming monster bursts: it and every unit beside it take damage equal to its Proving, which is removed. [E:Ferment]: +1 Proving. **Corruption +2.**
- **Fuse cards in the pool:**
  - **Borrowed Breath** (4 s Arts): pull a unit up to 3 hexes away in a line to the hex next to you; 3 damage. **Backfire 2**: 3 s later the deep wants the breath back, from you and everyone beside you. Pull a monster in, then step away from your friends.
  - **Hold Your Breath** (Fuse 4, Carried, Sealed; 6 s Arts): the canal breathes out through you: 3 damage and 1 Proving to every unit adjacent to you, allies included. **Charge [E:Ferment]**: without it you only cough, and the card comes back early. Sealed: it stays lit when you Drag Under.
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
