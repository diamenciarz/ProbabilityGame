# Classes

Ten classes defend Lockhaven. Each one is a trade of the city turned into a way of fighting, and each has one rule that no other class has (its **trait**). The cards below are all of the class's cards; together they make its **dedicated deck** (core rules 16.3), which never changes. No card is shared between classes. **Playtest focus:** the Kitchen Witch and the Stoker; the other eight classes stay documented but are not tuned yet. Each class has one hand with a fixed number of slots, sized to the speed of its cards: classes built on short cards get small hands, classes built on long cards get large ones (see core rules sections 5.2 and 14.1). Some classes have **keepsakes**: cards with their own slot that never enter the deck and return to that slot after their cooldown. The others draw every card. Every class also has its own **Move** (core rules section 3.1): there is no generic step, and every Move costs something.

Notation: [F] Force ("+2 per Force" adds 2 for each Force on the face; "[F] 2+" needs a face with 2 or more Force), [M] Motion, [W] Ward, [S] Spring, [Any] any face (the card says what each symbol gives). Every card also has a rare slot for a Hook, Fork, Poppet or Skeleton Key face ([dice](../rules/dice.md#11-symbols)). Every class's cards have sockets for all four common symbols, so any face is useful to any class. Dice carry no elements: a **bold element** at the start of a card's effect is the element whose status it applies to every monster it hits (never to heroes or summons); "**Milk**, [W]: Lulled" ties the status to a socket. "Needs" means the socket must be filled. **Bold keywords** after a card (Enrage, Recoil, Corruption, Backfire) are its drawback; see [core rules section 5.8](../rules/core-rules.md#58-drawbacks). **Fall Back N** is an escape, not a drawback: you are pushed N hexes away from the target, never into a live telegraph, wall or unsafe canal. **Fuse N** means the effect resolves N seconds after the play, on whatever is there then, the player and allies included; **Set**, **Carried** and **Clung** say what the Fuse follows, an **open** socket can still be filled during the countdown, and a **charge** socket must be or the Fuse gutters; see [core rules section 5.9](../rules/core-rules.md#59-fuse-delayed-effects). Each class has Fuse cards in its deck, written with the cooldown last, as in (Fuse 4, Clung; 4 s Arts); their full values are in core rules 16.10. The Fuse sim is in place; those cards are not in `data/cards` yet. Three classes also have a **projectile** card in their deck, written the same way, as in (Projectile; 4 s Arts): it launches a slow shot that hits the first unit in its way ([projectiles](../rules/projectiles.md)); those are not in `data/cards` yet either. About two thirds of each class's signature cards carry one, fitted to the class. See [core rules](../rules/core-rules.md) and [elements](../rules/elements.md).

## At a glance

| Class | Role | Elements | HP | Hand | Keepsakes | Trait in one line |
|---|---|---|---|---|---|---|
| Kitchen Witch | Support: sustain and buffs | Milk, Cheese | 22 | 5 | 1 | Bigger Tray; cooks three-ingredient recipes from Force, Motion and Ward |
| Lamplighter | Zone control | Gaslight, Steam | 18 | 4 | 1 | Damage runs only along lines between lamps |
| Lockkeeper | Displacement and terrain | Brine, Rust | 21 | 5 | 0 | Walks in the canal; floods the streets |
| Notary of the Deep | Intent control | Ink, Brine | 22 | 4 | 1 | Sees monsters' next intents a Bell early; rewrites them |
| Bellringer | Tempo and cooldown support | Milk, Gaslight | 20 | 6 | 0 | The only hero who touches the Bell |
| Stoker | Tank and burst | Steam, Rust | 32 | 4 | 2 | Boiler gauge fills when hit; vents on everyone nearby |
| Affineur | Defender | Cheese, Brine | 24 | 5 | 1 | Rolls cheese wheels as cover and bowling balls |
| Scrap Shepherd | Swarm summoner | Rust, Steam | 22 | 5 | 2 | Herds up to five clockwork lambs |
| Underwriter | Dice support | Ink | 18 | 6 | 0 | Her Blanks pay interest: a rerolled Blank lands one symbol bigger |
| The Half-Drowned | Risk bruiser | Ink, Ferment | 24 | 4 | 0 | Her own cards feed Corruption; at 4+ it drains 1 HP per Bell; at full, the deep takes control |

Every class owns 1 or 2 elements. Every element but Ferment appears in two or three classes; Ferment is the Half-Drowned's alone, and the Brinebloat carries Proving onto the board for everyone. Roles never repeat. Statuses never interact; a party gets the most from them by layering different heroes' statuses on the same monster ([elements](../rules/elements.md)).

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

A class unlocked by a night can be picked from the next night on. The campaign's progress decides which classes are open, in the campaign and in the Long Night; a player who drops in can pick any open class at any Night, with nothing to catch up on.

---

## 1. Kitchen Witch

*"Nobody fights well on an empty stomach, least of all against the end of the world."*

- **Role:** support (healing, face supply). **Elements:** Milk, Cheese. **HP:** 22.
- **Dice:** Pantry, Moon × 3, 5 s.
- **Trait, Larder:** your Tray holds 8 faces instead of 6.
- **Move, Butter Glide** (3 s; costs a Ward face, else Recoil 1): lay butter on 3 hexes in a line from an adjacent hex and glide to any of them. Allies who enter butter glide along it; monsters who enter it, and heroes pushed onto it, skid until they hit something, colliding for 2, and monsters' aimed attacks turn with the skid (core rules 8.1). Butter melts after 3 Bells, or at once under heat such as Steam. [M]: 5 hexes.
- **Hand:** 5 slots. Why: counter space: ingredients wait in hand for the right recipe.
- **Keepsake:** Simmer (Rites). Why: the cauldron is always on the fire, and every meal depends on it.
- **Active, Ladle Lob** (Arts, 3 s): throw stew at a unit up to 3 hexes away: **Milk or Cheese**, your pick as you aim: 2 damage (an ally is not damaged), and the target's hex is buttered. [M]: range 5. [F]: +2 damage per Force. Cheese on one Lob and Milk on the next leave a monster Curdled and Lulled at once.
- **Passive, Simmer** (Rites, 11.5 s, lasts 3 Bells). Set a cauldron (6 HP object) on an adjacent hex. Each Bell, every ally adjacent to it heals 2 and gains a `ward x1` face. [S]: lasts 1 more Bell.
- **Combo, Three-Course Supper** (Calls, 14 s). **Milk and Cheese.** Needs [F], [M] and [W], the three ingredients. All allies within 2 hexes heal 4; all monsters within 2 hexes take 4 damage, are Curdled and are Lulled. Chance of all three ingredients: 22% on one Pantry roll, 49% with the Satchel's roll beside it, and more when the Larder holds faces across two rolls.
- **Fuse cards:**
  - **Packed Lunch** (Fuse 4, Clung; 4 s Arts): wrap a lunch for an ally or yourself within 3; when they open it, they heal 4. Open [W]: they also gain 3 Ward. It follows them anywhere, so send it to whoever will be in trouble in four seconds, not whoever is hurt now.
  - **Boil-Over** (Fuse 3, Clung to your cauldron within 4; 5 s Arts): the pot boils over: 2 damage to every unit adjacent to the cauldron, allies included, then those hexes are buttered. **Milk**, open [W]: monsters hit are Lulled. Herd monsters round the pot, and call your friends off it before it spits; anyone who slips back onto the fresh butter skids.
- **Plays differently:** hoards specific faces against the 8 s expiry clock, plans meals two rolls ahead, and feeds the party faces as well as health.

## 2. Lamplighter

*"Every lamp I light is a street they can't hide in."*

- **Role:** zone control. **Elements:** Gaslight, Steam. **HP:** 18.
- **Dice:** Wick, Brass × 2 + Fork, 5 s. The Fork face echoes an Arc's damage onto a monster just off the line.
- **Trait, Lamp Network:** your lamps are objects (4 HP, last 4 Bells, max 3). Placing a lamp deals 1 damage to each adjacent monster. At each Bell, every monster adjacent to a lamp becomes Exposed.
- **Move, Wick Jump** (3 s; the lamp loses 2 HP): jump to a hex beside one of your lamps within 6; the flame flashes along the line you crossed for 1 damage to every unit on it, allies included. With no lamp: 1 hex and Recoil 1. [W]: the lamp loses nothing.
- **Hand:** 4 slots. Why: one hand holds the pole; each card is placed with care around the lamps.
- **Keepsake:** Light a Lamp (Calls). Why: every other card needs lamps on the board, so the lamp is never out of reach.
- **Summon, Light a Lamp** (Calls, 10 s): place a lamp on an empty hex within 3. Placing it deals 1 damage to each adjacent monster. [F] 2+: the lamp has 8 HP. [M]: +2 range per Motion, to plant a lamp ahead of the crowd. [S]: the lamp lasts 2 more Bells.
- **Active, Arc the Wick** (Arts, 4.5 s): flame runs along a straight line between you and a lamp, or between two lamps (up to 6 hexes). 1 damage to every unit on it, allies included. **Gaslight:** every monster on it is Exposed (its guards are off). [F]: +2 damage per Force. [W]: allies on the line take no damage.
- **Passive, Pilot Flame** (Rites, 8 s, lasts 2 Bells): lamps affect monsters within 2 hexes instead of 1 and add 1 Pressure (**Steam**) at each Bell to every monster in range. [S]: lasts 1 more Bell. **Recoil 1.**
- **Fuse cards:**
  - **Long Wick** (Fuse 3, Clung to one of your lamps within 6; 5 s Arts): light a slow wick on a lamp; it flares for 2 damage to every unit adjacent to that lamp, allies included, and melts butter there. **Steam**, open [F] 2+: monsters hit gain 2 Pressure. Cast it, then Wick Jump away from the lamp before it goes.
  - **Gas Main** (Fuse 5, Set on the line between two of your lamps; 8 s Calls): crack the main and let gas pool along the line. **Charge [F]:** the spark: 5 damage to every unit on the line, allies included; **Gaslight:** monsters on it are Exposed. Without a spark by the last second the gas drifts away and the card comes back early. The Satchel or a Ghost's Gift can be the spark you were waiting for.
- **Projectile card:**
  - **Will-o'-the-Wick** (Projectile; 4.5 s Arts): one of your lamps within 6 spits an ember from a hex beside it, along a line you choose. It is a projectile ([projectiles](../rules/projectiles.md): one hex every 2.5 s, range 6) that hits the first unit in its way for 2 damage. **Gaslight:** the monster it hits is Exposed. [F]: +2 damage per Force. [M]: the ember starts 1 hex further along its line per Motion, to time a shoot-down. It melts butter on every hex it crosses. Lamps become turrets: plant one ahead of a shooter's lane and spit embers back down it.
- **Plays differently:** never aims at monsters directly. Builds a geometry of lamps, then waits for monsters to walk onto the lines, and must keep allies off them. Exposed strips the guards that stop the rest of the party.

## 3. Lockkeeper

*"The canal has been trying to get into this city for three hundred years. Tonight I'm letting it, on my terms."*

- **Role:** displacement and terrain. **Elements:** Brine, Rust. **HP:** 22.
- **Dice:** Sluice, Copper × 2 + Grapnel, 5 s. The Hook face drags whatever a card hits 1 hex towards the Lockkeeper, often towards the canal.
- **Trait, Waterborn:** you can move into and stand in canal hexes, and being pushed into the canal deals you no damage.
- **Move, Lock Swim** (2.5 s; a street wade costs Recoil 1): swim up to 4 hexes through connected canal, shouldering Canal-born units in the way 1 hex aside; on the street, or into and out of the canal, 2 hexes. Every second swim that ends in the canal costs 1 HP. [M]: +2 canal hexes. [W]: no Recoil.
- **Hand:** 5 slots. Why: terrain cards are slow to come back, so a few must wait ready for the right push.
- **Keepsake:** none, fully drawn. Why: the canal gives what it gives; terrain cards come and go with the tide.
- **Active, Open the Sluice** (Arts, 4.5 s): choose a direction; push every unit in the 4 hexes of that line 1 hex along it; each takes 1 damage per hex moved. A unit that is not Canal-born and is pushed 2 or more hexes is knocked down: its live intent is cancelled. **Brine:** every pushed monster is Salted (its attacks deal 1 less). Each [M] adds 1 to the push. [W]: allies on the line are not pushed or damaged. Then you **Fall Back 1**: the gate's backwash carries you 1 hex away from the line, unless that hex is unsafe.
- **Passive, High Water** (Rites, 12 s, lasts 3 Bells): up to 3 connected street hexes beside a canal flood and become canal. Units on them are treated as pushed into the canal (small monsters drown). [F] 2+: flood 5 hexes.
- **Summon, Rusted Lock Gate** (Calls, 12 s): a gate across 2 adjacent hexes (10 HP, lasts 4 Bells) that blocks movement and lines. Units bumped into it take 1 extra Bump damage. **Rust:** monsters bumped into it gain Corroded 1. [F] 2+: Corroded 2. [S]: lasts 2 more Bells.
- **Fuse cards:**
  - **Floodgate Hook** (Fuse 3, Clung to any unit within 4; 3.5 s Arts): hook a gate chain to a unit; when it swings, the unit is pushed 2 hexes in the direction you chose. **Rust**, open [F] 2+: Corroded 1. On a monster it is a delayed shove into the canal; on an ally it drags them out of a telegraph that lands after it, which is a rescue if they hold still and a disaster if they step into the push.
  - **Sluice Timer** (Fuse 4, Set on a line of 4 from you; 5.5 s Arts): set the lock to open; every unit on the line is pushed 2 along it, 1 damage per hex moved, and a non-Canal-born unit moved 2 or more is knocked down. **Brine**, open [F] 2+: Salted. **Fall Back 1 (Fuse 4)**: the rush of water carries you back 1 hex too, from wherever you stand when it opens: a planned exit after the hit.
- **Projectile card:**
  - **Drift Log** (Projectile; 5.5 s Arts): float a waterlogged log from a hex beside you along a line, on street or canal. It is a projectile ([projectiles](../rules/projectiles.md)) that hits the first unit in its way for 1 damage and pushes it 2 along the line; a unit that is not Canal-born pushed 2 or more is knocked down. **Brine:** the monster hit is Salted. [M]: +1 push per Motion. [W]: an ally it hits takes no damage and is not pushed. You push off the log and **Fall Back 1**. A slow battering ram: it shoves monsters into other shots, into the canal, or off the hex a friend needs.
- **Plays differently:** deals almost no direct damage. Kills with drowning, collisions and terrain, and decides where everyone else fights.

## 4. Notary of the Deep

*"Sign here, here, and here. No, the tentacle is fine."*

- **Role:** intent control. **Elements:** Ink, Brine. **HP:** 22.
- **Dice:** Seal, Moon × 2 + Brass, 5 s.
- **Trait, Fine Print:** for monsters within 3 hexes you see, faintly, the intent they currently plan to declare at the next Bell. It can still change if the board changes before then. The range is from you to where the monster stands now, and only while you can act. Nothing is shown when that monster will not declare: its live intent outlasts the next Bell, or it will take Riposte. The faint picture is the declaration it would make on the hex it means to reach, with the damage it would declare. It does not play out a butter skid, and it does not apply the damage or push of an intent that resolves on that same Bell.
- **Move, Substitution** (4 s; a Motion face, else Recoil 2): swap places with an ally, summon or object within 4, or a monster within 2. The other unit takes your place in every telegraph, so a monster swapped into another's attack is a Turnabout, and an ally swapped carelessly takes your hit. [M]: +2 range.
- **Hand:** 4 slots. Why: a slim case, one clause always on top; the Notary wins with a few precise edits, not volume.
- **Keepsake:** Amend the Clause (Arts). Why: redirecting an intent is the class; it must be there when the right telegraph appears.
- **Active, Amend the Clause** (Arts, 5 s). **Ink:** Blot a monster within 4 hexes and choose the rotation (60° either way). The amended intent deals +2 damage to every monster it hits, and if it hits one the Notary gains a `force x2` face. When that aim has no other monster in it, the hit lands on the monster that made the intent for 50% of its damage, rounded down. Redirecting an aimed intent gives the Notary Ward 3 until the next Bell, and heals them 4 when that intent resolves. [F] 2+: up to 120°, and the target is Exposed. **Enrage** (the Blotted monster).
- **Passive, Binding Contract** (Rites, 12 s, lasts 2 Bells). Needs [Any]: +1 to each shared hit per Force, +2 range per Motion, 2 Ward per Ward, or +1 Bell per Spring. Bind a monster within 4 hexes and the monster nearest it (also within 4): whenever one takes damage, the other takes the same (no chains). **Brine:** both are Salted. **Recoil 2**: the Notary signs in their own blood.
- **Combo, Countersigned** (Calls, 10 s). Needs [F] and [M]. Swap the order numbers of two intents, or swap the hexes of two marked intents (each keeps its own damage). **Recoil 2.**
- **Also in the deck:** Quill Flick (Arts, 3.5 s): **Ink**, 1 damage and Blotted at range 3; [F]: +2 damage per Force; [S]: its slot locks 2 s less.
- **Fuse cards:**
  - **Postdated Clause** (Fuse 4, Clung to a monster within 4; 4 s Arts): an amendment that takes effect on its due date. When it resolves, the monster's live intent is Blotted 60° the way you chose, and deals +1 damage to every monster it hits. Open [F] 2+: 120° (if chosen) and Exposed. If the monster has no live intent by then, the clause lapses. Pairs with Fine Print: date it for the intent you can see coming.
  - **Power of Attorney** (Fuse 3, Clung to an ally within 4; 9 s Calls): when the document comes into force, you and the ally swap places, each taking the other's place in every telegraph. Open [W]: both gain 2 Ward. Signed early, it is a rescue; if either of you moves into danger meanwhile, the deed still executes.
- **Plays differently:** barely damages anything. Wins by editing telegraphs so the monsters fight each other, and is the party's Turnabout engine.

## 5. Bellringer

*"The Bell is not the monsters' clock. It's mine."*

- **Role:** tempo and cooldown support. **Elements:** Milk, Gaslight. **HP:** 20.
- **Dice:** Carillon, Brass × 3 + Clockwork, 6 s. The Clockwork die is rich in Spring.
- **Trait, Resonance:** every time the Bell rings, your Satchel group's remaining cooldown drops by 1 s.
- **Move, Carry on the Peal** (2.5 s; the Satchel group goes on cooldown without rolling): up to 3 hexes in the 1 s after a Bell, otherwise 1 hex. Moving on the beat is cheap for the Bellringer, because Resonance winds the Satchel back down at every Bell. [M]: +1 hex.
- **Hand:** 6 slots. Why: six bells in the tower; long tempo cards need more slots to stay responsive.
- **Keepsake:** none, fully drawn. Why: change-ringing is a sequence that never repeats; the deck cycles through peals.
- **Active, Toll** (Arts, 3.5 s): 2 damage to every monster within 2 hexes, and each gains **Knell** 1: +1 damage taken per stack, grows by 1 at every Bell (max 3), fades 1 Bell after the last Toll. **Milk**, [W]: they are all Lulled. [F] 2+: radius 3. [M]: centre it on a hex up to 1 away per Motion. Knell is the Bellringer's solo win condition: toll, keep the peal going, and every Bell makes the crowd softer.
- **Passive, Change-Ringing** (Rites, 12 s, lasts 2 Bells): allies within 3 hexes (and you) have every cooldown run 20% faster. **Gaslight**, [F] 2+: at the next Bell, every monster adjacent to an ally becomes Exposed. [S]: lasts 1 more Bell.
- **Call, Early Bell** (Calls, 14 s): the next Bell rings 2 s sooner (at once if it is due within 2 s) and is a **Loud Bell**, with its own chime the whole party hears: every summon's attack at it deals +2 damage, and Proving, Knell and every other growing status grow twice. Bells then continue at the normal rhythm from that one. [S]: 1 s sooner per Spring.
- **Fuse cards:**
  - **Wake-Up Chime** (Fuse 2.5, Clung to an ally or yourself within 4; 4-second Arts): a chime set to ring in their ear; every locked hand slot of theirs is Hastened 1 s. On the beat (it lands within 1 s after a Bell) it Hastens 1.5 s and also their Move and both dice groups. Open [W]: they also gain 2 Ward per Ward. Light it on the half-Bell and it lands on the beat.
  - **Cracked Bell** (Fuse 3, Carried; 8 s Calls): carry a cracked handbell as it builds to a peal: 3 damage to every unit within 2 of you, you and allies included, and every monster hit is Lulled. Open [W]: you gain 4 Ward as it rings. Walk it into the crowd and away from your friends.
- **Plays differently:** the only hero who changes the shared clock. Early Bell cashes in redirected attacks before monsters can re-aim and doubles the party's growing statuses, but also lands attacks on allies who haven't moved yet. Needs voice or ping communication.

## 6. Stoker

*"Hit me again. No, really. Please."*

- **Role:** tank and burst. **Elements:** Steam, Rust. **HP:** 32.
- **Dice:** Firebox, Witchbone × 2 + Cog, 5 s.
- **Trait, Boiler:** a gauge from 0 to 10. +1 per point of HP you lose (damage stopped by Ward does not count, nor does Overheat's own damage). At 10 you **Overheat**: 6 damage to every adjacent unit, 3 to yourself, Boiler to 0. The blast melts the butter on your hex and the six adjacent hexes.
- **Move, Steam Dash** (4 s; 2 Boiler, or 2 HP when the Boiler is below 2): dash up to 3 hexes in a straight line through units; each takes 2 damage, allies included; **Steam:** monsters gain 1 Pressure. The dash melts butter. [M]: +1 hex.
- **Hand:** 4 slots. Why: two hands and a shovel; short, brutal cards come back fast.
- **Keepsakes:** Shovel (Arts) and Blow the Valve (Calls). Why: Boiler management needs a guaranteed hit and a guaranteed release valve, or the Stoker cooks the party.
- **Active, Shovel** (Arts, 5 s): 2 damage and push 1 to an adjacent unit; **Steam:** a monster gains 1 Pressure. [F]: +2 damage per Force. [M]: +1 push per Motion. **Enrage.**
- **Passive, Banked Coals** (Rites, 10 s, lasts 3 Bells): you take 1 less from each hit that is not your own (Overheat and Recoil are not reduced). Another hero within 1 hex takes 1 less from each such hit, and you take that 1 instead. Ward on you can absorb it, and your own reduction does not apply to it. Every hit you take adds 1 extra to the Boiler, and each HP that hit costs you adds 1 more. **Rust:** each monster that damages you gains Corroded 1. [W]: you and each hero within 1 gain 2 Ward per Ward. [S]: lasts 1 more Bell. The nearest living hero who has Banked Coals guards; the lowest id wins a tie. A downed hero does not guard. Summons are not guarded.
- **Combo, Blow the Valve** (Calls, 8 s). Needs Boiler 4+. Deal damage equal to the Boiler to every adjacent unit and push them 1; Boiler to 0. **Steam:** every monster hit gains 2 Pressure. [F]: +1 Pressure per Force. **Recoil 1** (it feeds the next Boiler).
- **Fuse card:**
  - **Hot Coal in the Pocket** (Fuse 3, Carried; 6 s Arts): drop a live coal in your coat; in 3 s it bursts: 2 damage to every unit within 1 of you, you included (your share feeds the Boiler); **Steam:** monsters gain 1 Pressure. Open [F] 2+: +2 damage. Light it, Steam Dash into the pack, and hope nothing shoves you out before it goes.
- **Projectile card:**
  - **Shovel a Clinker** (Projectile; 4.5 s Arts): shovel a white-hot clinker onto a hex beside you; it rolls away along that line as a projectile ([projectiles](../rules/projectiles.md)) and hits the first unit in its way for 3 damage. **Steam:** a monster hit gains 1 Pressure. [F]: +2 damage per Force. [M]: the unit hit is pushed 1 along the line per Motion. It melts butter on every hex it crosses. **Enrage.** Roll it down the lane a monster is walking up, or stand in front of a shot meant for a friend and roll one back at it.
- **Plays differently:** walks into telegraphs on purpose. A walking bomb the party must give space to, and the only class that wants to be hit.

## 7. Affineur

*"Twelve months in the cave. Harder than iron and twice as stubborn."*

- **Role:** defender. **Elements:** Cheese, Brine. **HP:** 24.
- **Dice:** Cellar, Copper × 2 + Poppet, 5 s. The Poppet face gives 3 Ward to whichever hero stands nearest the card's target.
- **Trait, Heavy:** you cannot be pushed or pulled.
- **Move, Ride the Wheel** (4 s; the wheel loses 3 HP): step onto an adjacent wheel and ride it until it strikes something (up to 6 hexes); the struck unit takes half Bowl damage and is Curdled. When no adjacent wheel can roll at least 1 hex: 1 hex and Recoil 1. [M]: +2 hexes.
- **Hand:** 5 slots. Why: wheels and Rind take time to age, so the cellar keeps a few in reserve.
- **Keepsake:** Roll Out a Wheel (Calls). Why: Bowl and the class's cover game need a wheel to exist.
- **Summon, Roll Out a Wheel** (Calls, 8 s): place a cheese wheel object (8 HP, max 2, stays until destroyed) on an adjacent hex; it lands for 2 damage to adjacent monsters, then blocks movement and lines. [F] 2+: 12 HP.
- **Active, Bowl** (Arts, 5.5 s): push an adjacent wheel away from you; it rolls up to 6 hexes until it strikes a unit, object or wall. The struck unit takes 4 + hexes travelled damage, and **Cheese:** a struck monster is Curdled; the wheel stops beside it. [F]: +2 damage per Force. [M]: rolls 1 more hex per Motion. Allies in the path get bowled too.
- **Passive, Aged Rind** (Rites, 12 s, lasts 4 Bells): an ally within 3 (or you) gains Rind 3, and +1 Rind each Bell (max 8). [W]: +2 Rind per Ward. [S]: lasts 1 more Bell.
- **Fuse cards:**
  - **Rind Wrap** (Fuse 3, Clung to an ally or yourself within 3; 4-second Arts): wrap them in cloth and wax; when it sets, they gain Rind 4 and cannot be pushed or pulled until the next Bell. Open [W]: Rind 6. Time it for the push that would throw them in the canal.
  - **Washed-Rind Parcel** (Fuse 4, Clung to a unit within 3; 5.5 s Arts): a parcel of over-ripe cheese stuck to a monster; when it bursts, 4 damage to that unit and 1 to every unit adjacent to it, allies included; **Cheese:** the monsters hit are Curdled. **Brine**, open [F] 2+: Salted.
- **Plays differently:** moves cover around the board and does more damage the further the wheel travels, so positioning is the damage stat.

## 8. Scrap Shepherd

*"Easy, girls. Easy. That one's not grass."*

- **Role:** swarm summoner. **Elements:** Rust, Steam. **HP:** 22.
- **Dice:** Flock, Cog × 3 + Copper, 6 s. Light on Force but even across Motion, Ward and Spring (57% each per roll).
- **Trait, Flock:** you can have up to 5 lambs. When a lamb is killed, a Motion face drops into your Tray. A lamb that runs out of Bells does not, and a downed or ghost shepherd gains none.
- **Move, Shepherd's Crook** (3 s; that lamb loses 1 Bell): swap places with one of your lambs within 5; the lamb takes your place in every telegraph. Or vault 1 hex on the crook for any 1 face, lambs or not. [M]: range 7.
- **Hand:** 5 slots. Why: a whistle and four commands for the flock; cheap cards cycle quickly.
- **Keepsakes:** Whistle (Arts) and Wind a Lamb (Calls). Why: the whistle hangs on a lanyard and the winding key never leaves the shepherd's pocket; the flock is the damage, so it must never stall.
- **Summon, Wind a Lamb** (Calls, 4-second cooldown): a tin lamb (5 HP, lasts 6 Bells) on an adjacent hex. At each Bell it moves 1 towards the nearest monster and nibbles an adjacent monster: **Rust**, 1 damage and Corroded 1. **Steam**, [F] 2+: it bursts on death for 2 damage to adjacent units, and adjacent monsters gain 1 Pressure. [W]: +3 HP per Ward. [S]: lasts 2 more Bells.
- **Active, Whistle** (Arts, 3 s): every lamb moves up to 2 hexes in one direction you choose, at once. Each [M] adds 1 hex. Lambs that run into things Bump; each lamb that Bumps an enemy also deals it 2 damage. Whistling the flock into the crowd is the Shepherd's main burst.
- **Passive, Flocking** (Rites, 11 s, lasts 4 Bells): lambs adjacent to another lamb take no Bump damage and nibble for 3. **Rust**, [F] 2+: nibbles apply Corroded 2. Two lambs side by side are a flock.
- **Fuse cards:**
  - **Lamb in a Crate** (Fuse 3, Set on an empty hex within 4; 7 s Calls): post a crate; it springs open and a tin lamb (3 HP, 5 Bells) stands there, and every adjacent monster takes 1. If the hex is taken by then, the lamb lands on the nearest free hex and whatever stood there takes 1. **Rust**, open [M]: the lamb's nibbles apply Corroded 2 for its whole life. Send a Motion face in once the crate has landed.
  - **Overwound** (Fuse 3, Clung to one of your lambs within 5; 4 s Arts): wind a lamb past its limit; its spring snaps for 2 damage to every unit adjacent to it, allies included, and the lamb is destroyed (it counts as killed, so a Motion face drops). **Rust**, open [M]: Corroded 1 on every monster hit. Whistle it into the pack before it goes.
- **Plays differently:** controls five bodies at once, body-blocks telegraphs with lambs, and stacks Corroded so the rest of the party hits harder.

## 9. Underwriter

*"I don't fight monsters. I fight odds."*

- **Role:** dice support. **Elements:** Ink. **HP:** 18.
- **Dice:** Ledger, Bent Coin × 2 + Moon, 5 s. A Blank waits on 75% of rolls, and each one pays interest.
- **Trait, Interest:** when one of your Blanks rerolls, the face it lands gains 1 more of its first symbol: a Bent Coin's `force x1` lands as `force x2`, a Moon's `motion x1` as `motion x2`. Your slow dice come back bigger, so waiting on them is a bet, not a loss.
- **Move, Hedged Leap** (2.5 s; any 1 face): pick a free hex within 3 and toss a coin: heads, land there; tails, land on a random free hex beside it, which may be inside a telegraph. Paying with a Motion face skips the toss. [M]: range 4.
- **Hand:** 6 slots. Why: a full table of open bets; long support cards need room to wait for the right moment.
- **Keepsake:** none, fully drawn. Why: a gambler's hand is never the same twice.
- **Active, Adjust the Odds** (Arts, 3 s): Flip, Set or Gift one face in your Tray or in an ally's Tray within 4 hexes, then collect: **Ink**, the monster nearest that Tray's owner, within 4 of them, takes 2 damage and is Blotted. [F]: +2 damage per Force. [M]: range 6. [S]: a second face too.
- **Passive, Policy** (Rites, 12 s, lasts 3 Bells): insure an ally within 4. Once per Bell, when they take damage, they gain a `force x2` face and you gain a `ward x1` face. [W]: they gain 2 Ward per Ward now. [S]: lasts 1 more Bell.
- **Combo, Double or Nothing** (Calls, 12 s): choose a hero within 4 and toss a coin. Heads (50%): every Force face in their Tray gains 1 Force (max 3), and a monster within 4 takes 2 damage per Force gained. Tails: every Force face with 2 or more Force loses 1. [S]: toss twice and keep the better (75% heads). Tails also **Recoil 2**.
- **Fuse cards:**
  - **Futures Contract** (Fuse 5, Clung to an ally within 4; 4 s Arts): a bet that matures on them; when it does, they gain a `force x2` face. Open [S]: a second one, and a monster within 4 of them takes 3. Pay the Spring in late, when you know it will be spare.
  - **Margin Call** (Fuse 4, Clung to a monster within 4; 5.5 s Arts): when the call comes, **Ink:** the monster is Blotted and takes 2 damage plus 2 for every bright face in your Tray at that moment (at most 3 count). Hold your big faces until it lands.
- **Plays differently:** hardly touches the board. Plays everyone else's dice, turns slow dice into big faces, and makes the whole party's probability visible and exciting.

## 10. The Half-Drowned

*"The canal took my sister. It took half of me. I'm here for the rest."*

- **Role:** risk bruiser. **Elements:** Ink, Ferment. **HP:** 24.
- **Dice:** Undertow, Witchbone × 2 + Bent Coin, 5 s. The heaviest Force of any class, and a Blank waits on 78% of rolls.
- **Trait, Corruption:** a gauge from 0 to 10, filled by your own cards (Grasp, Spore Bloom, Let It In) and Drag Under. Every 2 Corruption gives +1 damage on your Arts. At 4 or more, you lose 1 HP at every Bell. At 10 the deep **takes hold**: at the next Bell you declare a monster intent (aimed, 3 hexes in front of you towards the nearest enemy, 6 damage to enemies only) and cannot act until it resolves. Then Corruption returns to 0.
- **Move, Drag Under** (3 s; Corruption +1): sink and surface on a free hex within 4 that is canal, beside the canal, or beside a Proving unit, which gains 1 Proving. [M]: range 6.
- **Hand:** 4 slots. Why: the canal took half of them: fewer cards, harder hits.
- **Keepsake:** none, fully drawn. Why: the deep gives what it wants, when it wants.
- **Active, Grasp of the Deep** (Arts, 5 s): pull a unit up to 3 hexes away in a line to the hex next to you; 2 damage. **Ink:** a monster is Blotted. [F]: +2 damage per Force. [M]: +1 range per Motion. **Corruption +1.**
- **Passive, Let It In** (Rites, 6 s, lasts 2 Bells): gain 2 Corruption now and let the brine in. **Ferment:** your hits give monsters 1 Proving. [W]: gain 2 Ward per Ward. [S]: lasts 1 more Bell.
- **Call, Spore Bloom** (Calls, 10 s): **Ferment:** every monster within 2 hexes gains Proving 2 and starts **Blooming** (a card effect, not a status). At the next Bell, after Proving grows, each Blooming monster bursts: it and every unit beside it take damage equal to its Proving, which is removed. [F] 2+: +1 Proving. **Corruption +2.**
- **Fuse cards:**
  - **Borrowed Breath** (4 s Arts): pull a unit up to 3 hexes away in a line to the hex next to you; 3 damage. **Backfire 2**: 3 s later the deep wants the breath back, from you and everyone beside you. Pull a monster in, then step away from your friends.
  - **Hold Your Breath** (Fuse 4, Carried, Sealed; 6 s Arts): the canal breathes out through you: 3 damage to every unit adjacent to you, allies included; **Ferment:** monsters gain 1 Proving. **Charge [F] 2+**: without it you only cough, and the card comes back early. Sealed: it stays lit when you Drag Under.
- **Plays differently:** manages a meter that rises with every strong card she plays. Hits harder the closer it gets to losing control, and its bursts hurt anyone standing too close. The serious heart of the cast.

---

## A die on a card beats the die alone

Core rules 5.11: spending a face on a card must be stronger than that face's basic use (Charge counted on the same card, Step, Cover, Wind, and the rares' basic uses). Checked for the playtest classes:

| Class | Card | Socket | Card gives | Basic use gives | Result |
|---|---|---|---|---|---|
| Kitchen Witch | Ladle Lob | [F] | +2 damage per Force | Charge +1 per Force | passes |
| Kitchen Witch | Ladle Lob | [M] | range 3 to 5 | Step: a free Butter Glide | **fails**: 2 more range is worth less than a free Move |
| Kitchen Witch | Simmer | [S] | +1 Bell of healing 2 and a `ward x1` face per adjacent ally | Wind: 1 s off one slot | passes |
| Kitchen Witch | Three-Course Supper | needs [F], [M], [W] | the card itself: heal 4 to allies, 4 damage, Curdled and Lulled in radius 2 | Charge +1, Step, Cover 2 | passes |
| Kitchen Witch | Packed Lunch | open [W] | 3 Ward on the target | Cover: 2 Ward on you | passes |
| Kitchen Witch | Boil-Over | open [W] | monsters hit are Lulled (each live intent 1 Bell later) | Cover: 2 Ward | passes |
| Stoker | Shovel | [F] | +2 damage per Force | Charge +1 per Force | passes |
| Stoker | Shovel | [M] | +1 push per Motion | Step: a free Steam Dash (2 damage to each unit passed, Pressure 1) | **fails** |
| Stoker | Banked Coals | [W] | 2 Ward per Ward to you and each hero within 1 | Cover: 2 Ward per Ward to you | **fails** when no hero is within 1 (equal), passes with one |
| Stoker | Banked Coals | [S] | +1 Bell of the guard | Wind: 1 s off one slot | passes |
| Stoker | Blow the Valve | [F] | +1 Pressure per Force on each monster hit (Pressure caps at 4; the card already gives 2) | Charge: +1 damage per Force to every unit hit | **fails**: about equal, and worth nothing on a monster already at Pressure 3 or more |
| Stoker | Hot Coal in the Pocket | open [F] 2+ | +2 damage | Charge with the same `force x2` face: +2 damage; a `force x3` face: +3 | **fails** (equal, or worse with `force x3`) |
| Stoker | Shovel a Clinker | [F] | +2 damage per Force | Charge +1 per Force | passes |
| Stoker | Shovel a Clinker | [M] | the unit hit is pushed 1 per Motion | Step: a free Steam Dash | **fails** |
| Both | every card | rare slot | Hook pull 1, Fork half damage to a second monster, Poppet 3 Ward, Key ignores guards | Haul pull 1, Spark 1 damage, Stand-in 3 Ward, Pick strips guards | **fails** on most cards: each rider is about equal to its basic use |

Cards that fail need their socket rewritten before the playtest; none is changed here.

## Dice group figures

Calculated by full enumeration of every face combination (`tools/balance/dice/symbols.py`). Every die has six equally likely faces. Doubles and Jackpot use the rule in [dice section 4.5](../rules/dice.md#45-doubles-and-jackpot-welding): two or three identical bright faces in one roll.

| Dice group | Cooldown | Avg Force | P(1+ Motion) | P(1+ Ward) | P(1+ Spring) | P(1+ rare) | P(1+ Blank) | P(Doubles) | P(Jackpot) |
|---|---|---|---|---|---|---|---|---|---|
| Starter bag: 2 Cog | 3.7 s | 0.80 | 36% | 36% | 36% | 0% | 31% | 0.0% | 0.00% |
| Kitchen Witch, Pantry: 3 Moon | 5 s | 1.50 | 70% | 70% | 0% | 0% | 0% | 7.4% | 0.46% |
| Lamplighter, Wick: 2 Brass, Fork | 5 s | 2.00 | 49% | 49% | 36% | 20% Fork | 42% | 7.4% | 0.46% |
| Lockkeeper, Sluice: 2 Copper, Grapnel | 5 s | 1.83 | 42% | 42% | 42% | 17% Hook | 0% | 2.8% | 0.00% |
| Notary, Seal: 2 Moon, Brass | 5 s | 1.60 | 64% | 64% | 20% | 0% | 17% | 7.4% | 0.46% |
| Bellringer, Carillon: 3 Brass, Clockwork | 6 s | 2.13 | 57% | 57% | 66% | 0% | 42% | 7.4% | 0.46% |
| Stoker, Firebox: 2 Witchbone, Cog | 5 s | 2.90 | 55% | 55% | 20% | 0% | 63% | 5.6% | 0.00% |
| Affineur, Cellar: 2 Copper, Poppet | 5 s | 1.73 | 31% | 58% | 44% | 20% Poppet | 17% | 2.8% | 0.00% |
| Scrap Shepherd, Flock: 3 Cog, Copper | 6 s | 1.87 | 57% | 57% | 57% | 0% | 42% | 0.0% | 0.00% |
| Underwriter, Ledger: 2 Bent Coin, Moon | 5 s | 2.50 | 33% | 33% | 0% | 0% | 75% | 0.0% | 0.00% |
| Half-Drowned, Undertow: 2 Witchbone, Bent Coin | 5 s | 3.50 | 44% | 44% | 0% | 0% | 78% | 5.6% | 0.00% |

Reading the table: the Stoker, Underwriter and Half-Drowned roll the most Blanks, and pay for it with the most Force (the Underwriter's Blanks come back bigger through Interest). The Kitchen Witch and Lockkeeper never wait on a Blank. Every class group rolls Motion and Ward on a third or more of its rolls, and all but the Kitchen Witch, Underwriter and Half-Drowned roll Spring; those three get Spring from the starter bag. Three classes carry one rare die each, so about one roll in five or six adds a Hook, Fork or Poppet to a card. The Scrap Shepherd and Underwriter never weld; their reward is an even spread of symbols and Interest instead.
