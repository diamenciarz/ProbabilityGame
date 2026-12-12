# Core rules

This document is the source of truth for the combat loop and its numbers. Elements and their statuses are in [elements.md](elements.md). Classes are in [../classes/overview.md](../classes/overview.md).

## 1. The board

- Fights take place on a hex map of pointy-top hexes, 128 px wide, using axial coordinates (q, r). A "line" is any of the six hex directions; "rotate 60°" turns a line one hex side.
- Arena size depends on player count (see section 11): about 70, 95 or 120 walkable hexes.
- Hex types:
  - **Street:** walkable.
  - **Canal:** water. Heroes cannot enter by moving. Monsters of the Canal-born family swim through it freely.
  - **Wellspring:** a canal hex where monsters surface. It bubbles one Bell before a monster emerges.
  - **Wall / building:** blocks movement and lines. Buildings have HP and are objectives.
- One unit per hex. Units are heroes, monsters, summons and objects (lamps, wheels, gates).

## 2. Time

| Term | Value |
|---|---|
| Simulation tick | 1/30 s (30 ticks per second). The host runs the simulation. |
| Design grain | Every duration and cooldown is a multiple of 0.5 s (15 ticks). |
| **Bell** | Every **4.0 s**. Monsters and summons act only on the Bell. |
| Half-Bell | 2.0 s after each Bell. Only Snap intents resolve here. |
| Durations | Statuses and passives last a whole number of Bells. A duration of N Bells ends during the Nth Bell after it started (step 5 below). |

Heroes act at any moment. A hero's action resolves on the next tick (at most 1/30 s later). If two heroes act on the same tick, the host resolves them in the order it received them. Hero actions arriving on a Bell tick resolve **before** the Bell.

### 2.1 Pause

- The host can pause the game at any time. In solo play the player is the host.
- While paused, **everything freezes**: the Bell timer, every cooldown, every telegraph, every Tray face's lifetime, status durations, revive channels and bleed-out timers.
- Every player sees a "Paused by <host name>" banner. Players can still inspect: read telegraphs, cards and Trays, and place pings. No action can be taken or queued.
- Any player can send a pause request, which the host sees as a prompt.
- When the host resumes, a 1.0 s countdown shows to everyone, then the clock restarts exactly where it stopped.
- Paused time does not count towards fight length, DPS or any other measured rate.
- The Steady Clock easing (80% speed) is the alternative for players who want more time without stopping.

### 2.2 The Bell sequence

On every Bell, in this order:

1. Hero actions queued on this tick resolve.
2. **Summon intents** that are due resolve, oldest first, then by order number.
3. **Monster intents** that are due resolve, oldest first, then by order number.
4. Ward is removed from every unit.
5. Statuses tick: durations count down, Proving grows, Pressure and Corroded decay (see elements).
6. **Surfacing:** a monster emerges from each bubbling Wellspring. If the hex is occupied, the occupant takes 2 damage and the monster emerges on the nearest free canal or street hex.
7. **Monsters move**, then **declare** their next intents. Summons declare too.
8. Wellsprings chosen for the next Bell start bubbling.

Monsters never move between Bells except when pushed or pulled. Everything a monster will do is visible from step 7 until it resolves.

```mermaid
flowchart LR
  B[Bell rings] --> R[Due intents resolve]
  R --> S[Statuses tick]
  S --> M[Monsters move and declare]
  M --> W[4 s window: heroes roll and play]
  W --> B
```

## 3. Hero kit

Every hero has, at all times:

| Slot | Contents | Cooldown |
|---|---|---|
| **Step** | Move 1 hex. | 1.5 s |
| **Class dice group** | 2 to 4 dice fixed by class. | 4 to 6 s (by class) |
| **Satchel dice group** | Swappable loot dice. Starting Satchel: 2 Cog d4. | 4 s for the starter |
| **Arts** card group | 3 hand slots drawn from the Arts deck: active cards. | Set by the card played: 2.5 to 6 s |
| **Rites** card group | 3 hand slots drawn from the Rites deck: passives, each with a duration. | Set by the card played: 6 to 12 s |
| **Calls** card group | 3 hand slots drawn from the Calls deck: summons and combos. | Set by the card played: 6 to 16 s |
| **Tray** | Up to 6 rolled faces. | Each face lasts 8 s |

That is six independent clocks per hero (Step, 2 dice groups, 3 card groups) plus the Tray.

**Cooldown rule:** using anything in a group puts the **whole group** on cooldown. For card groups the length is the cooldown printed on the card you played, so a cheap card brings the group back fast and a big card locks it longer. Cooldowns start counting on the tick the action resolves. A group that is ready simply waits; it does not store extra charges.

**Cards in hand:** each card group holds 3 cards, drawn automatically from that group's own deck, except for class keepsakes that never leave the hand. See section 5.2.

## 4. Dice

### 4.1 Face categories

| Face | Symbol | What it does |
|---|---|---|
| **Pips** (a number) | 1 to 6 | Fills [P] sockets; adds its value. |
| **Essence** | element icon | Fills [E] sockets; applies that element (see elements.md). The element is fixed by the die's attunement. |
| **Motion** | arrow | Fills [M] sockets, **or tap it to Step 1 hex instantly** without using the Step cooldown. |
| **Ward** | shield | Fills [W] sockets, **or tap it to gain 2 Ward.** |
| **Star** | star | Wild. Becomes any face you choose: Pips 4, any Essence, Motion or Ward. |
| **Blank** | none | Nothing. Discarded on landing. |
| **Crack** | crack | Resolves immediately when rolled: **Backlash**, you take 1 damage and this dice group's cooldown grows by 1 s. Then it is discarded. Some classes change this. |

### 4.2 Die types

A die with an Essence face is attuned to one element, written as e.g. "Copper d8 (Brine)".

| Die | Faces | Avg pips per roll | P(Essence) | P(Star) | P(Crack) | Identity |
|---|---|---|---|---|---|---|
| Cog d4 | 1, 2, Motion, Ward | 0.75 | 0% | 0% | 0% | Safe, reactive |
| Brass d6 | 1, 2, 3, X, Ward, Blank | 1.00 | 16.7% | 0% | 0% | Safe, light element |
| Copper d8 | 1, 2, 3, 4, X, X, Motion, Crack | 1.25 | 25.0% | 0% | 12.5% | Workhorse |
| Witchbone d10 | 2, 3, 4, 5, 6, X, X, Star, Crack, Crack | 2.00 | 20.0% | 10.0% | 20.0% | High pips, risky |
| Moon d12 | 1, 2, 3, 4, 5, 6, X, X, X, X, Star, Crack | 1.75 | 33.3% | 8.3% | 8.3% | Essence-rich |
| Bent Coin d2 | Star, Crack | 0 | 0% | 50.0% | 50.0% | Pure gamble |

### 4.3 Dice groups

A dice group is rolled as one action and puts all its faces in the Tray. Rule of thumb for cooldown: 2 dice 4 s, 3 dice 5 s, 4 dice 6 s. A Bent Coin does not add to the cooldown.

**Doubles:** if one roll shows two identical faces that are either the same Essence or the same Pips value of 3 or more, gain 1 bonus Star. **Jackpot:** three identical such faces: gain 2 Stars and the dice group's cooldown resets at once.

Reference figures for every class group are in [../classes/overview.md](../classes/overview.md#dice-group-figures). Across the ten class groups: 1.75 to 5.25 expected pips per roll, 25 to 70% chance of at least one Essence, Doubles 0 to 16%, Jackpot under 0.5%.

### 4.4 The Tray

- Holds up to **6 faces**. If a roll would overflow it, the oldest faces are discarded.
- Each face lasts **8 s** (two Bells), shown as a ring that drains.
- Faces are spent by filling sockets on cards, or by tapping (Motion, Ward, Star).
- Faces never move between heroes unless a card says so (Gift).

## 5. Cards

### 5.1 Card groups

| Group | Kind | Typical cooldown | Notes |
|---|---|---|---|
| **Arts** | Active: attacks, moves, spells | 2.5 to 6 s | Resolves instantly. |
| **Rites** | Passive with a duration | 6 to 12 s | Lasts 1 to 4 Bells. A hero has at most 2 Rites running; playing a third ends the oldest. Replaying a running Rite refreshes it. |
| **Calls** | Summons and combos | 6 to 16 s | Summons have HP and a duration in Bells. Combos need specific faces or board states. |

### 5.2 Decks, hands and automatic draws

Each hero's deck is split into three **group decks**: Arts, Rites and Calls. Each group deck has its own draw pile, discard pile and hand.

- **Hand:** each group has **3 hand slots**.
- **Keepsakes:** some classes have 1 or 2 keepsake cards (listed per class in [the class overview](../classes/overview.md)). A keepsake sits permanently in one hand slot of its group: it never goes to the discard and is never drawn. Every other slot holds a drawn card.
- **Fight start:** each draw pile is shuffled and every non-keepsake slot is filled.
- **Playing a card:** the group goes on that card's cooldown as usual. A played drawn card goes to the group's discard and its slot stays empty.
- **Automatic refill:** **when the group comes off cooldown, its empty slot is filled from the top of its draw pile.** The new card appears at the same moment the group becomes usable.
- **Reshuffle:** when a draw pile is empty and a slot needs a card, the group's discard is shuffled to form a new draw pile.
- There is no discard, burn or mulligan choice in a fight. The only in-fight choice is **which card in hand to play, and when**.

**Why draws keep the clock trade-off:** a group only cycles cards when it is used. Over a 90 s fight, a 4 s group can play at most 23 cards and so draw at most 26 (3 at the start plus 1 per play, fewer with keepsakes). Waiting with a ready group holds the same hand and sees no new cards; playing early brings a new card the moment the cooldown ends, but leaves the group empty-handed against the next telegraph until then.

**Deck changes happen only between fights** (section 16.3): drafting 1 of 3 new cards or a Satchel die after each fight, and removing or upgrading a card at Workshops.

### 5.3 Sockets: dice modify cards

Cards list sockets. A socket marked **needs** must be filled or the card cannot be played. Other sockets are optional boosts.

| Socket | Filled by | Typical boost |
|---|---|---|
| [P] | Pips or Star | Adds the value to damage, distance or healing. Some cards check a threshold such as "pips 4+". |
| [E] | any Essence or Star | Applies that element's status. The same card behaves differently depending on which element you feed it. |
| [E:Brine] | that Essence or Star | Element-specific effect. |
| [M] | Motion or Star | +1 range, +1 push or +1 hex moved. |
| [W] | Ward or Star | You gain 2 Ward as you play. |
| [Any] | any face | Card-specific. |

When a card is aimed, the game auto-fills sockets from the Tray: highest Pips first, matching Essence first, and among equals the face nearest to expiring. The player can tap a socket to swap or empty it before releasing.

### 5.4 How the pieces feed each other

```mermaid
flowchart LR
  DG[Dice group] -->|roll| T[Tray faces]
  T -->|fill sockets| C[Cards]
  T -->|tap Motion / Ward / Star| H[Hero]
  C -->|Reroll, Flip, Set, Attune, Gift| T
  C -->|Hasten, Add die, Load| DG
  C -->|damage, push, status| U[Units]
  U -->|combos, Turnabout, Duet| T
  DG -->|Doubles, Jackpot| T
```

### 5.5 Card verbs on dice: cards modify dice

| Verb | Effect |
|---|---|
| Reroll | Reroll one face in a Tray using the die it came from. |
| Flip | Turn a face to its opposite: Pips v becomes (lowest + highest pip on that die − v); Crack becomes Star; Blank becomes Essence; Motion and Ward swap. |
| Set | Choose a face's value. |
| Attune | Change an Essence face to another element. |
| Hasten | Cut a group's remaining cooldown by the stated seconds. |
| Add die | Add a die to a group's next roll only. |
| Load | The next roll of a group rolls one chosen die twice and keeps the better. |
| Gift | Move a face from one Tray to another hero's Tray. |

## 6. Monsters and telegraphs

### 6.1 Intents

At step 7 of every Bell, each monster declares an **intent**: the hexes it will hit, the damage, any push, and when it resolves.

| Speed | Resolves | Who |
|---|---|---|
| Standard | Next Bell (4 s warning) | Most monsters |
| Slow | Two Bells later (8 s warning) | Heavy attacks; the monster declares nothing else meanwhile |
| Snap | Next half-Bell (2 s warning) | Elites and bosses only, at most once every 3 Bells each |

| Anchor | Shown as | Behaviour |
|---|---|---|
| **Aimed** | Orange hexes joined to the monster by a line | Shape is relative to the monster's hex and facing. If the monster is pushed or rotated, the attack moves with it. |
| **Marked** | Violet sigils on the ground | Fixed hexes. Moving the monster does not move the attack. |

Every intent shows: its hexes, damage number, push arrow if any, an **order number** badge, and a ring that fills as it approaches. In the last 1 s the hexes pulse and a rising tick plays. The HUD Bell dial always shows time to the next Bell.

### 6.2 Resolution

- An intent hits **whatever is in its hexes when it resolves**: heroes, summons, objects, buildings and other monsters alike. Monster-on-monster damage is full damage.
- If the monster is dead, the intent is cancelled. If the monster is Lulled, the intent is delayed one Bell (see elements).
- Intents resolve in order number. Killing or moving monster #1 before it acts can change what #2 hits.

### 6.3 Turnabout

Whenever a monster's intent damages another monster, every hero gains 1 Star (at most 2 Turnabout Stars per hero per Bell). The screen calls it out.

## 7. Friendly fire

- Hero cards hit **every unit** in their area, allies included, for full damage and full status. Exceptions: Milk heals allies instead of Lulling them; Cheese gives allies Rind instead of Curdling them.
- While aiming, hexes with allies in them are outlined red and show the damage the ally would take.
- Summon intents follow the same rules and are drawn in teal.
- The Gentle Fire easing halves friendly damage (section 12).

## 8. Movement, pushes and terrain

- **Push N:** move the target N hexes along the line away from the source. **Pull** moves it towards the source.
- **Bump:** if a pushed unit would enter a wall, object or occupied hex, it stops and both it and the blocker take 1 damage per hex of push remaining.
- **Into the canal:** a unit with max HP 6 or less that is not Canal-born **drowns** (dies). Other non-Canal-born units take 3 damage and climb out on the nearest free street hex. Heroes always climb out (3 damage). Canal-born units just swim.

## 9. Damage, health and protection

| Term | Rule |
|---|---|
| HP | Heroes have 16 to 28 max HP by class (baseline 20). |
| Ward | Absorbs damage first. All Ward is removed at step 4 of every Bell, so Ward protects against the coming Bell only. No cap. |
| Rind | Absorbs damage after Ward. Persists across Bells. Max 8. Mostly from Cheese. |
| Healing | Cannot exceed max HP. Salted units cannot heal. |
| Damage | Always whole numbers. Bonuses add before protection is applied. |

### 9.1 Reference monsters

Used for tuning card numbers. Full roster lives in a later monster document.

| Monster | HP | Threat | Intent |
|---|---|---|---|
| Spawnling (Canal-born, small) | 5 | 1 | Aimed, 1 adjacent hex, 2 damage |
| Drowned Citizen | 9 | 2 | Aimed, line of 2, 3 damage |
| Lamprey (Canal-born) | 14 | 3 | Aimed, line of 3, 4 damage, push 1 |
| Choir Singer (Canal-born) | 10 | 3 | Marked, 3-hex cluster within 4, 3 damage |
| Bell-Jar Abbess (elite) | 24 | 6 | Slow marked 7-hex flower, 6 damage; Snap aimed adjacent 3 |

## 10. Downed, revive and defeat

- At 0 HP a hero is **Downed**: cannot act, Tray emptied, bleeds out after **3 Bells**.
- **Revive:** an adjacent ally channels for **2 s** (no group cooldown used, but moving, playing a card or taking damage interrupts). The hero returns at **6 HP**, cooldowns as they were.
- If bleed-out ends, the hero becomes a **Lantern Ghost** for the rest of the fight: they cannot be targeted, can still roll their Satchel group at double cooldown, and can Gift any of its faces to an ally. They return at 50% HP after the fight.
- **Solo only, Last Breath:** once per fight, at 0 HP the hero instead rises at 8 HP, all groups come off cooldown, and adjacent units are pushed 1.
- The fight is lost when every hero is Downed or a Ghost. The building it defended falls and the party may retry the fight.

## 11. Player-count scaling

Each fight has a **Threat budget** spent on monsters (reference threat values in 9.1). Base budget at 1 player, Fathom 0: **18 threat**, 40% present at the start, the rest surfacing over the first 10 Bells.

| Players | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Threat budget × (0.25 + 0.75N) | 1.0 | 1.75 | 2.5 | 3.25 | 4.0 | 4.75 |
| Elite and boss HP × (0.5 + 0.5N) | 1.0 | 1.5 | 2.0 | 2.5 | 3.0 | 3.5 |
| Active Wellsprings | 2 | 2 | 3 | 3 | 4 | 4 |
| Arena (walkable hexes) | 70 | 70 | 95 | 95 | 120 | 120 |
| Solo extras | HP × 1.25, Last Breath | | | | | |

Per-hero threat falls slightly as the party grows (1.0 to 0.79 of a solo hero's share) because larger parties also face more friendly fire and more crowded telegraphs. Encounter rule: no single hero should face more than 3 live intents at once at Fathom 0.

## 12. Player-chosen difficulty

### 12.1 Fathom (party level, 0 to 8)

Chosen by the party before each fight. The game suggests a Fathom from the party's average Renown (see [vision](../vision.md#progression)).

| Per Fathom | Effect |
|---|---|
| Every level | +10% threat budget, +10% monster HP, +15% rewards |
| At Fathom 2, 4, 6, 8 | +1 damage on every monster intent |

### 12.2 Omens (party, harder; each +20% rewards)

- **Quick Bells:** the Bell rings every 3.5 s.
- **Spring Tide:** one extra Wellspring.
- **Hungry Tide:** monsters that took no damage since the last Bell heal 2.
- **Bitter Cracks:** Backlash deals 2 damage.
- **Sealed Graves:** no Revive; Downed heroes become Lantern Ghosts at once.

### 12.3 Easings (party, gentler; each −20% rewards)

- **Gentle Fire:** hero cards deal half damage to allies and apply no harmful status to them.
- **Steady Clock:** the whole game runs at 80% speed (Bell every 5 s real time).
- **Long Tray:** faces last 12 s.
- **Second Wind:** Revive channel takes 1 s and restores 10 HP.

### 12.4 Burdens and Boons (one player, personal)

Lets mixed-skill groups play together. Each affects only that player and that player's reward share.

- **Heavy Hands** (burden, +25%): your cooldowns are 15% longer.
- **Bad Luck** (burden, +25%): your Blanks are Cracks.
- **Glass** (burden, +25%): your max HP is 30% lower.
- **Light Load** (boon, −25%): your cooldowns are 15% shorter.
- **Thick Skin** (boon, −25%): your max HP is 30% higher.

## 13. Co-op bonuses

- **Duet:** when two different heroes' cards hit the same monster within 1.0 s of each other, the second hit deals +2 damage.
- **Combos:** when an element hits a unit carrying a matching status, a named combo fires (see elements.md).
- **Turnabout:** section 6.3.

## 14. Act now or wait: the clock economy

Every group trades **reaction** against **throughput**.

**Waiting costs throughput.** A ready group that sits idle for I seconds loses I / C uses, where C is its cooldown. Over a 90 s fight a 4 s Arts group can be used at most 23 times; every second spent holding it costs a quarter of a use.

**Acting early costs reaction.** Telegraphs are declared on the Bell and resolve on the next one. If you use a group t seconds after a Bell, it is ready again at t + C. To answer the telegraphs declared on the next Bell, a hero needs about 1 s to aim, so the group must be ready by 7 s after the current Bell.

| Cooldown C | Latest use after a Bell that still answers the next Bell's telegraphs |
|---|---|
| 2.5 to 3 s | Any time in the window |
| 4 s | Within 3.0 s |
| 5 s | Within 2.0 s |
| 6 s | Within 1.0 s |
| 8 s | Cannot cover the next Bell; covers the one after if used within 3.0 s |
| 12 s | Covers every third Bell at best |

**The Tray adds a second clock:** faces last 8 s, so a roll made early in a window feeds this window and the next, while a roll made late is still useful but overlaps the group's next roll. With a 5 s dice group, a hero who rolls immediately every time has about 1.6 rolls' worth of faces alive at once, which is what lets the Kitchen Witch's three-ingredient recipe come together about 37% of the time across two rolls (7% on a single roll).

**Measured in telemetry:**

- **Uptime:** share of fight time each group spends on cooldown. Target 70 to 85% for skilled players.
- **Coverage:** share of intents aimed at a hero where that hero had a ready answer (a ready Arts card, Step, Motion or Ward face). Target 80%+ at Fathom 0.
- **Expired faces:** faces lost to expiry or overflow. Target under 20% of faces rolled.

## 15. Worked examples

### Example A: solo Lockkeeper, act now

Bell 0 (t = 0.0). Two intents: Lamprey #1 aimed line of 3 through the Lockkeeper's hex (4 damage); Spawnling #2 adjacent to the west (2 damage). The canal is two hexes west.

- t = 0.3: roll Sluice (5 s, ready at 5.3). Faces: 3, Brine, Motion.
- t = 0.8: play **Open the Sluice** west (Arts, 4 s, ready at 4.8) with the Motion face in its [M] socket, so the push is 2. The Spawnling is shoved into the canal and drowns. The Lockkeeper keeps the Brine face for later.
- t = 1.2: use **Step** (ready at 2.7) to leave the Lamprey's line, which comes from the north-east.
- Bell 1 (t = 4.0): the Lamprey hits an empty line. New intents appear. Arts is ready at 4.8 and dice at 5.3, both inside the new window. Had the Lockkeeper waited until t = 3.5 to push, Arts would be back only at 7.5, too late to answer Bell 1's telegraphs.

### Example B: two players, Notary and Affineur, Turnabout

Bell 3 (t = 12.0). Lamprey #1 aims a line of 3 at the Affineur. A Choir Singer stands one hex beside that line.

- t = 12.4: Notary plays **Amend the Clause** (needs [E:Ink]) and rotates the Lamprey's aim 60° onto the Singer.
- Bell 4 (t = 16.0): Lamprey #1 hits the Singer for 4, pushing it 1. **Turnabout**: both heroes gain a Star. The Singer's own marked intent (#2) still resolves where it was drawn: the Affineur had already stepped clear.
- t = 16.5: Affineur plays **Bowl** with the Star as Pips 4: the wheel rolls 3 hexes into the Lamprey for 3 + 3 + 4 = 10 damage and Curdles it.
- t = 16.9: Notary plays **Quill Flick** (Arts, 2.5 s, 2 damage at range 3) on the same Lamprey 0.4 s later: **Duet**, +2. The Lamprey (14 HP) falls.

### Example C: three players, the Stoker's valve and the cost of waiting

Bell 7 (t = 28.0). The Stoker's Boiler is at 7. Two Drowned Citizens and the Kitchen Witch are adjacent to the Stoker. Both Citizens' intents target the Kitchen Witch for 3 each.

- Option 1, act now: at t = 28.3 the Stoker plays **Blow the Valve** (Calls, 8 s): 7 damage to every adjacent unit. The Citizen already on 6 HP dies; the other (9 HP) survives on 2 and its intent stays. The Kitchen Witch takes 7, of which 3 is absorbed by Rind.
- Option 2, wait: the Kitchen Witch taps a Motion face at t = 28.6 and steps away. The Stoker fires at t = 29.0. The Citizens take the same 7 each, the Witch takes nothing. Waiting cost 0.7 s of an 8 s cooldown, under a tenth of a use, and saved 4 HP of friendly fire.
- The right call depends on whether the Witch has a Motion face; the Tray shows that to the whole party.

## 16. Starting numbers

Every tunable value in one place, as explicit starting points for Monte Carlo simulation and first playtests. Times are in seconds unless marked "Bells" (1 Bell = 4.0 s). Where another document states the same rule, the value here is the one the simulation reads.

### 16.1 Time and telegraphs

| Parameter | Value |
|---|---|
| Simulation rate | 30 ticks per second |
| Bell interval | 4.0 s |
| Half-Bell (Snap resolution) | 2.0 s after each Bell |
| Telegraph delay, Standard | 4.0 s (resolves next Bell) |
| Telegraph delay, Slow | 8.0 s (resolves two Bells later) |
| Telegraph delay, Snap | 2.0 s (resolves next half-Bell) |
| Snap limit | 1 per elite or boss per 3 Bells |
| Telegraph pulse warning | final 1.0 s |
| Bot aim time (for coverage maths) | 1.0 s |
| Step cooldown / distance | 1.5 s / 1 hex |

### 16.2 Dice

**Faces per die type** (X = the die's attuned element):

| Die | Faces |
|---|---|
| Cog d4 | 1, 2, Motion, Ward |
| Brass d6 | 1, 2, 3, X, Ward, Blank |
| Copper d8 | 1, 2, 3, 4, X, X, Motion, Crack |
| Witchbone d10 | 2, 3, 4, 5, 6, X, X, Star, Crack, Crack |
| Moon d12 | 1, 2, 3, 4, 5, 6, X, X, X, X, Star, Crack |
| Bent Coin d2 | Star, Crack |

**Dice group cooldowns:**

| Group | Dice | Cooldown |
|---|---|---|
| Satchel (every hero, starter) | 2 Cog d4 | 4.0 s |
| Kitchen Witch, Pantry | Moon d12 (Milk), Moon d12 (Cheese), Moon d12 (Ferment) | 5.0 s |
| Lamplighter, Wick | 2 Brass d6 (Gaslight), Copper d8 (Steam) | 5.0 s |
| Lockkeeper, Sluice | Copper d8 (Brine), Copper d8 (Rust), Cog d4 | 5.0 s |
| Notary, Seal | 2 Moon d12 (Ink), Brass d6 (Brine) | 5.0 s |
| Bellringer, Carillon | 2 Brass d6 (Milk), Brass d6 (Gaslight), Cog d4 | 6.0 s |
| Stoker, Firebox | 2 Witchbone d10 (Steam), Cog d4 | 5.0 s |
| Affineur, Cellar | 2 Copper d8 (Cheese), Brass d6 (Brine) | 5.0 s |
| Scrap Shepherd, Flock | 3 Cog d4, Copper d8 (Rust) | 6.0 s |
| Underwriter, Ledger | 2 Bent Coin, Moon d12 (Ink) | 5.0 s |
| Half-Drowned, Undertow | Witchbone d10 (Ink), Witchbone d10 (Ferment), Bent Coin | 5.0 s |

**Face and Tray values:**

| Parameter | Value |
|---|---|
| Tray size | 6 faces (Kitchen Witch 8) |
| Face lifetime | 8.0 s |
| Overflow | oldest face discarded |
| Star used as Pips | 4 |
| Ward face tapped | +2 Ward |
| Motion face tapped | Step 1 hex, no cooldown |
| Crack Backlash | 1 damage to the roller, +1.0 s on that dice group's current cooldown |
| Doubles (2 matching Essences, or 2 matching Pips of 3+) | +1 Star |
| Jackpot (3 matching) | +2 Stars, dice group cooldown reset to 0 |
| Socket auto-fill priority | Needs sockets first; highest Pips; matching Essence; nearest to expiry |

### 16.3 Card groups

| Group | Hand slots | Cooldown range | Other limits |
|---|---|---|---|
| Arts | 3 | 2.5 to 6.0 s | Resolves instantly |
| Rites | 3 | 6.0 to 12.0 s | Max 2 Rites running per hero; durations 1 to 4 Bells |
| Calls | 3 | 6.0 to 16.0 s | Summon caps per card (below) |

**Decks, draws and deck building:**

| Parameter | Value |
|---|---|
| Hand slots per group | 3, including any keepsakes |
| Keepsakes | 0 to 2 per class (see class overview); each fills one slot permanently |
| Starting draw pile per group | 6 cards (keepsakes not counted) |
| Draw pile size limits per group | min 4, max 10 (keepsakes not counted) |
| Refill | 1 card into the empty slot when the group comes off cooldown |
| Fight start | shuffle each pile; fill every non-keepsake slot |
| Reshuffle | discard shuffled into a new pile when a draw is needed and the pile is empty |
| In-fight deck choices | none |
| Maximum plays per group in a 90 s fight (4 s cooldown) | 23 |
| Draft after each fight | choose 1 of 3 cards from the hero's unlocked pool (it joins its own group's deck), or 1 of 2 Satchel dice to swap into the Satchel group, or skip |
| Draft offer | 3 cards, each from a random group, never a duplicate of a keepsake |
| Workshop | after fights 2 and 4 of each night (every 3rd wave in endless): remove 1 card **or** upgrade 1 card |
| Upgrade | the card's listed upgrade, else one of: +1 base damage, −0.5 s cooldown, +1 Bell duration, +1 range |
| New night | decks reset to the class starter decks; permanent unlocks stay |
| Simulation play rule | when a group is ready, bots play the best card in hand for the current telegraphs; if none helps, they hold for up to 2.0 s, then play the highest-value card |

**Starter decks for simulation:** each group's starting draw pile is 6 cards. If the class's signature card for that group is a keepsake, it sits in hand and the pile is 2 × the basic placeholder + 2 × each advanced placeholder. Otherwise the pile is 2 × the signature card + 2 × the basic placeholder + 1 × each advanced placeholder.

**Damage budget for new cards:** a single-target Arts card deals about **0.8 base damage per second of cooldown** before sockets (a 4 s card deals about 3). An area card deals about half that per unit hit. A [P] socket adds the face's value; expect +2.5 on average when the socket is filled.

### 16.4 Signature card values

Range is in hexes. "Adj" means adjacent. Durations are in Bells.

| Class | Card | Group | Cooldown | Range / area | Base effect | Sockets |
|---|---|---|---|---|---|---|
| Kitchen Witch | Ladle Lob | Arts | 3.0 | 1 unit, range 3 | 2 damage (0 to allies) | [E] ×2: apply each; a combo pair fires the combo |
| Kitchen Witch | Simmer | Rites | 10.0 | Cauldron on adj hex, 6 HP, 3 Bells | Each Bell: adj allies heal 2 and gain 1 Essence face | needs [E]: sets the element |
| Kitchen Witch | Three-Course Supper | Calls | 12.0 | Radius 2 | Allies heal 4, Rind +3; monsters Curdled, Proving +2 | needs [E:Milk], [E:Cheese], [E:Ferment] |
| Lamplighter | Light a Lamp | Calls | 10.0 | Empty hex, range 3; lamp 4 HP, 6 Bells, max 3 | Each Bell: adj monsters Exposed | [E:Gaslight]: lamp 8 HP |
| Lamplighter | Arc the Wick | Arts | 4.0 | Line you–lamp or lamp–lamp, max 6 hexes | 2 damage to every unit on the line | [P]: + value; [E:Gaslight]: Exposed |
| Lamplighter | Pilot Flame | Rites | 8.0 | All lamps, 2 Bells | Lamp radius 2; +1 Pressure per Bell to monsters in radius | [E:Steam]: +1 Bell |
| Lockkeeper | Open the Sluice | Arts | 4.0 | Line of 4 from you | Push every unit 1 along the line | [M]: +1 push each; [E:Brine]: Salted |
| Lockkeeper | High Water | Rites | 10.0 | 3 connected street hexes beside canal, 3 Bells | Hexes become canal; occupants treated as pushed in | [P] 4+: 5 hexes |
| Lockkeeper | Rusted Lock Gate | Calls | 12.0 | 2 adj hexes; 10 HP, 4 Bells | Blocks; units bumped into it +1 Bump damage, Corroded 1 | [E:Rust]: Corroded 2 |
| Notary | Quill Flick | Arts | 2.5 | 1 unit, range 3 | 2 damage | [E]: apply |
| Notary | Amend the Clause | Arts | 5.0 | 1 monster, range 4 | Blotted, rotation 60° either way | needs [E:Ink]; [P] 4+: up to 120° |
| Notary | Binding Contract | Rites | 12.0 | 2 monsters, range 4, 2 Bells | Damage to one is dealt to the other (no chains) | needs [Any]; [E:Brine]: both Salted |
| Notary | Countersigned | Calls | 10.0 | Any 2 intents | Swap order numbers, or swap hexes of 2 marked intents | needs [E:Ink], [P] |
| Bellringer | Toll | Arts | 5.0 | Radius 2 | 1 damage to every monster | [E:Milk]: Lulled; [P] 4+: radius 3 |
| Bellringer | Change-Ringing | Rites | 12.0 | Allies within 3 and self, 2 Bells | Cooldowns tick 1.25× as fast | [E:Gaslight]: next Bell, monsters adj to allies Exposed |
| Bellringer | Early Bell | Calls | 16.0 | Global | Next Bell rings 1.5 s from now | needs [Any] ×2 |
| Stoker | Shovel | Arts | 3.0 | 1 adj unit | 3 damage, push 1 | [P]: + value; [E:Steam]: Pressure +2 |
| Stoker | Banked Coals | Rites | 10.0 | Self, 3 Bells | −1 damage per hit taken; +1 extra Boiler per hit | [E:Rust]: attacker Corroded 1 |
| Stoker | Blow the Valve | Calls | 8.0 | All adj units | Damage = Boiler, push 1, Boiler to 0 | needs Boiler 4+; [E:Steam]: Pressure +2 to all hit |
| Affineur | Roll Out a Wheel | Calls | 8.0 | Adj hex; wheel 8 HP, max 2, permanent | Blocks movement and lines | [E:Cheese]: 12 HP |
| Affineur | Bowl | Arts | 4.0 | Adj wheel rolls up to 6 hexes | Struck unit: 3 + hexes travelled damage, Curdled | [P]: + value |
| Affineur | Aged Rind | Rites | 12.0 | 1 ally or self, range 3, 4 Bells | Rind +4, then +1 per Bell (max 8) | [E:Brine]: cleanse all statuses |
| Scrap Shepherd | Wind a Lamb | Calls | 6.0 | Adj hex; lamb 3 HP, 8 Bells, max 5 | Each Bell: move 1 toward nearest monster, nibble 1 damage + Corroded 1 | [E:Steam]: bursts on death, 2 damage to adj |
| Scrap Shepherd | Whistle | Arts | 3.0 | All your lambs | Move up to 2 hexes in one chosen direction | [M]: +1 hex each |
| Scrap Shepherd | Flocking | Rites | 10.0 | All lambs, 3 Bells | Lambs with 2+ adj lambs: no Bump damage, nibble 2 | [E:Rust]: nibble Corroded 2 |
| Underwriter | Adjust the Odds | Arts | 3.0 | Own or ally Tray, range 4 | Flip, Reroll or Gift 1 face | [P] 3+: 2 faces |
| Underwriter | Policy | Rites | 10.0 | 1 ally, range 4, 3 Bells | Once per Bell when hit: ally +1 Star, you +1 Ink face | [E:Ink]: +1 Bell |
| Underwriter | Double or Nothing | Calls | 12.0 | 1 hero, range 4 | 50%: Pips faces ×2 (max 6); 50%: Pips faces halved (round down) | [Star]: toss twice, keep better (75%) |
| Half-Drowned | Grasp of the Deep | Arts | 4.0 | 1 unit in line, range 3 | Pull to adj hex, 3 damage | [P]: + value; [E:Ink]: Blotted |
| Half-Drowned | Let It In | Rites | 10.0 | Self, 2 Bells | +2 Corruption; hits apply Proving 1; heal 1 per Proving death within 2 | none |
| Half-Drowned | Spore Bloom | Calls | 10.0 | Radius 2 | Every monster bursts its Proving (survives, Proving removed) | needs [E:Ferment]; [Crack]: radius 3 |

**Class trait values:**

| Class | Trait value |
|---|---|
| Kitchen Witch | Tray 8 |
| Lamplighter | Lamps Expose adj monsters every Bell |
| Lockkeeper | Canal push damage 0 to self; may stand in canal |
| Notary | Sees planned intents within 3 hexes |
| Bellringer | Satchel cooldown −1.0 s at every Bell |
| Stoker | Boiler 0–10: +1 per damage taken, +2 per Crack (no Backlash). At 10: 6 damage to all adj, 3 to self, reset |
| Affineur | Immune to push and pull |
| Scrap Shepherd | Lamb cap 5; lamb death gives 1 Motion face |
| Underwriter | Cracks: no Backlash, stay in Tray |
| Half-Drowned | Corruption 0–10: +1 per Crack (no Backlash, Crack stays); +1 Arts damage per 2 Corruption; at 10: aimed intent next Bell, 3 hexes, 6 damage, then reset |

**Simulation placeholder cards.** Until each class has a full card pool, starter decks (section 16.3) are filled with these:

| Placeholder | Group | Kind | Cooldown | Effect |
|---|---|---|---|---|
| Jab | Arts | basic | 3.0 | 2 damage, range 2; [P]: + value |
| Brace | Rites | basic | 8.0 | 2 Bells: −1 damage per hit taken |
| Construct | Calls | basic | 10.0 | Summon, 6 HP, 3 Bells; each Bell 2 damage to 1 adj monster |
| Lunge | Arts | advanced | 3.0 | Step 1 hex, then 3 damage to an adj unit; [P]: + value |
| Heavy Swing | Arts | advanced | 5.0 | 5 damage to 1 adj unit, push 1; [P]: + value |
| Second Wind | Rites | advanced | 8.0 | 2 Bells: heal 1 at each Bell, −1 damage per hit taken |
| Keen Eye | Rites | advanced | 10.0 | 2 Bells: your hits deal +1 damage |
| Brass Hound | Calls | advanced | 10.0 | Summon, 8 HP, 3 Bells; each Bell move 2 and 3 damage to 1 adj monster |
| Flash Powder | Calls | advanced | 8.0 | Every monster within 2 hexes: 1 damage and Exposed |

### 16.5 Statuses and combat values

| Parameter | Value |
|---|---|
| Hero max HP | by class (overview); baseline 20 |
| Ward | removed every Bell; no cap |
| Rind | persists; max 8 |
| Salted | 2 Bells; Canal-born take +1 per hit; no healing |
| Curdled | 1 Bell |
| Cheese on ally | Rind +2 |
| Lulled | delays each live intent 1 Bell, once per intent |
| Milk on ally | heal 2 |
| Pressure | Vent at 4 stacks: 4 damage, push adj 1; −1 stack per Bell |
| Blotted | rotate aimed intent 60° |
| Corroded | +1 damage taken per stack; max 3; −1 stack per Bell |
| Exposed | next hit +3; lasts 2 Bells |
| Proving | +1 per Bell; max 6; burst on death = stacks to each adj unit |
| Push into wall or unit (Bump) | 1 damage to both per hex of push remaining |
| Push into canal | drowns non-Canal-born with max HP 6 or less; others 3 damage |
| Surfacing onto an occupied hex | 2 damage to the occupant |
| Duet | 2 hits on one monster within 1.0 s by different heroes: +2 damage |
| Turnabout | +1 Star per hero, max 2 per hero per Bell |
| Downed bleed-out | 3 Bells |
| Revive | 2.0 s channel; returns at 6 HP |
| Lantern Ghost | Satchel at 2× cooldown; can Gift faces |
| Last Breath (solo) | once per fight; 8 HP, all groups ready, push adj 1 |

### 16.6 Enemy tiers

Three sample tiers for simulation. Move is hexes per Bell, taken at step 7 before declaring. Canal-born units can move through canal hexes.

| Tier | Monster | HP | Threat | Move | Intent | Damage | Speed |
|---|---|---|---|---|---|---|---|
| 1, fodder | Spawnling (Canal-born) | 5 | 1 | 2 | Aimed, 1 adj hex | 2 | Standard |
| 2, soldier | Lamprey (Canal-born) | 14 | 3 | 2 | Aimed, line of 3, push 1 | 4 | Standard |
| 3, elite | Bell-Jar Abbess | 24 | 6 | 1 | Slow: marked 7-hex flower within 4 / Snap: aimed adj hex | 6 / 3 | Slow + Snap |

Also used: Drowned Citizen (9 HP, threat 2, move 1, aimed line of 2, 3 damage) and Choir Singer (Canal-born, 10 HP, threat 3, move 1, marked 3-hex cluster within 4, 3 damage).

**Simulation targeting:** each monster moves towards and targets the hero it can hit with the lowest current HP; if it can hit none, it moves towards the nearest hero. Marked intents pick the placement covering the most heroes, ties broken towards buildings. Elites use Snap when a hero is adjacent and Snap is available.

**Standard simulation encounter** (18 threat, 1 player): 8 Spawnlings, 2 Drowned Citizens, 1 Lamprey, 1 Choir Singer, 82 HP in total. From 3 players up, one Bell-Jar Abbess replaces 6 threat of the mix. 40% of the threat is present at Bell 0; the rest surfaces evenly over Bells 1 to 10.

### 16.7 Scaling and difficulty

| Parameter | Value |
|---|---|
| Base threat budget | 18 (1 player, Fathom 0) |
| Threat budget multiplier, N players | 0.25 + 0.75 × N |
| Elite and boss HP multiplier | 0.5 + 0.5 × N |
| Regular monster HP | not scaled by player count |
| Wellsprings | 2 (1–2 players), 3 (3–4), 4 (5–6) |
| Solo hero HP | × 1.25 |
| Fathom F (0–8) | threat × (1 + 0.10F), monster HP × (1 + 0.10F), rewards × (1 + 0.15F) |
| Fathom damage step | +1 damage on every monster intent at F = 2, 4, 6, 8 |
| Omen: Quick Bells | Bell 3.5 s; rewards +20% |
| Omen: Spring Tide | +1 Wellspring; rewards +20% |
| Omen: Hungry Tide | undamaged monsters heal 2 per Bell; rewards +20% |
| Omen: Bitter Cracks | Backlash 2 damage; rewards +20% |
| Omen: Sealed Graves | no Revive; rewards +20% |
| Easing: Gentle Fire | friendly damage × 0.5, no harmful ally statuses; rewards −20% |
| Easing: Steady Clock | game speed × 0.8; rewards −20% |
| Easing: Long Tray | face lifetime 12.0 s; rewards −20% |
| Easing: Second Wind | Revive 1.0 s, returns at 10 HP; rewards −20% |
| Burden: Heavy Hands / Bad Luck / Glass | cooldowns × 1.15 / Blanks become Cracks / max HP × 0.7; personal rewards +25% |
| Boon: Light Load / Thick Skin | cooldowns × 0.85 / max HP × 1.3; personal rewards −25% |

Worked budget at 4 players, Fathom 0: 18 × 3.25 = 58.5, rounded to 58 threat; with one Abbess at 24 × 2.5 = 60 HP, the encounter totals about 300 HP.

### 16.8 Damage-per-second goals

**What counts:** HP removed from monsters per second of fight, credited to the hero who caused it. That includes summons, status damage, combo damage, drownings (the victim's remaining HP), and monster-on-monster hits caused by a redirect (Blot, Countersigned, Binding Contract, pushes). **Support** is extra damage or healing the class enables in others: Exposed and Corroded bonuses, extra uses from Change-Ringing, Stars and faces handed over, and healing.

Bot assumptions: 1.0 s aim time, Fathom 0, no Omens or Easings, standard encounter. A class passes if its simulated mean lands within ±15% of the goal.

| Class | Solo DPS | 4-player DPS (own) | 4-player support goal |
|---|---|---|---|
| Kitchen Witch | 0.9 | 0.6 | 0.6 healing per second to the party |
| Lamplighter | 1.3 | 1.2 | 0.3 DPS from Exposed |
| Lockkeeper | 1.2 | 1.0 | none |
| Notary of the Deep | 1.0 | 0.9 | none (redirected hits count as own) |
| Bellringer | 0.9 | 0.6 | 0.6 DPS from faster ally cooldowns |
| Stoker | 1.6 | 1.4 | none |
| Affineur | 1.3 | 1.0 | 0.4 damage per second absorbed by Rind on allies |
| Scrap Shepherd | 1.4 | 1.1 | 0.3 DPS from Corroded |
| Underwriter | 0.8 | 0.5 | 0.6 DPS from Stars and faces given |
| The Half-Drowned | 1.7 | 1.5 | none |

**Checks these goals imply:**

- Solo: 82 HP at 0.8 to 1.7 DPS clears in 48 to 103 s. The two strongest solo classes (Stoker, Half-Drowned) sit just under the 60 s floor of the target; that is accepted because both take the most damage. A solo class above 1.7 DPS is too strong for the base encounter.
- 4 players: the mean own DPS across all ten classes is 0.98, so an average party removes about 3.9 HP per second, plus about 0.3 from support, and clears 300 HP in about 72 s. Target clear time is 70 to 95 s.
- Damage taken (sanity check, not a goal): a solo hero at Fathom 0 should take under 25 HP over a fight, counting Ward and Rind absorption.
