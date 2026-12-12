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
| Simulation tick | 0.1 s (10 ticks per second). The host runs the simulation. |
| Design grain | Every duration and cooldown is a multiple of 0.5 s. |
| **Bell** | Every **4.0 s**. Monsters and summons act only on the Bell. |
| Half-Bell | 2.0 s after each Bell. Only Snap intents resolve here. |
| Durations | Statuses and passives last a whole number of Bells. A duration of N Bells ends during the Nth Bell after it started (step 5 below). |

Heroes act at any moment. A hero's action resolves on the next tick (at most 0.1 s later). If two heroes act on the same tick, the host resolves them in the order it received them. Hero actions arriving on a Bell tick resolve **before** the Bell.

### 2.1 The Bell sequence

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
| **Arts** card group | 3 active cards. | Set by the card played: 2.5 to 6 s |
| **Rites** card group | 3 passive cards, each with a duration. | Set by the card played: 6 to 12 s |
| **Calls** card group | 3 summon or combo cards. | Set by the card played: 6 to 16 s |
| **Tray** | Up to 6 rolled faces. | Each face lasts 8 s |

That is six independent clocks per hero (Step, 2 dice groups, 3 card groups) plus the Tray.

**Cooldown rule:** using anything in a group puts the **whole group** on cooldown. For card groups the length is the cooldown printed on the card you played, so a cheap card brings the group back fast and a big card locks it longer. Cooldowns start counting on the tick the action resolves. A group that is ready simply waits; it does not store extra charges.

**Loadout:** card groups are fixed during a fight. Before each fight a hero chooses which 3 cards from their unlocked class pool sit in each group (see [open questions](../open-questions.md), question 1).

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

### 5.2 Sockets: dice modify cards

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

### 5.3 How the pieces feed each other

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

### 5.4 Card verbs on dice: cards modify dice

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

Chosen by the party before each fight. The game suggests a Fathom from the party's progress.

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
