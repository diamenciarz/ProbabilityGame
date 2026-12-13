# Core rules

This document is the source of truth for the combat loop and its numbers. Dice, bags and the Tray are in [dice.md](dice.md). Elements and their statuses are in [elements.md](elements.md). Classes are in [../classes/overview.md](../classes/overview.md).

## 1. The board

- Fights take place on a hex map of pointy-top hexes, 128 px wide, using axial coordinates (q, r). A "line" is any of the six hex directions; "rotate 60°" turns a line one hex side.
- Arena size depends on player count (see section 11): about 70, 95 or 120 walkable hexes.
- Hex types:
  - **Street:** walkable.
  - **Canal:** water. Heroes cannot enter by moving. Monsters of the Canal-born family swim through it freely.
  - **Wellspring:** a canal hex where monsters surface. It bubbles one Bell before a monster emerges.
  - **Wall:** blocks movement and lines.
  - **Building:** blocks movement and lines. Each building hex has its own HP and is an objective (sections 6.2, 10 and 16.5).
- One unit per hex. Units are heroes, monsters, summons and objects (lamps, wheels, gates).
- **Projectiles** are not units. They sit on hexes and move across them, and hit the first unit in their way ([projectiles](projectiles.md)).

## 2. Time

| Term | Value |
|---|---|
| Simulation tick | 1/30 s (30 ticks per second). The host runs the simulation. |
| Design grain | Every duration and cooldown is a multiple of 0.5 s (15 ticks). |
| **Bell** | Every **4.0 s**. Monsters and summons act only on the Bell. |
| Half-Bell | 2.0 s after each Bell. Only Snap intents resolve here. |
| Projectile step | 1.0 s and 3.0 s after each Bell (0.25 and 0.75 of the Bell). Every projectile moves one hex ([projectiles](projectiles.md#2-timing-the-step)). |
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
5. Statuses tick: durations count down, Proving and Knell grow, Pressure and Corroded decay (see elements). Blooming monsters burst (Spore Bloom).
6. **Surfacing:** a monster emerges from each bubbling Wellspring. If the hex is occupied, the occupant takes 2 damage and the monster emerges on the nearest free canal or street hex.
7. **Monsters move**, then **declare** their next intents. Summons declare too.
8. Wellsprings chosen for the next Bell start bubbling.

Monsters never move between Bells except when pushed or pulled. Everything a monster will do is visible from step 7 until it resolves. Projectiles fired at step 3 move on their own steps between Bells, never on a Bell tick ([projectiles](projectiles.md)).

**Loud Bell.** The Bellringer's Early Bell makes the Bell it pulls forward a Loud Bell, with its own chime and a "LOUD BELL" call. At a Loud Bell every summon intent that resolves (step 2) deals +2 damage, and every status that grows at the Bell (Proving, Knell) grows twice (step 5).

```mermaid
flowchart LR
  B[Bell rings] --> R[Due intents resolve]
  R --> S[Statuses tick]
  S --> M[Monsters move and declare]
  M --> W[4 s window: heroes roll and play]
  W --> B
```

### 2.3 Off-sync Bells: the Gloam Bell

A boss can ring a Bell of its own beside the game Bell. Today only Old Gloam does: the **Gloam Bell** ([The First Night](../campaign/first-night.md#35-boss-old-gloam-the-sunken-bell) section 3.5). Each Gloam toll is an extra **monster turn**. The game Bell stays the only clock that hero-side effects follow, so the Gloam Bell changes when monsters act and nothing else.

Seconds in this section use the 4.0 s Bell (section 16.1). The schedule is stored in Bells (`ExtraBellData`, [data formats](../data-formats.md#enemies-summons-and-encounters)), so it scales with the Bell length and with game speed.

**Schedule**

- **Period:** 8/3 of a Bell (10.67 s).
- **First toll:** 0.5 Bell (2.0 s) after the boss's first game Bell, that is, the first game Bell after it surfaces. Toll *k* (from 0) rings at that Bell + (1/2 + 8k/3) Bells.
- The period is the same in every phase, and a phase break does not reset it. The Gloam Bell stops when the boss dies. Pause freezes it with every other clock.
- **Safety rule:** if a toll would land within 0.5 s of a game Bell (possible only if the Bell length changes mid-fight), it rings 0.5 s after that game Bell instead. Only that toll moves; later tolls keep the schedule.

**Why these numbers.** A toll's place inside its Bell is (1/2 + 8k/3) mod 1 = (1/2 + 2k/3) mod 1, which takes only three values:

| Toll in the cycle | Rings at | Place in its Bell | Nearest game Bell |
|---|---|---|---|
| 1st | Bell 0 + 0.5 | 2.0 s after a Bell (on the half-Bell) | 2.0 s |
| 2nd | Bell 3 + 1/6 | 0.67 s after a Bell | 0.67 s |
| 3rd | Bell 5 + 5/6 | 0.67 s before a Bell | 0.67 s |

- No toll ever lands on a game Bell (1/2 + 2k/3 is never a whole number), and the closest any toll comes is **1/6 Bell (0.67 s)**, for the whole fight.
- The pattern repeats every **3 tolls = 8 Bells (32 s)**, so it stays learnable: listen for "one on the half, then two that crowd a Bell".

**What a Gloam toll does.** It runs only the monster parts of the Bell sequence (section 2.2):

1. Hero actions queued on this tick resolve (as on any tick).
2. **Monster intents** that are due resolve, oldest first, then by order number.
3. **Monsters move**, then **declare**. A monster in a routine declares its next step ([section 6.6](#66-routines)).

It skips everything else: summon intents and declares, Ward removal, status ticks, Surfacing, Wellsprings and add schedules. When a toll lands on the half-Bell, Snap intents due on that half-Bell resolve first, then the toll.

**What counts a Gloam toll as a Bell**

| Counts it (monster side) | Ignores it (hero side and the fight's schedule) |
|---|---|
| Intent warnings: a Standard intent is due on the monster's next turn, a Slow intent on the second | Bleed-out and revive timers, status and passive durations (on monsters too), Rite durations |
| Lulled: a delayed intent resolves on the next monster turn | Fuse countdowns, card cooldowns, dice cooldowns, Tray face life |
| Routine steps advance | Ward removal, summon durations and summon intents |
| Riposte lasts until the monster's next turn | Surfacing, Wellsprings, add schedules ("every 3rd Bell"), the Snap limit, the Leviathan Surge |
| A phase break between turns: its opening is due one monster turn later | Per-Bell caps on heroes (Turnabout faces), the Bellringer's beat |

**Minimum warning.** An intent is due only on a monster turn at least **0.5 Bell (2.0 s)** after it was declared, the same warning as a Snap. A turn sooner than that does not count for that intent, for a Standard or a Slow one. Without this rule a toll 0.67 s after a Bell would land intents declared on that Bell with a 0.67 s warning, shorter than a practised dodge. An intent delayed by Lulled has already been on screen for its full warning, so it resolves on the very next turn.

**Timing maths** (4.0 s Bell, Standard intents, checked by scaling the enumerated 8-Bell cycle):

| Measure | Without the Gloam Bell | With it |
|---|---|---|
| Monster turns per minute | 15 | **20.625** (+5.625, +37.5%) |
| Two monster turns within 1.5 s of each other | never | 2 of every 3 tolls, always 0.67 s apart: **3.75 per minute**, once every 16 s on average; 2 of every 8 Bells hold such a pair (25%) |
| Closest two turns | 4.0 s | 0.67 s |
| Hits per minute from one monster declaring back to back | 15 | **16.875** (+12.5%): one extra hit every 32 s |
| Warnings that monster's hits get | 4.0 s | 2.0, 3.33, 4.0 or 4.67 s |
| Gloam tolls in a fight of 60 / 80 / 100 / 115 s | none | 6 / 8 / 10 / 11 |

So the Gloam Bell is felt mostly as rhythm: a hit 2.0 s after the last one on the half-Bell, and pairs of turns 0.67 s apart in which different monsters act. With the minimum warning switched off (0 Bells) a monster could act twice 0.67 s apart, and hits per monster would rise to 20.625 a minute (+37.5%).

## 3. Hero kit

Every hero has, at all times:

| Slot | Contents | Cooldown |
|---|---|---|
| **Move** | The class's own way of moving (section 3.1). | 2.5 to 4 s, plus its cost |
| **Class dice group** | 2 to 4 dice fixed by class. | 4 to 6 s (by class) |
| **Satchel** | Bags of 1 to 3 loot dice; each bag is its own dice group. Starting Satchel: one bag of 2 Cog. | Each bag's own, 2.5 to 9.0 s by rarity (starter bag 3.7 s); a bag reloads only once all its dice are spent ([dice](dice.md#4-bags)) |
| **Hand** | 4 to 6 card slots, set by class. Each slot holds one card or is locked. | Each slot locks for the cooldown of the card played from it |
| **Tray** | Up to 6 rolled faces (Blanks wait on their die instead). | Each face lasts 8 s |

Every hero runs several independent clocks: Move, the class dice group, one per bag, one per hand slot, and the Tray. None of them is tied to the Bell (the Bellringer's Resonance trait, which trims a dice cooldown, is the one exception); only monsters and summons act on the Bell.

**Dice cooldown rule:** a dice group rolls itself when its cooldown ends. The class group's cooldown starts on the roll; a bag's starts once all its faces are spent. Full rules in [dice](dice.md#41-rolling-and-reloading).

**Card cooldown rule:** every card has its own cooldown. Playing a card empties its hand slot and locks that slot for the card's cooldown. When the slot unlocks it draws the top card of the class deck at once. See section 5.2. In combat, each bag a hero holds beyond the first makes all that hero's card cooldowns 10% slower, additively ([dice](dice.md#42-how-many-bags)).

### 3.1 Moves

There is no generic step. Every class moves in its own way, and **every move costs something real** on top of its cooldown: a face, HP, a gauge, a jammed slot, a summon's life or the Satchel roll. Moving therefore competes with attacking and defending, and follows the same drawback keywords as cards (section 5.8).

| Class | Move | In one line | Cost |
|---|---|---|---|
| Kitchen Witch | Butter Glide | Lay 3 hexes of butter in a line and glide along it; allies glide on butter, monsters skid (section 8.1) | A Ward face, or Jam 2 |
| Lamplighter | Wick Jump | Jump to a hex beside one of her lamps; the flame flashes along the line crossed | The lamp loses 2 HP |
| Lockkeeper | Lock Swim | Swim up to 4 canal hexes, or wade 2 hexes on the street | Jam 2. Every second swim that ends in the canal costs 1 HP |
| Notary | Substitution | Swap places with an ally, summon or object within 4, or a monster within 2 | A Motion face, or Recoil 2 |
| Bellringer | Carry on the Peal | Up to 3 hexes on the beat (1 s after a Bell), else 1 hex | The Satchel group's next roll |
| Stoker | Steam Dash | Dash up to 3 hexes in a line through units, scalding them | 2 Boiler, or 2 HP |
| Affineur | Ride the Wheel | Ride a cheese wheel until it strikes something; if none can roll, walk 1 hex | The wheel loses 3 HP; if none can roll, Jam 2 |
| Scrap Shepherd | Shepherd's Crook | Swap places with one of her lambs, or vault 1 hex | That lamb loses 1 Bell; the vault costs Spoil 1 |
| Underwriter | Hedged Leap | Leap to a hex within 3; a coin toss may land her beside it | Any 1 face |
| Half-Drowned | Drag Under | Sink and surface by the canal or a Proving unit | Corruption +1 |

Full values are in section 16.9 and each class's entry in the [class overview](../classes/overview.md).

- **Moves and dice:** each Move has an [M] socket that extends it, and some have a [W] socket. A Motion face's basic use, **Step**, makes your Move at once, ignoring its cooldown and its cost, and fills its [M] socket ([dice section 1.1](dice.md#11-symbols)).
- **Moves and telegraphs:** a Move that takes a hero out of every hex of a live intent is an Answer like any card (section 5.3), so an early Move can leave a hero unable to dodge the next Bell. Dread areas take 2 hexes of movement to leave; most Moves do that in one go and pay their cost for it.
- **Moves that hit:** a Move that damages a unit (Steam Dash, Wick Jump's flash, Ride the Wheel, a skid set up by Butter Glide) counts as an Arts card for Volley and Duet, and hits allies in its path like any card (section 7).
- A Move resolves on the next tick like any hero action. Pushes, pulls and Kicks are not Moves and cost nothing.

## 4. Dice

Dice, tuned dice, bags and the Tray are in [dice.md](dice.md). In short: each hero has a class dice group and a Satchel of bags (1 to 3 dice each). Groups roll themselves into the hero's Tray; a Blank waits on its die and rerolls by itself once the rest of its roll is spent; a bag reloads only after all its faces are spent. Faces carry four common symbols (Force, Motion, Ward, Spring) and four rare ones (Hook, Fork, Poppet, Skeleton Key). Each face is added to a card or used for its symbol's basic use. No face can hurt its owner.

## 5. Cards

### 5.1 Card categories

Every card belongs to one of three categories. Categories set the cooldown range and the frame art; they do not share cooldowns or hands.

| Category | Kind | Cooldown | Notes |
|---|---|---|---|
| **Arts** | Active: attacks, moves, spells | 2.5 to 6 s | Resolves instantly. |
| **Rites** | Passive with a duration | 6 to 12 s | Lasts 1 to 4 Bells. A hero has at most 2 Rites running; playing a third ends the oldest. Replaying a running Rite refreshes it. |
| **Calls** | Summons and combo cards | 6 to 16 s | Summons have HP and a duration in Bells. Combo cards need specific faces or board states. |

### 5.2 Deck, hand and slots

- **One deck per class.** Each hero has a single deck and a discard pile.
- **One hand.** The hand has a fixed number of slots, set by class (4 to 6; see [the class overview](../classes/overview.md)).
- **Fight start:** the deck is shuffled and every slot draws a card.
- **Playing a card:** the card resolves, goes to the discard, and **its slot locks for that card's cooldown**. A locked slot shows the card's cooldown ring and holds nothing.
- **Unlock and draw:** when a slot unlocks, it **draws the top card of the deck automatically**. It can be the same card again if it comes back round.
- **Reshuffle:** when the deck is empty and a slot needs a card, the discard is shuffled to form a new deck.
- **Keepsakes:** some classes have 1 or 2 keepsake cards. A keepsake has its own slot (counted in the hand size), never enters the deck or discard, and comes back to the same slot when its cooldown ends.
- **No in-fight deck choices.** There is no discard, burn or mulligan. The only card choice in a fight is **which card in hand to play, and when**.
- **Players are not on the Bell.** Slots unlock and draw on their own timers, whenever their cooldown ends.

### 5.3 Answers

A card played as an **Answer** unlocks its slot after **half** its cooldown. A card is an Answer if, as it resolves, it does any of these to a live intent that would hit a hero:

- kills the monster that declared it, or cancels the intent;
- delays it (Lulled) or rotates it (Blotted);
- moves the monster so that the intent no longer covers any hero;
- moves a hero out of every hex of that intent;
- **braces** against a Dread intent: it brings the hero to 4 or more Ward while a Dread intent targets them (section 6.4).

The game judges this by comparing, for every live intent, the heroes in its hexes just before the card resolves and just after. If any intent covers fewer heroes afterwards, or no longer exists, the card is an Answer. Bracing is judged by the hero's Ward before and after.

The game marks Answer-able plays while aiming, so the player can see the refund before committing. Answers are what make a held card worth more than a card played at nothing.

A card that resolves while an enemy telegraph is showing, and that hits, moves or shields a hex inside that telegraph, adds **1** to its main number. The main number is the card's first damage, gauge-damage, push, pull, Ward, Rind or step. One card gets 1, however many telegraphs overlap that hex. A telegraph that has already resolved does not count, and a hex outside every live enemy telegraph does not count. Hero Fuses are not enemy telegraphs. The 1 is part of the main number before a Volley percent. `answer_main_bonus` is that 1; 0 turns it off. This bonus is separate from the half-cooldown refund above.

When that 1 is applied, the fight emits `ANSWER_TRIGGERED` once: the hero, the card, and one hex inside the telegraph that the play hit, moved or shielded. The hand can ask `answer_eligible(hero, card)` while a telegraph is showing. It is true when that card could hit, move or shield a hex inside a live enemy telegraph, including while the slot is still locked. The query does not change the fight. The event is for the +1 pop, the chime and the hand glow; it is not part of the state hash.

A live enemy telegraph becomes answered the first time a hero's play emits `ANSWER_TRIGGERED` on one of its hexes. That one play answers it for every hero it hits. The fight emits `TELEGRAPH_ANSWERED` once, with the answering hero and that telegraph. A later play inside the same telegraph does not emit it again.

An enemy telegraph that lands unanswered gives **Chilled** for 1 Bell to every hero it hits, including an ally who was only standing in the same blast. While Chilled, that hero's cooldowns advance at half speed, until the next Bell. The fight emits `CHILL_APPLIED` for each hero: the hero and the duration in Bells. `TELEGRAPH_ANSWERED` and `CHILL_APPLIED` are not part of the state hash. `unanswered_chill_bells` is that 1; 0 turns the chill off.

### 5.4 Why the timing choice is real

- **Playing early gets more done.** Each slot can play at most one card per cooldown, so a slot that sits ready for I seconds loses I / C plays.
- **Playing early can leave you empty.** A locked slot cannot answer the telegraph that appears at the next Bell, and the card it will draw is unknown.
- **Holding pays through Answers, Volleys and openings.** An Answer refunds half the cooldown. A Volley (section 13) multiplies the 2nd and later cards of a planned batch on one target. Layered statuses, Duet and Turnabout faces all reward the card played at the right moment.
- **Firing blind is punished.** Dread intents (section 6.4) cripple a hero who has nothing ready to answer them; Riposte and Barnacle guards (section 6.5) hurt whoever hits them without looking; and most strong cards carry a drawback that costs little when timed and a lot when not (section 5.8).
- **A badly planned hold still loses.** Held cards earn nothing while they wait; a batch with no shared target gets no Volley; and a hold that ignores the telegraphs eats full monster damage.
- The expected-value checks in section 14 show a planned batch beating firing everything the moment it is ready by 11 to 13% in damage terms (section 14.1), and, with Dread, guards and drawbacks, winning about 98% of solo standard fights at Fathom 1 where firing on ready wins about 4% (section 14.3).

**Deck changes happen only between fights** (section 16.3): drafting 1 of 3 new cards or a new bag after each fight, and removing or upgrading a card at Workshops.

### 5.5 Sockets: dice modify cards

Cards list sockets. A socket marked **needs** must be filled or the card cannot be fired. Other sockets are optional boosts. Every class's cards (not counting its Move) have sockets for all four common symbols, so every face is useful to every hero.

| Socket | Filled by | Typical boost (the card says) |
|---|---|---|
| [F] | a face with Force | Each Force is one step, most often +2 damage per Force. "[F] 2+" needs one face with 2 or more Force. |
| [M] | a face with Motion | +1 range, +1 push or +1 hex moved per Motion. |
| [W] | a face with Ward | You gain 2 Ward per Ward, or a protective rider. |
| [S] | a face with Spring | The card's slot locks 2 s less per Spring (never below half its cooldown), or a Rite lasts 1 more Bell. |
| [Any] | any face | The card lists what each symbol gives, so one socket accepts every face. |
| rare slot | a face with a rare symbol | Every card has one. Hook, Fork, Poppet or Skeleton Key adds its effect ([dice section 1.1](dice.md#11-symbols)). |

A face fills one socket, and the socket reads only its own symbol; counts add (a `force x3` face is 3 Force). A rare face in a socket that reads its common symbol counts both; in the rare slot only its rare symbol counts.

**Elements are on cards, not dice.** Each card that applies an element names it in bold on its banner (each class owns 1 or 2 elements, see the [class overview](../classes/overview.md)). Its status lands on every monster the card hits, never on heroes or summons, unless the card ties it to a socket, as in "**Milk**, [W]: Lulled". Statuses never interact; the payoff is stacking one status and layering different ones on the same monster ([elements](elements.md)).

**Card input flow.** A card is played in three steps, all in real time (the fight does not pause):

1. **Select** a ready card: click it, or press its hand key. Its aim preview follows the pointer, its sockets open above it, and every Tray face that fits one of them lights up; faces that fit nothing dim.
2. **Add faces**: click a lit face (or press a dice group's key: Space for the class group, Q, W, E, R, T and Y for bags 1 to 6; it adds that group's best-fitting face). It flies into the first free socket that reads it, or into the rare slot. Click a filled socket to move its face to another socket that reads it, or back to the Tray. The card's numbers, drawback preview and Answer mark update with every face. Each bag's key (Q to Y, shown on its tag) and the class group's key work the same way.
3. **Fire**: click the card's Fire button or press its hand key (1 to 9) again. The card resolves at the aimed target with the faces added. Right-click or Esc cancels: the card stays ready and its faces go back to the Tray untouched.

- With **no card selected**, clicking a face uses its symbol's **basic use** (Charge, Step, Cover, Wind, Haul, Spark, Stand-in or Pick; [dice section 1.1](dice.md#11-symbols)). The face shows its basic-use icon on hover, greyed when it would do nothing.
- Nothing fills a socket by itself. A card fired with an empty optional socket simply gets no boost; a card with an empty **needs** socket cannot fire, and its Fire button stays grey.
- Faces keep draining while they sit in a selected card's sockets. A face that expires there leaves the socket.
- A Move is selected and fired the same way: its button or key selects it, faces go into its sockets, and it fires on the second press.
- A Fuse card's **open** socket can still take faces after it fires (section 5.9): select the lit Fuse on the board, then click faces.
- Bots and the simulation fill sockets with the most useful faces: needs sockets first; most Force; a rare face before an equal plain one; among equals the face nearest to expiring.

### 5.6 How the pieces feed each other

```mermaid
flowchart LR
  DG[Dice group] -->|roll| T[Tray faces]
  DG -->|Blank waits, rerolls when the roll is spent| DG
  T -->|added to a selected card| C[Cards]
  T -->|basic use: Charge, Cover, Wind, Haul, Spark, Stand-in, Pick| H[Hero]
  T -->|Step, M socket| MV[Move]
  MV -->|dash, flash, skid, swap| U
  C -->|Spoil, Exhaust| T
  C -->|Flip, Set, Gift| T
  C -->|Hasten, Add die, Load| DG
  T -->|Hook, Fork, Poppet, Key in the rare slot| C
  C -->|played: slot locks for its cooldown| S[Hand slot]
  S -->|unlocks: draws top of deck| C
  I[Telegraph] -->|Answer: slot locks for half| S
  C -->|2+ cards, 1.5 s, shared target| V[Volley x1.25 / x1.75]
  C -->|damage, push, element status| U[Units]
  U -->|Turnabout, Duet| T
  DG -->|Doubles, Jackpot: weld| T
```

### 5.7 Card verbs on dice: cards modify dice

There is no reroll: a face changes only when a card says so.

| Verb | Effect |
|---|---|
| Flip | Turn a face to its opposite: a face with n Force gets (lowest + highest Force on that die's faces − n) Force, keeping its other symbols; Motion becomes Ward, Ward becomes Spring, Spring becomes Motion; rare symbols stay. The player picks the face; a card played with no pick takes the face with the least Force. |
| Set | Turn a face into any face of the die it came from, except a Blank. |
| Hasten | Cut the remaining cooldown of a dice group or a locked hand slot by the stated seconds. |
| Add die | Add a die to a dice group's next roll only. |
| Load | The next roll of a dice group rolls one chosen die twice and keeps the face with more symbols. |
| Gift | Move a face from one Tray to another hero's Tray. |

### 5.8 Drawbacks

Many cards carry a **drawback**: a bold keyword after the card's text, with its own icon on the card frame. A drawback is the price of a stronger effect. Most drawbacks cost almost nothing when the card is played at the right moment and a lot when it is fired blind; the few that always cost something sit only on the strongest cards.

| Drawback | Effect | Costs nothing when |
|---|---|---|
| **Enrage** | If the target is alive at the next Bell, its next intent deals +3 damage. A horned icon marks it. | the target dies, or its intent is answered, before that intent lands |
| **Jam N** | The next slot to the right (the last slot jams the first) cannot be played for N s. A chain icon shows on it. | that slot is already locked for N s or more |
| **Kick N** | After the card resolves you are pushed N hexes directly away from the target. Bump and canal rules apply. | the hexes behind you are clear of telegraphs, canal and walls |
| **Spoil N** | After the card's sockets are filled, your N oldest Tray faces are discarded. | the Tray is empty or those faces expire within 2 s anyway |
| **Recoil N** | After the card resolves you take N damage. Ward and Rind absorb it. | you have Ward up that would be removed at the Bell anyway |
| **Exhaust** | The named die of your class group sits out that group's next roll. | never: only on the strongest cards |
| **Corruption +N** | The Half-Drowned gains N Corruption. | the gauge is low enough to absorb it |
| **Backfire N** | Always fused, 3 s after the card is played unless the card says otherwise: N damage to you and to every unit adjacent to you wherever you then stand, allies included. A Carried hero telegraph rings you until then. | no ally is next to you and Ward covers your share (monsters beside you take it too) |
| **Kick N (Fuse T)** | T s after the play, you are pushed N hexes in the direction the Kick had at play, from wherever you then stand. | the landing is clear of telegraphs, canal and walls at that moment |
| **Recoil N (Fuse T)** | T s after the play, you take N damage. | Ward or Rind is up at that moment |
| **Jam N (Fuse T)** | T s after the play, the next slot to the right jams for N s. | that slot is locked for N s or more at that moment |
| **Spoil N (Fuse T)** | T s after the play, your N oldest Tray faces are discarded. | you have spent or lost those faces by then |

- While aiming, the card shows the drawback's cost right now: the slot that would jam and for how long, the hex a Kick would land on (red if its path is in a telegraph, the canal or blocked), the faces a Spoil would take, and whether an Enraged target would survive the hit. Each drawback line is green when it would cost nothing and red when it would cost something. A card that plays at once (self, radius or adjacent) shows the same preview while the pointer rests on its slot.
- Kick pushes you straight back from a line card's direction, or away from the unit or hex the card was aimed at.
- A fused drawback (section 5.9) shows its cost twice: while aiming, as it would land if nothing moved, and once lit, on the caster's hero telegraph with its countdown, recomputed every tick (the Kick's landing ring, the slot that will jam, the faces that will spoil, the Backfire ring around you).
- A card has at most 2 drawbacks. Keepsakes and cheap basic Arts rarely carry one. About two thirds of each class's signature cards do, each fitted to the class (see the [class overview](../classes/overview.md)).
- The damage budget for a card with a drawback is raised (section 16.3), so a timed play is stronger than a plain card and a blind play is weaker.

### 5.9 Fuse: delayed effects

**Fuse N** is a keyword on a card or on a drawback: the effect resolves **N seconds after the card is played**, whether the player still wants it or not. Anything can be fused: damage, healing, Ward or Rind, a push, pull or swap, a buff or debuff, a status, a summon. A Fuse is a promise to the board that the player has to keep: step into the enemies before your own blast goes off, keep the ally you hooked where you meant to pull them from, and remember to step away from your friends before the thing you lit goes off.

**Lighting.** Playing a Fuse card lights it. The card goes to the discard and its slot locks for its cooldown at once, as for any card. Sockets filled at play are locked in. Drawbacks without a Fuse of their own are paid as normal (section 5.8); a drawback the card says is fused is paid when that Fuse ends (below). N is a multiple of 0.5 s from 1.5 to 6.0 s; a Fuse that can damage, push, pull or swap an ally (the caster counts) is at least **2.5 s**, the time a practised player needs to see it and step clear.

**Anchors.** Every Fuse has one anchor, chosen by the card and shown by its telegraph.

| Anchor | Follows | Used by | If the anchor is lost |
|---|---|---|---|
| **Set** | Nothing: fixed hexes chosen at play | Area cards aimed at a hex or line | Snuffed if its aimed hex becomes canal |
| **Carried** | The caster: the area moves with them, keeping the direction it was aimed in | Areas around the caster ("every unit within 1 of you") | Snuffed if the caster enters the canal, unless the card is **Sealed** |
| **Clung** | One unit, summon or object: the effect goes wherever that unit goes | **Every single-target Fuse**, and areas centred on a unit | A single-target effect fizzles if the unit dies, is Downed, becomes a Ghost or is destroyed; an area becomes Set on the hex where the unit was |

A single-target Fuse locks onto its unit when played and follows it, so a delayed push on an ally is a planned rescue if they stay put and a disaster if they wander into the path. Directions (a push, a line, a swap) are chosen at play and keep their board direction while the anchor moves.

**It hits whatever is there.** When a Fuse resolves it affects every unit in its area at that moment, **the caster and allies included**, with the usual friendly-fire rules (section 7: statuses land only on monsters; Gentle Fire halves). A single-target Fuse affects only the unit it clung to, friend or foe. Monsters do not see or avoid hero Fuses; they move and declare as normal. A monster in Riposte parries a Fuse that hits it and the caster takes the reflected damage wherever they are.

**Resolution.** A Fuse resolves on the tick its countdown ends. Fuses ending on a Bell tick resolve at step 1 of the Bell sequence (section 2.2), before monster intents. Fuses ending on the same tick resolve in the order they were lit. Answers, Volleys, Duets and combos are judged **when the Fuse resolves**, not when it was lit, so a Fuse landing with two Arts on one target is a Volley of three. If a Fuse is an Answer, its slot unlocks at half its cooldown counted from the play (at once if that time has passed). Fuses run on simulated seconds: pause freezes them and game speed scales them; Lulled, Early Bell and Stagger do not change them.

**What cancels a Fuse.** A Fuse is **snuffed** (nothing happens, its fused drawbacks included) when its caster is Downed or becomes a Lantern Ghost, when the fight ends, or when its anchor is lost as in the table above. A Fuse is never cancelled by a hit, a push or a Move: pushing a caster out of the enemies moves their Carried blast with them, and the combo breaks on its own.

**Open sockets.** A Fuse card may mark sockets as **open**. An open socket can be filled at play, as usual, or at any time during the countdown until the final 1.0 s pulse begins:

- from the caster's own Tray: select the lit Fuse (click its badge or press its card's key), then click faces into it, as in section 5.5;
- by a **Lantern Ghost's Gift** dropped straight into the socket; it counts as that roll's one face for that ally (section 10);
- by any card that Gifts a face (section 5.7), which can aim at an open socket instead of a Tray.

An open socket can change numbers, statuses and whether the Fuse goes off; it never changes the area, the anchor, a push distance or a direction, so the telegraph allies are dodging stays the same shape. An open socket left empty leaves the effect at its weaker baseline. A **charge** socket is an open socket the effect needs: if it is still empty when its socket closes, the Fuse **gutters** (it does nothing and its fused drawbacks are not paid) and the card's slot unlocks at half its cooldown counted from the play. A card has at most one charge socket, and only where the class's own dice fill it at least 60% of the time within that Fuse (section 16.10).

**Hero telegraphs.** A lit Fuse shows on the board as a **hero telegraph** in the caster's player colour and shape mark (art guide 4.5), using the same hex outlines, area shapes, push arrows, path previews and landing rings as monster telegraphs. It has a countdown ring that drains clockwise as the delay runs out, with no numbers, matching the Bell bar; the effect's own values (damage, healing, push distance) show on its hexes as for monster intents; it pulses in its final 1.0 s with a rising hiss, as monster intents do. Set Fuses sit on their hexes, Carried Fuses ring the caster, and Clung Fuses ride their unit with a short fuse cord. Every hero the Fuse would damage, push, pull or swap, the caster included, has the Hostile red double outline with what it would take (section 7). Open sockets show as empty notches on the badge, lit when filled; a charge socket that is still empty in the last second shows a guttering spark. While aiming, a Fuse card shows the same telegraph as it would be lit now.

**Attention limits.** A hero has at most **2 live Fuses** of their own; a third cannot be lit until one resolves. Another hero's Fuse that would damage, push, pull or swap a hero counts as a telegraph on that hero for the attention cap (2 new per Bell, 3 live), together with monster intents: a monster that would break the cap picks another target as usual, and a Fuse that would break it cannot be lit there (the aiming preview names the ally). Your own Fuses never count against your own cap, because you aimed them.

**Delayed drawbacks.** A drawback can carry its own Fuse, written **Kick 1 (Fuse 4)**: it is paid when that Fuse ends, judged where things stand then. **Backfire** is always fused. Values are in the drawback table (section 5.8) and the damage budget in section 16.10. A fused drawback counts towards the card's limit of 2.

### 5.10 Unlockable cards

Renown unlocks cards into a class's pool permanently ([vision](../vision.md#progression)). They are **sidegrades**:

- An unlockable card adds a new mechanic, move or play pattern. It **must not beat the starter card it competes with on value per cooldown**: its damage, healing, Ward or control per second of cooldown, counted with expected Force (section 16.4), is at most that of the starter card of the same category and role in its class.
- Drawbacks, Fuses and sockets are priced the same way for starter and unlocked cards, so an unlocked card can trade power for reach or timing, never gain it.
- Unlocks never change a hero's starting power: every run starts from the starter deck and starter bag.
- Renown unlocks only cards and Codex lore, never dice or bags. Bags are won only during a run ([dice 8](dice.md#8-bag-generation-and-rarity)) and none carries over between runs or campaigns.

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

Every intent shows: its hexes, damage number, push arrow if any, an **order number** badge, and a ring that fills as it approaches. In the last 1 s the hexes pulse and a rising tick plays. The HUD Bell bar is full when the Bell rings and drains until the next one, with no count and no time.

In a fight with an off-sync Bell (section 2.3), "next Bell" in this table means the monster's next turn, a game Bell or a Gloam toll, at least 0.5 Bell after the intent is declared; the ring fills to that turn.

Each monster has **at most one live intent**. A monster with a live intent (including one delayed by Lulled) neither moves nor declares; it moves and declares again at the first Bell after that intent resolves or is cancelled. A summon declares its first intent as soon as it is placed, and from then on at step 7 like monsters.

Which intent a monster declares is chosen by its **routines** (section 6.6): short, fixed sequences of intents on consecutive Bells that players can learn. A routine never adds a second live intent; it only decides what the next one will be.

### 6.2 Resolution

- An intent hits **whatever is in its hexes when it resolves**: heroes, summons, objects, buildings and other monsters alike. Monster-on-monster damage is full damage.
- A building hex in the area takes the intent's damage plus Enrage. It has no Ward and gains no status. At 0 HP it falls and the hex becomes street. An aimed intent includes the building it strikes and stops; it does not continue past a building. A wall blocks movement and card lines, and does not stop a monster's aimed offsets. Hero cards stop before a solid hex and do not damage buildings. A Bump or skid into a building stops like a wall and does not damage it.
- If the monster is dead, the intent is cancelled. If the monster is Lulled, the intent is delayed one Bell (see elements).
- Intents resolve in order number. Killing or moving monster #1 before it acts can change what #2 hits.

### 6.3 Turnabout

Whenever a monster's intent damages another monster, every hero gains a `force x2` face in their Tray (at most 2 Turnabout faces per hero per Bell). The screen calls it out.

### 6.4 Dread intents and Stagger

Some intents are **Dread**: heavy attacks that cripple a hero who has nothing ready to stop them.

- **Shown as:** a skull on the order badge, a thick double outline on every hex, and a low drum when declared and in the final 1 s.
- **Damage:** 8 to 10 at Fathom 0 (each source below), plus the Fathom damage step.
- **Stagger:** a hero hit by a Dread intent is **Staggered**: every locked hand slot and every dice group on cooldown gains +2 s, and every ready slot locks for 2 s (its card stays).
- **How to stop one:** an Answer (section 5.3: kill, cancel, delay, rotate or move the monster, or move out); leaving its hexes, which always takes 2 hexes of movement; or **Brace**: a hero with 4 or more Ward when it resolves takes half damage and is not Staggered. Ward faces (2 Ward each), [W] sockets and Ward cards all brace.
- **Grip:** a hero who plays **any card** while standing in a Dread intent's hexes is **gripped** by it until it resolves or ends: their Move, whether paid by its cost or by a Motion face, can only end inside that intent's hexes. Strikes, summons, Rites and cards on yourself (Ward, a Rite on self) all grip. Pushes, pulls and cards that move the hero still move them. Shown as chains on the hero's Move button and a chain ring on the skull badge. It is the choice of section 14 in one telegraph: step out first and then play, or play now and stand in it.
- Dread intents are always Slow or come from elites, so they give 8 s of warning, or 4 s when an elite's Standard intent is Dread.
- **Readability:** a hero is targeted by at most one Dread intent at a time. Encounter rule: at most one Dread source per hero on the board at Fathom 0 to 2.

Sources: the Dredger's Undertow, the Bell-Jar Abbess's flower, Old Gloam's Undertoll (section 9.1) and, from Fathom 1, the **Leviathan Surge** (section 12.1).

### 6.5 Guards: Riposte and Barnacle

Some monsters punish blind hits. Each guard has its own icon over the monster, so the danger is visible before the card is aimed, and aiming at a guarded monster shows the reflected damage in red.

- **Riposte** (crossed blades): a monster that takes Riposte declares it at step 7 instead of an intent, and it lasts until the next Bell. Every hero card or Move that hits it is parried: the monster takes no damage and no status, and the hero who played the card takes 2 damage. Pushes, pulls, Bumps, the canal and other monsters' intents still hurt it normally, so the answer is to move it, turn another monster's attack onto it, or hit something else. Drowned Citizens take Riposte when no hero is in their reach; the Bell-Jar Abbess takes it at the Bell after her Snap resolves.
- **Barnacle N** (a shell with a number): the shell absorbs damage before Ward and HP. Each hit that the shell absorbs entirely reflects 1 damage to the hitter. A single hit that deals 4 or more damage (after Force, Exposed, Volley and Duet), any push or pull that moves the monster, or any Bump or skid collision breaks the whole shell at once, and that hit's damage goes to Ward and HP in full. A broken shell does not grow back. Lampreys have Barnacle 3, Dredgers Barnacle 4.

### 6.6 Routines

Monsters fight in **routines**: an ordered sequence of 2 to 4 **steps** on consecutive Bells, such as a slam, then a leap, then a throw. Each step is one intent, declared and telegraphed exactly as in section 6.1. A player who has met a routine two or three times knows what comes after the step on screen, and can save a Move, hold an Answer or line up a Turnabout for it before it is even declared. Every monster's routines are listed in the [monster roster](monsters.md).

**Shape of a routine**

- **Steps:** 2 to 4. Step 1 is declared at step 7 of the Bell the routine starts. Each later step is declared at step 7 of the Bell on which the previous step resolved, so a routine of Standard steps lands one step per Bell. A Slow step takes two Bells and a Snap step one, as usual (a Snap step resolves on the half-Bell, and the next step is declared at the following Bell).
- **Kinds of step:** an **attack** (any intent: aimed, marked, Slow, Snap, Dread, push, pull or leap); a **guard** (the monster declares Riposte instead of an intent, section 6.5); or a **quiet step**, an intent with no hexes. A quiet step is either a **wind-up** (the monster gathers itself; it shows the routine's tell again) or **Winded** (the monster is spent and becomes Exposed: the next hit on it deals +3). A quiet step is still the monster's one live intent, so the monster neither moves nor declares during it.
- **Leap:** an attack step can carry the monster with it. When a leap resolves, its hexes are hit first, then the monster lands on the leap's centre hex, or the nearest free hex beside it if that hex is occupied. Until then the monster stays where it is, and the telegraph draws a dotted arc from the monster to its landing hex.
- **Targets:** each step picks its target afresh from where the monster stands when the step is declared, by the monster's normal targeting. A step marked **same target** keeps the hero that step 1 chose (or the nearest hero, if that one is Downed or a Ghost). A step marked **same facing** keeps the facing of the step before it, including any rotation a hero gave it. A step marked **same hexes** reuses the previous step's marked hexes or centre, wherever the heroes have gone since. Before each step the monster moves as usual at step 7, unless the step is **rooted**: then it declares from where it stands.
- **Closing:** a monster at or below `close_hp_percent` of its max HP (25) moves to the closest hex it can reach, even when a longer attack already hits from where it stands. Monsters that are not in a routine do this too.
- **No double retreat:** if a routine step increased the distance to the nearest hero, the next step does not. It stays or moves closer. A step that does not increase that distance clears the restriction.
- **One payoff:** each routine has one payoff step, its most dangerous or most exploitable one. The payoff is never step 1. A routine has at most one Dread step and at most one Snap step, and the Snap limit (section 16.1) still applies.

**Choosing a routine**

- Each monster has **2 to 4 routines**. A boss has its own set in each phase.
- When a monster has no routine running, at step 7 it moves as usual and then starts a routine. It chooses among the routines whose **conditions** hold, at random by **weight** (the simulation uses the fight's seeded random stream).
- Conditions are simple and readable from the board: a hero within N hexes, or none within N; the monster's HP above or below a share of its maximum; at least N other monsters within R hexes; the monster's own status stacks (a Brinebloat's Proving). A routine marked **no repeat** is not chosen twice in a row unless it is the only one whose conditions hold.
- If no routine's conditions hold, the monster starts its first listed routine, which always has no conditions.
- A monster whose guard is "Riposte when no hero is in reach" checks that only when it would start a routine; mid-routine steps are declared whatever the reach.
- **Bosses** do not choose at random: each phase plays its routines in a fixed order and starts with its opening routine at the phase break. The boss bar shows the routine's name as it starts.

**The opening tell**

When a routine starts, the monster plays that routine's **tell**: a held pose of about 0.6 s and a short sound, positioned at the monster, at the moment step 1 is declared. Each routine of one monster has a different pose silhouette and a different sound, so it can be recognised without reading anything. With subtitles on, the tell is captioned ("Lamprey coils"). Only the current step is telegraphed; the tell is the only hint of what follows.

The order badge carries **step pips**: one pip per step of the routine, the current one filled. Pips say how long the routine is and how far it has gone, not what the next step is.

**Interruptions**

| Event | What happens to the routine |
|---|---|
| The monster dies | The live step is cancelled and the routine ends. |
| The live step is cancelled (an Answer that cancels, or a **knockdown**: a unit that is not Canal-born pushed far enough by a card that knocks down, such as Open the Sluice) | The routine is **broken**: it ends, and no later step is declared. The monster moves and starts a new routine at the next Bell, with its tell. A broken routine counts as its last routine for no repeat. |
| **Lulled** | The live step resolves one Bell later, as section 6.2 says, and every later step moves one Bell later with it. Nothing is skipped and the order does not change. A step pip shows a milk drop while it is delayed. Each step can be delayed by Lulled once. |
| Pushed, pulled, skidding, rotated or Blotted | The routine continues. An aimed step moves and turns with the monster as usual. The next step is declared from the monster's new hex; a same-facing step inherits the new facing. |
| The step's target is Downed or becomes a Ghost before the next step | The next step picks a new target, unless it is a same-hexes step. |
| A Dread step finds no hero in range who is free of Dread | It declares the step's fallback intent instead, and the routine continues. |
| A step would break the attention cap on some hero (section 11) | The monster takes its best target that breaks no cap. If there is none, the step waits: the monster moves at step 7 and declares nothing that Bell. A routine that has waited 2 Bells in a row ends. |
| A boss crosses a phase notch | The live step is cancelled, the routine ends, and the new phase's opening routine starts at once. |

**What routines are for**

- **Knowledge is an edge, never a requirement.** Every step keeps its full telegraph and its normal warning, except a Gloam toll's big hit, which warns for 70% of that warning and resolves on that tick. A player who has never seen a routine is no worse off than against a monster that picks intents one at a time; a player who knows it can act a Bell early.
- **Dodge timing.** Payoffs are built to punish the obvious dodge: a ring around the hexes a Dread flower forces you to (Backwash), a hit on the safe centre that a ring left open (Hush), a lunge along the line a leap came in on. The right answer is to dodge differently, or to dodge at the last moment.
- **Friendly fire.** Leaps land among the party and pulls drag heroes together, so area cards aimed at the monster catch allies, and throws and pushes send heroes into each other (Bumps). Knowing the next step tells the party when to spread out.
- **Turnabouts.** Same-facing and same-hexes steps stay put while monsters move, so a party that knows the next step can push other monsters into it.
- **Openings.** Winded steps and guard steps reward a party that holds its Volley for the right Bell and punish one that fires everything on ready.

### 6.7 Projectiles

Some monsters attack with **Shoot** intents, and a few hero cards launch shots. A Shoot is declared and telegraphed like any aimed intent; when it resolves, a **projectile** appears on the hex in front of the shooter and then moves **one hex every 2.0 s** (on the quarter-Bells) along its line, up to range 6. It hits the **first unit in its way**: whatever stands in the hex right in front of it when it steps, or walks into its hex. Heroes, monsters and summons are all hit (a monster's shot on a monster is a Turnabout). A unit, a wall, a building or another projectile stops it: when two projectiles meet, both are removed. Its path, front hex and the unit it will hit are always drawn. Full rules, hero shots, and the grace step for heroes pushed or pulled into a path are in [projectiles](projectiles.md); the shooters are in the [monster roster](monsters.md#6-shooters).

## 7. Friendly fire

- Hero cards hit **every unit** in their area, allies included, for full damage, pushes and pulls. Element statuses land only on monsters ([elements](elements.md)), so an ally caught in a card takes its damage but never its status.
- While aiming, hexes with allies the card would damage, push or pull are outlined red.
- Summon intents follow the same rules and are drawn in teal.
- Projectiles hit the first unit in their way, friend or foe: a hero's shot hurts an ally in its path, and a monster's shot hurts a monster ([projectiles](projectiles.md#3-hits)).
- The Gentle Fire easing halves friendly damage (section 12).

## 8. Movement, pushes and terrain

- **Push N:** move the target N hexes along the line away from the source. **Pull** moves it towards the source. A pull stops at the first obstacle and causes no Bump.
- **Bump:** if a pushed unit would enter a wall, object or occupied hex, it stops and both it and the blocker take 1 damage per hex of push remaining. A canal-bound unit's step, push or pull also stops at the canal edge, on the last water hex. That stop deals no Bump to anyone: the street hex is not entered, so a unit standing there is not hit. A push that would leave the arena (the next hex is off the map) is the same kind of stop and deals no Bump. A wall or a building inside the arena is still a Bump. A butter skid into the map edge is still a skid collision.
- **Into the canal:** a unit with max HP 6 or less that is not Canal-born **drowns** (dies). Other non-Canal-born units take 3 damage and climb out on the nearest free street hex. Heroes always climb out (3 damage). Canal-born units just swim. A canal-bound unit is not pushed out of the water.

### 8.1 Butter

The Kitchen Witch's butter (Butter Glide, and Ladle Lob) lies on hexes as a shining trail. It treats allies and monsters differently, and anything pushed onto it skids.

- **Allies glide.** A hero who enters a butter hex with their own Move, or a summon that enters one in any way, may glide at once to any hex of the connected trail it is on, in one quick, controlled slide. Players pick the hex while aiming; summons glide to the trail hex nearest their target. A pull moves a hero over butter like any other hex. Gliding out of a telegraph counts as moving out of it (an Answer when it was a card or Move that put them there).
- **Monsters skid.** A monster that enters a butter hex skids out of control: it keeps moving in the same direction until it would enter a wall, object or occupied hex, or has skidded 5 hexes. Then it **collides**: it and whatever it hit take 2 damage. A skid into the canal follows the canal rules (section 8).
- **Pushed heroes skid.** A hero pushed onto a butter hex skids along the push direction by the monster rules: no player choice, the same 5-hex limit, and a collision deals 2 damage to the hero and to whatever they hit, ally or monster.
- **Skids re-aim.** A skidding monster's live aimed intent moves with it and turns to face the skid direction, so its attack can land on other monsters (a Turnabout). Marked intents stay where they were drawn. While a push is aimed at a monster that would skid, the preview draws the whole skid path and where it ends: the collision, or the canal. The intent turns to the skid direction when the skid resolves.
- **Monsters avoid butter** when they move on their own, unless it is the only way to reach a hero; then they skid too. Butter works as denial, and as a launch ramp for the party's pushes and pulls.
- **Laying is never free:** Butter Glide costs a Ward face (or Jam 2), Ladle Lob costs its card cooldown. A Witch has at most 8 butter hexes; laying more melts the oldest first.
- **Melting:** butter melts after 3 Bells. **Heat** melts it at once: any Steam hit, the Stoker's Steam Dash path or Overheat, Arc the Wick's flame and Wick Jump's flash melt every butter hex they touch, and a lamp melts the butter on adjacent hexes at each Bell. Melting a trail under a monster that is about to skid is a party mistake the preview warns about.

## 9. Damage, health and protection

| Term | Rule |
|---|---|
| HP | Heroes have 16 to 28 max HP by class (baseline 20). |
| Ward | Absorbs damage first. All Ward is removed at step 4 of every Bell, so Ward protects against the coming Bell only. No cap. |
| Rind | Absorbs damage after Ward. Persists across Bells. Max 8. From Affineur cards. |
| Healing | Cannot exceed max HP. |
| Damage | Always whole numbers. Bonuses add before protection is applied. |

### 9.1 Reference monsters

Used for tuning card numbers. The intent listed is each monster's basic attack; the full roster with every routine (section 6.6) is in the [monster roster](monsters.md).

| Monster | HP | Threat | Intent |
|---|---|---|---|
| Spawnling (Canal-born, small) | 5 | 1 | Aimed, 1 adjacent hex, 4 damage |
| Drowned Citizen | 9 | 2 | Aimed, line of 2, 6 damage; Riposte when no hero is in reach |
| Lamprey (Canal-born) | 14 | 3 | Aimed, line of 3, 6 damage, push 1; Barnacle 3 |
| Dredger (Canal-born) | 16 | 4 | Rake (aimed, line of 2, 4 damage) and Undertow (Slow, **Dread**, marked 7-hex flower centred on a hero within 3, 9 damage); Barnacle 4. Routines in the roster |
| Choir Singer (Canal-born) | 10 | 3 | Marked, 3-hex cluster within 4, 4 damage |
| Bell-Jar Abbess (elite) | 24 | 6 | Slow **Dread** marked 7-hex flower, 10 damage; Snap aimed adjacent 5; Riposte at the Bell after her Snap. Routines in the roster |
| Brinebloat (Canal-born, small) | 6 | 1 | Aimed, 1 adjacent hex, 2 damage; spawns with Proving 2, so it bursts on death |
| Toll-Taker (corrupted citizen) | 8 | 2 | Aimed, line of 4, 4 damage, push 1 |
| Bilge Spitter (Canal-born, canal-bound) | 7 | 2 | Shoot: Bilge Gob, 4 damage ([projectiles](projectiles.md)) |
| Lantern Angler (Canal-born) | 12 | 3 | Shoot: Corpse-Light, bends 60° after 2 hexes, 5 damage |
| Hermit Carronade (Canal-born) | 16 | 4 | Shoot: Round Shot, 5 damage, push 1, Recoil 1; Barnacle 3 |
| Old Gloam, the Sunken Bell (Night 1 boss) | 90 | adds: 1-player list × N | Three phases; see [the First Night](../campaign/first-night.md#35-boss-old-gloam-the-sunken-bell) |

## 10. Downed, revive and defeat

- At 0 HP a hero is **Downed**: cannot act, Tray emptied, bleeds out after **3 Bells**.
- **Revive:** an adjacent ally channels for **2 s** (uses no card or dice, but moving, playing a card or taking damage interrupts). The hero returns at **6 HP**, cooldowns as they were.
- If bleed-out ends, the hero becomes a **Lantern Ghost**: they cannot be targeted, their Satchel bags still roll at double cooldown, and they can Gift those faces to allies.
- **Ghost gifting:** each bag roll's faces land in the Ghost's Tray. The Ghost may Gift at most **1 face from each roll to any one ally**, so to use a whole roll it must spread the faces across different allies.
- **Holding a roll:** the Ghost holds one bag roll at a time, and held faces do not expire. That bag's cooldown (double, as above) starts only once every face of the current roll has been gifted or dropped; **Drop all** clears the rest of the roll in one action. The game never pauses for the Ghost.
- The tension is intended: gifting quickly brings the next roll sooner, while holding faces for the right moment means fewer rolls in total.
- **Ally view:** a Ghost sees a simple strip per ally (HP, which dice groups are ready, a short need hint) and can open any ally's full detail (Tray faces, hand cards, exact cooldowns), so it can choose whom to Gift to without voice chat. Layout in the [art and audio guide](../art-audio-guide.md#135-fight-hud).
- **Rekindling:** a Lantern Ghost rekindles at the start of the next wave's breather (the 1-Bell pause before a new wave, such as the next tide of a campaign fight) and returns at **50% of max HP**, rounded down. Cooldowns stay as they were; nothing is made ready.
- A hero who becomes a Ghost during the final wave of a fight (including a fight that has only one wave) stays a Ghost until the fight ends and returns at 30% of max HP after the fight (section 16.3).
- **Long Night:** each wave is its own fight, so a Ghost returns at 30% of max HP when that wave's fight ends. A Rest restores it to full HP.
- Aim: no player is out of play for more than about 30 s.
- **Solo only, Last Breath:** once per fight, at 0 HP the hero instead rises at 8 HP, every dice group, hand slot and the Move are ready at once, and adjacent units are pushed 1.
- The fight is lost when every hero is Downed or a Ghost at the same time. Every building still standing falls, and the party may retry the fight. Buildings still standing when the fight is won are saved. A timeout leaves them standing and saves none.

## 11. Player-count scaling

Each fight has a **Threat budget** spent on monsters (reference threat values in 9.1). Base budget at 1 player, Fathom 0: **23 threat**, 35% present at the start, the rest surfacing over Bells 1 to 12.

| Players | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Threat budget × N | 1.0 | 2.0 | 3.0 | 4.0 | 5.0 | 6.0 |
| Elite and boss HP × (0.5 + 0.5N) | 1.0 | 1.5 | 2.0 | 2.5 | 3.0 | 3.5 |
| Elites in the standard encounter | 0 | 0 | 1 | 1 | 2 | 2 |
| Monsters on the board at once, max (8 + 3N) | 11 | 14 | 17 | 20 | 23 | 26 |
| Active Wellsprings | 2 | 2 | 3 | 3 | 4 | 4 |
| Arena (walkable hexes) | 70 | 70 | 95 | 95 | 120 | 120 |
| Solo extras | HP × 1.25, Last Breath | | | | | |

Solo at Fathom 0 has two levers of its own, both off: `solo_f0_hp_percent` replaces the × 1.25 hero HP when set (−1 keeps × 1.25), and `solo_f0_last_breath` set to false takes Last Breath away. Neither applies at Fathom 1 or above, or to a party.

Per-hero threat stays at 1.0 at every party size. Parties still gain Duets, layered statuses from several classes and Turnabouts, and elites and larger arenas are added on top, which keeps a 4-player fight at 70 to 95 s. When the board is at its monster cap, extra threat waits and surfaces as monsters die. Encounter rule: no single hero should face more than 3 live intents at once at Fathom 0.

## 12. Player-chosen difficulty

### 12.1 Fathom (party level, 0 to 8)

Chosen by the party before each fight, purely as the players' choice: the game makes no suggestion, and nothing about it depends on Renown or unlocks (see [vision](../vision.md#progression)).

| Per Fathom | Effect |
|---|---|
| Every level | +10% threat budget, +10% monster HP, +15% rewards |
| At Fathom 2, 4, 6, 8 | +1 damage on every monster intent |
| From Fathom 1 | **Leviathan Surge** every 6 Bells (Bells 6, 12, 18 and so on): the canal declares a Slow **Dread** marked 7-hex flower centred on each hero not already targeted by a Dread intent, 8 damage |

### 12.2 Omens (party, harder; each +20% rewards)

- **Quick Bells:** the Bell rings every 3.5 s (105 ticks); the half-Bell falls 53 ticks after it. This is the only timing that is not a multiple of 0.5 s.
- **Spring Tide:** one extra Wellspring.
- **Hungry Tide:** monsters that took no damage since the last Bell heal 2.
- **Sticky Blanks:** a waiting Blank rerolls 1 s later.
- **Sealed Graves:** no Revive; Downed heroes become Lantern Ghosts at once. Ghosts still rekindle at the next wave's breather.

### 12.3 Easings (party, gentler; each −20% rewards)

- **Gentle Fire:** hero cards deal half damage to allies and apply no harmful status to them.
- **Steady Clock:** the whole game runs at 80% speed (Bell every 5 s real time).
- **Long Tray:** faces last 12 s.
- **Second Wind:** Revive channel takes 1 s and restores 10 HP.

### 12.4 Burdens and Boons (one player, personal)

Lets mixed-skill groups play together. Each affects only that player and that player's reward share.

- **Heavy Hands** (burden, +25%): your cooldowns are 15% longer.
- **Bad Luck** (burden, +25%): the last face of each of your dice counts as a Blank.
- **Glass** (burden, +25%): your max HP is 30% lower.
- **Light Load** (boon, −25%): your cooldowns are 15% shorter.
- **Thick Skin** (boon, −25%): your max HP is 30% higher.

## 13. Co-op bonuses

- **Volley:** when 2 or more of one hero's Arts or Calls resolve within 1.5 s of each other and every one of them hits at least one shared unit, the Volley pays: the 2nd card deals ×1.25 damage and healing, and the 3rd and later cards ×1.75. A card that misses the shared unit ends the Volley and gets no bonus. A badge on the shared target shows the Volley building (×1.25, then ×1.75).
- **Duet:** when two different heroes' cards hit the same monster within 1.0 s of each other, the second hit deals +2 damage. Duets stack with Volleys.
- **Layered statuses:** there are no element combos. Each status covers one thing a monster does ([elements](elements.md)), and statuses never interact, so the party's payoff is stacking one status and layering different ones on the same monster: one hero Salts the big hitter, another Curdles it, a third Blots its aim. Every element is owned by 1 to 3 classes, so a mixed party carries more kinds of status than any one hero.
- **Turnabout:** section 6.3.

## 14. Act now or wait: the clock economy

Every hand slot and dice group trades **reaction** against **throughput**.

**Waiting costs throughput.** A ready card that sits in its slot for I seconds costs I / C plays from that slot, where C is the card's cooldown. Over a 90 s fight, a slot cycling 4 s cards can play at most 23 cards.

**Acting early costs reaction.** Telegraphs are declared on the Bell and resolve on the next one. A card played t seconds after a Bell locks its slot until t + C. To answer the telegraphs declared on the next Bell a hero needs about 1 s to aim, so the slot must unlock by 7 s after the current Bell, and even then the card it draws is unknown.

| Card cooldown C | Latest play after a Bell whose slot is back for the next Bell's telegraphs | Same, if the play was an Answer (C / 2) |
|---|---|---|
| 3 s | Within 4.0 s (any time) | Any time |
| 4 s | Within 3.0 s | Any time |
| 5 s | Within 2.0 s | Any time |
| 6 s | Within 1.0 s | Within 4.0 s |
| 8 s | Misses the next Bell | Within 3.0 s |
| 12 s | Misses the next two Bells | Misses the next Bell |

**The Tray adds a second clock:** faces last 8 s, so a roll made early feeds this window and the next. With a 5 s dice group, a hero who rolls immediately every time has about 1.6 rolls' worth of faces alive at once, which is what lets the Kitchen Witch's three-ingredient recipe (Force, Motion and Ward) come together on about 54% of Trays with the Satchel's roll (20% on a single Pantry roll).

### 14.1 Expected-value check: locked slots and play styles

This check isolates timing in damage terms and leaves out Dread intents, guards, statuses and drawbacks; section 14.3 adds them. A Monte Carlo model (30 seeds of 900 s each) of one hero against 1.2 answerable threats per Bell, each dealing 6 damage if unanswered. Cards are worth 0.7 × cooldown (Rites half), Answers are worth 1.5× and refund half the cooldown, an opening (Exposed, Duet or combo) appears about every 4 s for 2 s and makes a card worth 1.5×, and Volleys pay ×1.25 / ×1.75. HP lost counts double, because HP is what loses fights. Five play styles:

- **spam:** play every card the moment it is ready.
- **keep 1:** play freely but keep 1 ready card for Answers; dump into openings.
- **batch:** hold until 3 cards are ready, an opening appears or a telegraph is 1.5 s from landing, then fire them together on one target (shared target found 80% of the time).
- **careless hold:** batch to 3 but ignore telegraphs and pick targets badly (shared target 30%).
- **hold:** play only to answer telegraphs or into openings.

| Class shape | Style | Plays per s | Slots locked | Threats answered | Volleys per min | HP lost per s | Net value per s |
|---|---|---|---|---|---|---|---|
| Fast: hand 4, 3.5–5 s Arts, 2 keepsakes | spam | 0.77 | 100% | 78% | 0.0 | 0.40 | 3.32 |
| | keep 1 | 0.73 | 92% | 85% | 0.0 | 0.27 | 3.64 |
| | **batch** | 0.70 | 91% | 82% | 2.7 | 0.31 | **3.74** |
| | careless hold | 0.58 | 89% | 0% | 1.3 | 1.76 | −0.50 |
| | hold | 0.65 | 82% | 82% | 1.6 | 0.32 | 3.53 |
| Medium: hand 5, mixed deck | spam | 0.86 | 100% | 77% | 0.0 | 0.42 | 3.63 |
| | keep 1 | 0.83 | 94% | 84% | 0.0 | 0.29 | 3.95 |
| | **batch** | 0.80 | 92% | 80% | 2.7 | 0.36 | **4.02** |
| | careless hold | 0.69 | 91% | 0% | 1.4 | 1.75 | 0.00 |
| | hold | 0.75 | 86% | 83% | 1.5 | 0.30 | 4.01 |
| Slow: hand 6, 4–5 s Arts, 10–12 s Rites and Calls, 1 keepsake | spam | 0.89 | 100% | 78% | 0.1 | 0.39 | 4.74 |
| | keep 1 | 0.86 | 95% | 86% | 0.1 | 0.26 | 5.17 |
| | batch | 0.83 | 93% | 82% | 3.4 | 0.33 | 5.29 |
| | careless hold | 0.72 | 92% | 0% | 1.6 | 1.79 | 0.82 |
| | **hold** | 0.77 | 86% | 84% | 1.9 | 0.27 | **5.34** |

What the check shows:

- **Firing everything at once is never best.** Spam trails the best style by 11 to 13% in every class shape.
- **A planned batch is the best or joint-best style**, and for slow hands a reactive hold that saves cards for openings is just as good. The top three styles sit within 2 to 7% of each other, so reading the board matters more than a fixed rule.
- **A careless hold is the worst choice by far.** It ignores telegraphs, so it takes four to six times the damage, and half its batches miss the Volley.
- **Hand size must follow card speed.** Given 6 slots, a fast deck plays about 1.2 to 1.3 cards per second, far above the target; given 4 slots, a slow deck's slots are locked 88% of the time even when holding. Classes built on short cards get small hands and classes built on long cards get large ones, aiming at 0.7 to 0.9 plays per second. Within that, hand size is also the main damage lever (section 14.2): the Notary has a small hand because its keepsake is strong.
- **The Answer refund and the Volley are both load-bearing.** Without the Answer refund, spam comes within 2% of the best style; without the Volley, keep 1 is the only good style and batching is pointless.

### 14.2 Expected-value check: clear time and damage taken

Each class's damage rate is estimated as 0.93 × (the keepsakes' damage per second of cooldown + the other slots × the starter deck's damage per second of cooldown), counting expected Force, summon lifetime damage and Rites at their damage value. Fight DPS is that capacity × 0.75 for travel, dodging and idle time, × 1.10 for planned Volleys. The solo standard encounter is 106 HP.

| Class | Hand | Capacity DPS | Fight DPS | Solo clear |
|---|---|---|---|---|
| Kitchen Witch | 5 | 2.30 | 1.90 | 56 s |
| Lamplighter | 4 | 2.27 | 1.87 | 57 s |
| Lockkeeper | 5 | 2.33 | 1.92 | 55 s |
| Notary of the Deep | 4 | 2.04 | 1.68 | 63 s |
| Bellringer | 6 | 1.98 | 1.64 | 65 s |
| Stoker | 4 | 2.34 | 1.93 | 55 s |
| Affineur | 5 | 2.10 | 1.74 | 61 s |
| Scrap Shepherd | 5 | 2.32 | 1.92 | 55 s |
| Underwriter | 6 | 1.97 | 1.62 | 65 s |
| The Half-Drowned | 4 | 2.26 | 1.86 | 57 s |

- **Solo:** every class lands in 55 to 65 s. Monsters surface until 48 s, so no class can finish much before about 52 s whatever its damage.
- **4 players:** the 4-player encounter is about 126 threat and 610 HP (section 16.7). Party DPS is about 4 × 2.2 capacity × 0.86 (the share of capacity the baseline simulation measured in parties) ≈ 7.6 plus about 0.5 from support, so an average party clears in about 75 s, and slow support-heavy parties in about 90 s. Target 70 to 95 s.
- **Damage taken:** the baseline simulation measured 3 to 9 HP per solo fight. Monster damage is now about 1.55× higher, fights about 1.4× longer, the encounter 1.3× larger, and class Moves, which all cost something, remove about a quarter of free dodges (about ×1.3). That multiplies damage taken by about 3.7: **about 16 HP per solo fight on average**, about 10 for the most evasive classes and about 26 for the Stoker after Banked Coals. Target 15 to 25.
- These are expected-value estimates. The balance simulation must confirm them with the per-card hand model before any further tuning.

### 14.3 Expected-value check: firing on ready against skilled play

A whole-fight Monte Carlo model (1,000 seeds per row) of one hero with a medium hand of 5 against the standard encounter. Ordinary intents arrive at about 0.8 per Bell and Dread intents as in section 6.4. The two bots are the `asap` and `batch` bots of section 16.3. In this model the asap bot answers about 30% of threats by luck, hits a guarded monster on about 13% of its plays and pays drawbacks blind; the batch bot answers 70 to 80% of threats, rarely hits a guard and times its drawbacks.

| Fathom | Bot | Wins | Wins with 25%+ HP left | HP lost | Clear time | Times Staggered |
|---|---|---|---|---|---|---|
| 0 | asap | 14% | 3% | 36 | 68 s | 2.8 |
| 0 | batch | 100% | 85% | 13 | 51 s | 0.6 |
| 1 | asap | 5% | 1% | 38 | 72 s | 3.4 |
| 1 | **batch** | **98%** | 77% | 16 | 55 s | 1.0 |
| 2 | asap | 1% | 0% | 40 | 75 s | 3.3 |
| 2 | batch | 93% | 59% | 19 | 59 s | 1.2 |
| 3 | asap | 0% | 0% | 40 | 80 s | 3.4 |
| 3 | batch | 88% | 49% | 22 | 64 s | 1.5 |

HP lost counts Last Breath, so a hero can lose more than their maximum HP before falling.

- **The target holds with a wide margin.** At Fathom 1 the asap bot wins about 5% of fights and almost never with a quarter of its HP left; the batch bot wins 98%. At Fathom 2 and 3 the batch bot still wins 88 to 93%.
- **Without these rules firing on ready works.** With Dread, guards and drawbacks all removed, the same model gives the asap bot 96% wins at Fathom 1 (15.6 HP lost) and the batch bot 100% (3.4 HP lost).
- **Which rules make the gap**, removing one at a time at Fathom 1: without drawbacks the asap bot wins 33%; without guards 30%; without Dread 9%. Drawbacks and guards do most of the work because they cost the blind player on every play; Dread decides the close fights.
- **Clear time:** the batch bot clears in 51 to 55 s at Fathom 0 to 1, a little under the 55 to 65 s target, because status damage and the drawback budget add about 10% damage. If the simulation confirms clears under 55 s at Fathom 0, lower the drawback budget bonus (section 16.3) before touching anything else.
- **Moves** (section 3.1) are modelled only as a dodge chance; their costs come on top and fall harder on the asap bot, which spends Motion faces in sockets instead of keeping them to move.
- This is an abstract model of the earlier dice and status rules; the per-card simulation with `--bot asap` and `--bot batch` must confirm it on symbol dice and independent statuses.

**Measured in telemetry:**

- **Locked share:** share of fight time hand slots spend locked. Target 85 to 93% for skilled players. Near 100% means spamming; under 80% means hoarding.
- **Coverage:** share of intents aimed at a hero where that hero had a ready answer (a ready card that would be an Answer, a ready Move, or a Motion or Ward face). Target 80%+ at Fathom 0.
- **Answer rate:** share of plays that were Answers. Expected 15 to 30%.
- **Expired faces:** faces lost to expiry or overflow. Target under 20% of faces rolled.
- **Blind costs:** Riposte and Barnacle reflections taken, and drawbacks paid in full (Jam on a ready slot, Kick into a telegraph, Enrage on a survivor). Skilled players pay under a quarter of the drawbacks they play.

## 15. Worked examples

### Example A: solo Lockkeeper, act now

Bell 0 (t = 0.0). Two intents: Lamprey #1 aimed line of 3 through the Lockkeeper's hex (6 damage); Spawnling #2 adjacent to the west (4 damage). The canal is two hexes west.

- t = 0.3: roll Sluice (5 s, ready at 5.3). Faces: `force x2` (Copper die), Ward (Copper die), Motion (Grapnel die).
- t = 0.8: play **Open the Sluice** west (Arts, 4 s) with the Motion face in its [M] socket, so the push is 2, and its **Kick 1** shoves the Lockkeeper 1 hex east, which the aiming preview showed was clear. The Spawnling takes 1 damage for the first hex and is shoved into the canal, where it drowns. It had a live intent on the Lockkeeper, so this is an **Answer**: the slot unlocks after 2 s, at 2.8, and draws a new card. The Lockkeeper keeps the Brine face for later.
- t = 1.2: **Lock Swim** 2 hexes south along the street (Move, 2.5 s, ready at 3.7) to leave the Lamprey's line, which comes from the north-east. Its **Jam 2** locks the next hand slot until 3.2; that slot holds a Rite the Lockkeeper does not need before the Bell, so the jam costs nothing.
- Bell 1 (t = 4.0): the Lamprey hits an empty line. New intents appear. The Sluice slot has held a fresh card since 2.8 and the dice are back at 5.3. Had the Lockkeeper pushed at t = 3.5 instead, the slot would still have unlocked in time (5.5), but the Move would have come too late to clear the Lamprey's line before the Bell.

### Example B: two players, Notary and Affineur, Turnabout

Bell 3 (t = 12.0). Lamprey #1 aims a line of 3 at the Affineur. A Choir Singer stands one hex beside that line.

- t = 12.4: Notary plays the keepsake **Amend the Clause** and rotates the Lamprey's aim 60° onto the Singer.
- Bell 4 (t = 16.0): Lamprey #1 hits the Singer for 6 + 2 (amended) = 8, pushing it 1; the Singer survives on 2. **Turnabout**: both heroes gain a `force x2` face, and the Notary gains a second from Amend the Clause. The Singer's own marked intent (#2) still resolves where it was drawn: the Affineur had already stepped clear.
- t = 16.5: Affineur selects **Bowl**, clicks the new `force x2` face into its [F] socket and fires: the wheel rolls 3 hexes into the Lamprey for 4 + 3 + 4 = 11 damage and Curdles it.
- t = 16.9: Notary plays **Quill Flick** (Arts, 3.5 s, 1 damage at range 3) on the same Lamprey 0.4 s later with no face: 1, **Duet** +2, for 3. The Lamprey (14 HP) falls. Its new intent was aimed at the Affineur, so the kill is an Answer and the Quill Flick slot unlocks after 1.75 s.

### Example C: three players, the Stoker's valve and the cost of waiting

Bell 7 (t = 28.0). The Stoker's Boiler is at 7. Two Drowned Citizens and the Kitchen Witch are adjacent to the Stoker. Both Citizens' intents target the Kitchen Witch for 6 each.

- Option 1, act now: at t = 28.3 the Stoker plays **Blow the Valve** (Calls, 8 s): 7 damage to every adjacent unit. The Citizen already on 6 HP dies; the other (9 HP) survives on 2 and its intent stays. The Kitchen Witch takes 7, of which 3 is absorbed by Rind.
- Option 2, wait: the Kitchen Witch makes her **Butter Glide** at t = 28.6, paying with a Ward face: she lays 3 hexes of butter away from the Citizens and glides to the far end. The Stoker fires at t = 29.0. The Citizens take the same 7 each, the Witch takes nothing. Waiting cost 0.7 s of an 8 s slot, under a tenth of a play, and saved 4 HP of friendly fire.
- Either way the vent kills a Citizen whose intent targeted the Witch, so the play is an Answer and the Valve slot unlocks after 4 s instead of 8.
- The right call depends on whether the Witch has a Ward face; the Tray shows that to the whole party.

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
| Gloam Bell (Old Gloam only, section 2.3) | period 8/3 Bell; first toll 0.5 Bell after the boss's first Bell; a toll within 0.5 s of a game Bell rings 0.5 s after it; minimum warning 0.5 Bell |
| Old Gloam party scale | p is the players alive at fight start. Toll Ring: 1 / 2 / 3 / 4 rings for p = 1 / 2–3 / 4–5 / 6. Each Clapper Swing hits ceil(p/2) heroes. Each toll spawns 1, 2, 4, 7, 8, 10 adds for p = 1 to 6, at most 4 + 4p alive. The open wells take the first of a toll; the rest of that toll surface on the nearest free hex. Adds other than the boss have +0 / 0 / 150 / 300 / 350 / 400% HP. A Toll Ring or Clapper Swing that catches 2 or more heroes spawns 1 extra Spawnling, one per hit, still inside that cap. Adds reach their attention threshold floor((p − 1) / 2) Bells sooner than at 1 player |
| Telegraph pulse warning | final 1.0 s |
| Projectile step ([projectiles](projectiles.md)) | 0.5 Bell (2.0 s) per hex, at 0.25 and 0.75 of each Bell; range 6; front-hex pulse in the final 0.5 s before a step |
| Projectile limits | 3 per shooter; 2 + N monster shots on the board; 2 live hero shots per hero; at most 1 + N shooters alive |
| Projectile grace step | a hero put in a front hex by a monster's push, pull, skid or leap, or by another hero's pull: that projectile holds 1 step |
| Dread damage (Fathom 0) | Dredger Undertow 9, Abbess flower 10, Leviathan Surge 8 |
| Dread warning | Slow (8 s), or 4 s for an elite's Standard Dread |
| Stagger | locked slots and dice groups +2.0 s; ready slots lock 2.0 s |
| Brace | 4+ Ward when a Dread intent resolves: half damage, no Stagger |
| Dread per hero | at most 1 live at a time |
| Bot aim time (for coverage maths) | 1.0 s |
| Moves | per class, section 16.9 (cooldown 2.5 to 4.0 s plus a cost) |
| Routine length | 2 to 4 steps; fodder 2, soldiers 2 to 3, elites 3 to 4, bosses 3 to 4 per routine |
| Routines per monster | 2 to 4 (per phase for a boss); the first has no conditions |
| Routine tell | pose held 0.6 s, plus a sound, when step 1 is declared |
| Routine wait limit | a routine whose next step has waited 2 Bells in a row for the attention cap ends |
| Winded | quiet step; the monster gains Corroded 2 (+2 damage taken per hit, fading 1 per Bell) |

### 16.2 Dice

Faces per die type are in [dice](dice.md#2-die-types).

**Dice group cooldowns:**

| Group | Dice | Cooldown |
|---|---|---|
| Starter bag (every hero) | 2 Cog | 3.7 s |
| Kitchen Witch, Pantry | 3 Moon | 5.0 s |
| Lamplighter, Wick | 2 Brass, Fork | 5.0 s |
| Lockkeeper, Sluice | 2 Copper, Grapnel | 5.0 s |
| Notary, Seal | 2 Moon, Brass | 5.0 s |
| Bellringer, Carillon | 3 Brass, Clockwork | 6.0 s |
| Stoker, Firebox | 2 Witchbone, Cog | 5.0 s |
| Affineur, Cellar | 2 Copper, Poppet | 5.0 s |
| Scrap Shepherd, Flock | 3 Cog, Copper | 6.0 s |
| Underwriter, Ledger | 2 Bent Coin, Moon | 5.0 s |
| Half-Drowned, Undertow | 2 Witchbone, Bent Coin | 5.0 s |

**Face and Tray values:**

| Parameter | Value |
|---|---|
| Tray size | 6 faces (Kitchen Witch 8) |
| Face lifetime | 8.0 s |
| Overflow | oldest face discarded |
| Symbols | common `force`, `motion`, `ward`, `spring`; rare `hook`, `fork`, `poppet`, `key`; `blank` ([dice section 1.1](dice.md#11-symbols)) |
| Force step on "+ per Force" damage sockets | +2 damage per Force |
| Basic uses | Charge +1 main number per Force on the next card (max +3) / Step: Move now, free / Cover +2 Ward per Ward / Wind −1 s on a locked slot or the Move per Spring / Haul: pull nearest monster within 3 by 1 / Spark: 1 damage to nearest monster within 2 / Stand-in: 3 Ward to the lowest-HP hero within 4 / Pick: nearest guarded monster within 3 loses its guards until the next Bell |
| In a card | Hook pull 1 / Fork half damage, rounded up, to the nearest other monster within 2 / Poppet 3 Ward to the hero nearest the target / Skeleton Key ignore Riposte, break Barnacle |
| Blank | waits on its die; rerolls (0.5 s tumble) once every other face of its roll is spent |
| Bright face | a rare symbol, or a count of 2+ of one common symbol ([dice section 1.3](dice.md#13-bright-faces)) |
| Doubles (2 identical bright faces in one roll) | they weld into one face with both faces' symbols |
| Jackpot (3 identical bright faces in one roll) | all three weld; that dice group's next cooldown skipped; for a bag, at most once per Bell |
| Bag size | 1 to 3 dice; no limit on bags held |
| Bag cooldown | starts when all the bag's faces are spent and no Blank waits; each bag's own, 2.5 to 9.0 s, set at generation (median about 6 s for Hedge down to 4 s for Aetherbound) |
| Extra bags in combat | +10% card cooldowns per bag beyond the first, additive |
| Face odds | every face of a die equally likely; no weights |
| Bag value and rarity | value = useful symbols per second in Force units; hidden score: points = (score − 1000) / 10, each point +1% value, starter bag 1310; score ~ normal(1350 + 100 per Night, sd 300); classes Hedge, Tinkered (1400), Hexed (1650), Gilded (1850), Aetherbound (2050), Eldritch (2400) ([dice 8](dice.md#8-bag-generation-and-rarity)) |
| Sink cards | base 3 + 1 per Force on the faces taken; about 1 card in 8 |
| Bot socket fill priority | Needs sockets first; most Force; rare face before an equal plain one; nearest to expiry |

### 16.3 Cards, hand and deck

| Category | Cooldown range |
|---|---|
| Arts | 2.5 to 6.0 s |
| Rites | 6.0 to 12.0 s (max 2 running per hero; durations 1 to 4 Bells) |
| Calls | 6.0 to 16.0 s (summon caps per card, below) |

| Parameter | Value |
|---|---|
| Hand size | 4 to 6 slots by class (class overview), keepsake slots included |
| Keepsakes | 0 to 2 per class; each has its own slot and returns after its cooldown |
| Slot lock | the played card's cooldown, +10% per bag held beyond the first (additive) |
| Answer | slot lock is half the card's cooldown |
| Volley | 2+ Arts or Calls from one hero within 1.5 s, all hitting a shared unit: 2nd card ×1.25, 3rd and later ×1.75 (damage and healing) |
| Drawbacks | Enrage +3 on the target's next intent; Jam N; Kick N; Spoil N; Recoil N; Exhaust 1 die for 1 roll; Corruption +N; Backfire N; any of Kick, Recoil, Jam and Spoil fused (section 5.8); max 2 per card |
| Unlock | the slot draws the top card of the deck at once |
| Fight start | shuffle the deck; every non-keepsake slot draws |
| Reshuffle | discard becomes the new deck when a draw is needed and the deck is empty |
| Starting deck | 10 cards (keepsakes not counted) |
| Deck size limits | min 8, max 20 (keepsakes not counted) |
| In-fight deck choices | none |
| Target plays per second (keep-1 play) | 0.8 to 0.9 |
| Draft after each fight | choose 1 of 3 cards from the hero's unlocked pool, or 1 of 2 dice rewards (a new generated bag with its hidden score and rarity class, [dice 8](dice.md#8-bag-generation-and-rarity), or a face etching on a die in one of the hero's bags), or Patch Up, or skip; Night 1 opens these kinds one fight at a time ([the First Night](../campaign/first-night.md#36-rewards-between-fights)) |
| Draft offer | 3 cards of random categories, never a duplicate of a keepsake |
| Workshop | after fights 2 and 4 of each night (every 3rd wave in endless): remove 1 card **or** upgrade 1 card |
| Upgrade | the card's listed upgrade, else one of: +1 base damage, −0.5 s cooldown, +1 Bell duration, +1 range |
| HP between fights | HP carries from fight to fight within a night. After each won fight every hero heals 30% of max HP, rounded up and capped at max; a Ghost (0 HP) returns at that same 30% (`fight_heal_percent`) |
| Patch Up | in the reward pick, instead of a card, bag or etching: heal 40% of max HP, rounded up and capped (`patch_up_heal_percent`) |
| New night | decks reset to the class starter deck and every hero returns to full HP; permanent unlocks stay. Endless also resets HP at each Workshop (every 3rd wave) |
| Bot `asap` | Every tick: roll every ready dice group; play every ready card at once in slot order, each at the nearest legal target (attacks: the monster in range with the lowest HP; support: self, then the nearest ally), with sockets filled by the bot priority (section 16.2); use Ward faces for Cover at once; make the Move only to leave a telegraph. It ignores guards, drawback previews and ally outlines. Movement and dodging otherwise follow the batch bot, so the bots differ only in what they play and when. |
| Bot `batch` (the play rule) | 0. Never hit a monster in Riposte with a card; hit a Barnacle shell only with a hit or Volley that breaks it, or to chip it when no unguarded monster is within 3. 1. Dread first: answer it with a card, else a Move or Motion face if one is ready, else brace with Ward faces; while a Dread intent targets the hero, keep Ward and Motion faces out of optional sockets. While standing in a Dread that the Move can still leave, play no cards (any card would Grip the hero, section 6.4); after 2 Bells of this, play anyway. Keep Ward cards for bracing while a monster that can cast Dread is on the board. If no monster has lost HP for 4 Bells, close in through telegraphs, past the range it usually holds. When no legal Move gets closer, it still takes one, so a ride that rolls the wrong way does not leave the hero standing until the fight times out. 2. Play any card that would be an Answer to a live intent on the hero, and play every ready card that would get the Answer bonus (section 5.3) into a telegraph the bot has seen, before it lands, instead of holding it for the Volley. 3. Play into openings: an Exposed target, a Duet window, or a detonator onto a primed target. 4. Otherwise hold until 3 Arts or Calls are ready or a telegraph on the hero is 1.5 s from landing, then fire them together as a Volley on one shared target. 5. Play a drawback card only when it costs nothing, as the aiming preview reports it (section 5.8: jammed slot already locked, clear Kick path, Spoil faces within 2 s of expiry or none, Enraged target dies to this card or to the ready Arts and Calls together, Recoil covered by Ward, gauge with room for Corruption; Exhaust always costs); after 4 s waiting, play it anyway if the hero is above half HP. A held drawback card still joins a Volley fired under step 4. A Ward or Rind card that shields a hero standing inside a telegraph the bot has seen is played at once, its drawback included. 6. Rites as soon as drawn unless the same Rite is running. 7. Roll dice groups when ready unless the roll would push out faces a ready card needs. |

**Starter decks for simulation:** 2 copies of each non-keepsake signature card, then placeholders added in this order until the deck has 10 cards: Jab, Jab, Lunge, Brace, Construct, Heavy Swing, Keen Eye, Brass Hound, Second Wind, Flash Powder.

**Damage budget for new cards:** a single-target Arts card deals about **0.75 total expected damage per second of cooldown, counting Force**. A drawback raises that budget: **+15%** for Kick 1, Jam 2, Spoil 1 or 2, Recoil 1 and Corruption +1; **+30%** for Enrage, Jam 3 or more, Recoil 2 or more, Exhaust and Corruption +2. A card's two drawbacks add. An [F] socket at +2 damage per Force adds **+1.7 expected damage** (it is filled about 60% of the time, by a face with about 1.4 Force), so a 5 s card with an [F] socket has a base of about 2. A rare symbol on the filling face is a bonus on top and is not budgeted. An area card deals about half that per unit hit. A summon counts its expected damage over its lifetime. A class's whole deck should average 0.45 to 0.65 damage per second of cooldown, utility cards counting as 0, so that hand size × deck rate lands near the class's DPS goal (section 14.2).

### 16.4 Signature card values

Range is in hexes. "Adj" means adjacent. Durations are in Bells.

| Class | Card | Category | Cooldown | Range / area | Base effect | Sockets | Drawback |
|---|---|---|---|---|---|---|---|
| Kitchen Witch | Ladle Lob | Arts | 3.0 | 1 unit, range 3 | 2 damage (0 to allies); **Milk or Cheese**, chosen at play; butters the target hex | [M]: range 5; [F]: +2 per Force | none |
| Kitchen Witch | Simmer | Rites | 10.0 | Cauldron on adj hex, 6 HP, 3 Bells | Each Bell: adj allies heal 2 and gain 1 `ward x1` face | [S]: +1 Bell | Spoil 1 |
| Kitchen Witch | Three-Course Supper | Calls | 12.0 | Radius 2 | **Milk and Cheese.** Allies heal 4; monsters take 4 damage, Curdled and Lulled | needs [F], [M], [W] (the three ingredients) | Spoil 2 |
| Lamplighter | Light a Lamp | Calls | 10.0 | Empty hex, range 3; lamp 4 HP, 4 Bells, max 3 | **Gaslight.** Place: 1 damage to each adjacent monster. Each Bell: adj monsters Exposed | [F] 2+: lamp 8 HP; [M]: range 3 + 2 per Motion; [S]: +2 Bells | none |
| Lamplighter | Arc the Wick | Arts | 4.0 | Line you–lamp or lamp–lamp, max 6 hexes | **Gaslight.** 1 damage to every unit on the line; monsters Exposed | [F]: +2 per Force; [W]: allies on the line take no damage | Jam 2 |
| Lamplighter | Pilot Flame | Rites | 8.0 | All lamps, 2 Bells | **Steam.** Lamp radius 2; +1 Pressure per Bell to monsters in radius | [S]: +1 Bell | Recoil 1 |
| Lockkeeper | Open the Sluice | Arts | 4.0 | Line of 4 from you | **Brine.** Push every unit 1 along the line; 1 damage per hex moved; monsters Salted; a non-Canal-born unit pushed 2+ hexes is knocked down (its live intent is cancelled) | [M]: +1 push each; [W]: allies on the line are not pushed or damaged | Kick 1 |
| Lockkeeper | High Water | Rites | 10.0 | 3 connected street hexes beside canal, 3 Bells | Hexes become canal; occupants treated as pushed in | [F] 2+: 5 hexes | Exhaust (a Copper die) |
| Lockkeeper | Rusted Lock Gate | Calls | 12.0 | 2 adj hexes; 10 HP, 4 Bells | **Rust.** Blocks; units bumped into it +1 Bump damage; monsters bumped into it Corroded 1 | [F] 2+: Corroded 2; [S]: +2 Bells | none |
| Notary | Quill Flick | Arts | 3.5 | 1 unit, range 3 | **Ink.** 1 damage, Blotted | [F]: +2 per Force; [S]: −2 s lock | none |
| Notary | Amend the Clause | Arts | 5.0 | 1 monster, range 4 | **Ink.** Blotted, rotation 60° either way; the amended intent deals +2 damage to every monster it hits; if it hits a monster, the Notary gains a `force x2` face. If no other monster stands in that aim, the hit lands on the monster that made it for 50% damage, rounded down. The redirect grants Ward 3 until the next Bell and heals 4 when the intent resolves | [F] 2+: up to 120° and the target is Exposed | Enrage (the Blotted monster) |
| Notary | Binding Contract | Rites | 12.0 | 2 monsters, range 4, 2 Bells | **Brine.** Damage to one is dealt to the other (no chains); both Salted | needs [Any]: +1 to each shared hit per Force, +2 range per Motion, 2 Ward per Ward, +1 Bell per Spring | Jam 3 |
| Notary | Countersigned | Calls | 10.0 | Any 2 intents | Swap order numbers, or swap hexes of 2 marked intents | needs [F], [M] | Recoil 2 |
| Bellringer | Toll | Arts | 3.5 | Radius 2 | 2 damage and Knell 1 to every monster (Knell fades 1 Bell after the last Toll) | **Milk**, [W]: Lulled; [F] 2+: radius 3; [M]: centred up to 1 hex away per Motion | none |
| Bellringer | Change-Ringing | Rites | 12.0 | Allies within 3 and self, 2 Bells | Cooldowns tick 1.25× as fast | **Gaslight**, [F] 2+: next Bell, monsters adj to allies Exposed; [S]: +1 Bell | Exhaust (the Clockwork die) |
| Bellringer | Early Bell | Calls | 12.0 | Global | Next Bell rings 2 s sooner (at once if due within 2 s) and is a Loud Bell (section 2.2) | [S]: 1 s sooner per Spring | Jam 2 |
| Stoker | Shovel | Arts | 5.0 | 1 adj unit | **Steam.** 2 damage, push 1; a monster gains Pressure 1 | [F]: +2 per Force; [M]: +1 push per Motion | Enrage |
| Stoker | Banked Coals | Rites | 10.0 | Self, 3 Bells | You take 1 less from each hit that is not your own. A hero within 1 takes 1 less from each such hit, and you take that 1 (Ward can absorb it; your own reduction does not). +1 extra Boiler per hit you take, and +1 Boiler per HP that hit costs you; **Rust:** each monster that damages you gains Corroded 1 | [W]: you and each hero within 1 gain 2 Ward per Ward; [S]: +1 Bell | none |
| Stoker | Blow the Valve | Calls | 8.0 | All adj units | **Steam.** Damage = Boiler, push 1, Pressure +2, Boiler to 0 | needs Boiler 4+; [F]: +1 Pressure per Force | Recoil 1 |
| Affineur | Roll Out a Wheel | Calls | 8.0 | Adj hex; wheel 8 HP, max 2, permanent | Lands for 2 damage to adj monsters; blocks movement and lines | [F] 2+: 12 HP | none |
| Affineur | Bowl | Arts | 5.0 | Adj wheel rolls up to 6 hexes | **Cheese.** Struck unit: 4 + hexes travelled damage; a struck monster is Curdled | [F]: +2 per Force; [M]: +1 hex of roll per Motion | Spoil 1 |
| Affineur | Aged Rind | Rites | 12.0 | 1 ally or self, range 3, 4 Bells | Rind +4, then +1 per Bell (max 8) | [W]: +2 Rind per Ward; [S]: +1 Bell | Exhaust (a Copper die) |
| Scrap Shepherd | Wind a Lamb | Calls | 4.0 | Adj hex; lamb 5 HP, 6 Bells, max 5 | **Rust.** Each Bell: move 1 toward nearest monster, nibble 1 damage + Corroded 1 | **Steam**, [F] 2+: bursts on death, 2 damage to adj units and 1 Pressure to adj monsters; [W]: +3 HP per Ward; [S]: +2 Bells | none |
| Scrap Shepherd | Whistle | Arts | 3.0 | All your lambs | Move up to 2 hexes in one chosen direction; each lamb Bump on an enemy deals it 2 damage | [M]: +1 hex each | none |
| Scrap Shepherd | Flocking | Rites | 10.0 | All lambs, 4 Bells | Lambs with 1+ adj lamb: no Bump damage, nibble 3 | **Rust**, [F] 2+: nibble Corroded 2 | Jam 1 |
| Underwriter | Adjust the Odds | Arts | 3.0 | Own or ally Tray, range 4 | Flip, Set or Gift 1 face, then collect: **Ink**, the monster nearest that Tray's owner, within 4 of them, takes 2 damage and is Blotted | [F]: +2 per Force; [M]: range 6; [S]: also a second face | none |
| Underwriter | Policy | Rites | 10.0 | 1 ally, range 4, 3 Bells | Once per Bell when hit: ally gains a `force x2` face, you gain a `ward x1` face | [W]: the ally gains 2 Ward per Ward now; [S]: +1 Bell | Exhaust (the Moon die) |
| Underwriter | Double or Nothing | Calls | 12.0 | 1 hero, range 4 | 50%: every Force face in their Tray gains 1 Force (max 3) and a monster within 4 takes 2 damage per Force gained; 50%: every Force face loses 1 Force (a `force x1` face is left as it is) | [S]: toss twice, keep better (75%) | tails: Recoil 2 |
| Half-Drowned | Grasp of the Deep | Arts | 5.0 | 1 unit in line, range 3 | **Ink.** Pull to adj hex, 2 damage, Blotted | [F]: +2 per Force; [M]: +1 range per Motion | Corruption +1 |
| Half-Drowned | Let It In | Rites | 6.0 | Self, 2 Bells | +2 Corruption; **Ferment:** your hits give monsters Proving 1 | [W]: 2 Ward per Ward; [S]: +1 Bell | none |
| Half-Drowned | Spore Bloom | Calls | 10.0 | Radius 2 | **Ferment.** Every monster gains Proving 2 and Blooms: at the next Bell, after Proving grows, it and every unit beside it take its Proving, which is removed | [F] 2+: +1 Proving | Corruption +2 |

**Class trait values:**

| Class | Trait value |
|---|---|
| Kitchen Witch | Tray 8 |
| Lamplighter | Placing a lamp deals 1 damage to each adjacent monster. Lamps Expose adj monsters every Bell |
| Lockkeeper | Canal push damage 0 to self; may stand in canal. Every second Lock Swim that ends in the canal costs 1 HP |
| Notary | Sees planned intents within 3 hexes. Redirecting an aimed intent grants Ward 3 until the next Bell and heals 4 when it resolves |
| Bellringer | Satchel cooldown −1.0 s at every Bell |
| Stoker | Boiler 0–10: +1 per damage taken. At 10: 6 damage to all adj, 3 to self, reset |
| Affineur | Immune to push and pull |
| Scrap Shepherd | Lamb cap 5; a killed lamb gives 1 Motion face. Running out of Bells does not. A downed or ghost shepherd gains none. |
| Underwriter | Interest: a Blank of yours that rerolls lands its face with 1 more of its first symbol (`force x1` lands as `force x2`) |
| Half-Drowned | Corruption 0–10, from cards and Drag Under; +1 Arts damage per 2 Corruption; at 4 or more, lose 1 HP at every Bell; at 10: aimed intent next Bell at the nearest enemy, 3 hexes, 6 damage to enemies only, then reset |

**Simulation placeholder cards.** Until each class has a full card pool, starter decks (section 16.3) are filled with these. Each has its own cooldown:

| Placeholder | Category | Kind | Cooldown | Effect |
|---|---|---|---|---|
| Jab | Arts | basic | 3.5 | 1 damage, range 2; [F]: +2 per Force |
| Brace | Arts | basic | 5.0 | Gain 4 Ward (braces against Dread); [W]: +2 more |
| Construct | Calls | basic | 10.0 | Summon, 6 HP, 3 Bells; each Bell 2 damage to 1 adj monster |
| Lunge | Arts | advanced | 5.0 | Move 1 hex (not your class Move), then 2 damage to an adj unit; [F]: +2 per Force |
| Heavy Swing | Arts | advanced | 6.0 | 3 damage to 1 adj unit, push 1; [F]: +2 per Force |
| Second Wind | Rites | advanced | 8.0 | 2 Bells: heal 1 at each Bell, −1 damage per hit taken |
| Keen Eye | Rites | advanced | 10.0 | 2 Bells: your hits deal +1 damage |
| Brass Hound | Calls | advanced | 10.0 | Summon, 8 HP, 3 Bells; each Bell move 2 and 2 damage to 1 adj monster |
| Flash Powder | Calls | advanced | 8.0 | Every unit within 2 hexes, allies included: 1 damage and Exposed |

### 16.5 Statuses and combat values

| Parameter | Value |
|---|---|
| Hero max HP | by class (overview); baseline 20 |
| Ward | removed every Bell; no cap |
| Rind | persists; max 8 |
| Statuses | land only on monsters; never interact; values in [elements](elements.md#statuses) |
| Corroded | +1 damage taken per stack; max 3; −1 stack per Bell |
| Salted | its attacks deal 1 less per stack to each hero hit; max 3; −1 stack per Bell |
| Pressure | 1 damage per stack at each Bell; max 4; −1 stack per Bell after the damage |
| Curdled | cannot move by its own action; 1 Bell per stack, max 3 |
| Lulled | delays each live intent 1 Bell; at most 2 Bells per intent |
| Blotted | turns each live aimed intent 60° per stack (max 3); held for the next one if none is live |
| Exposed | Riposte and Barnacle off, cannot submerge or hide; 1 Bell per stack, max 3 |
| Chilled | 1 Bell; cooldowns advance at half speed. An unanswered enemy telegraph applies it to every hero that telegraph hits |
| Proving | +1 per Bell; max 6; burst on death = stacks to each adj unit, allies included |
| Push into wall, building or unit (Bump) | 1 damage to both per hex of push remaining |
| Push or pull a canal-bound unit off the canal | stops on the last water hex; 0 Bump damage |
| Push off the map | stops on the last arena hex; 0 Bump damage |
| Push into canal | drowns non-Canal-born with max HP 6 or less; others 3 damage |
| Surfacing onto an occupied hex | 2 damage to the occupant |
| Volley | one hero's 2+ Arts or Calls within 1.5 s on a shared unit: ×1.25 on the 2nd, ×1.75 on the 3rd and later |
| Duet | 2 hits on one monster within 1.0 s by different heroes: +2 damage |
| Riposte | until the next Bell; hero card and Move hits deal 0 and no status; the hitter takes 2 |
| Barnacle N | shell absorbs first; a fully absorbed hit reflects 1; a hit of 4+, a push, pull, Bump or skid collision breaks it |
| Turnabout | a `force x2` face per hero, max 2 per hero per Bell |
| Downed bleed-out | 3 Bells |
| Revive | 2.0 s channel; returns at 6 HP |
| Lantern Ghost | Satchel bags at 2× cooldown, starting once the held roll is all gifted or dropped; held faces do not expire; can Gift faces, at most 1 face per roll to any one ally; sees a compact strip per ally (HP, dice groups ready or not, a need hint), with full detail (Tray faces, hand cards, exact cooldowns) on hover or click-to-pin |
| Ghost rekindle | at the start of the next wave's breather, 50% max HP (rounded down), cooldowns as they were; a Ghost from the final wave returns at 30% after the fight |
| Last Breath (solo) | once per fight; 8 HP, every dice group, hand slot and the Move ready, push adj 1 |
| Building hex HP | 12, not scaled by player count or Fathom |
| Building damage | the intent's damage plus Enrage; no Ward and no status |
| Building falls | at 0 HP the hex becomes street; a loss fells every building still standing |
| Buildings saved | building hexes still standing when the fight is won |

### 16.6 Enemy tiers

Three sample tiers for simulation. Move is hexes per Bell, taken at step 7 before declaring. Canal-born units can move through canal hexes.

| Tier | Monster | HP | Threat | Move | Intent | Damage | Speed |
|---|---|---|---|---|---|---|---|
| 1, fodder | Spawnling (Canal-born) | 5 | 1 | 2 | Aimed, 1 adj hex | 4 | Standard |
| 2, soldier | Lamprey (Canal-born), Barnacle 3 | 14 | 3 | 2 | Aimed, line of 3, push 1 | 6 | Standard |
| 2, soldier | Dredger (Canal-born), Barnacle 4 | 16 | 4 | 1 | Rake (aimed, line of 2) and Undertow (Dread, marked 7-hex flower centred on a hero within 3), played as routines | 4 / 9 | Standard / Slow |
| 3, elite | Bell-Jar Abbess | 24 | 6 | 1 | Slow Dread: marked 7-hex flower within 4 / Snap: aimed adj hex; Riposte at the Bell after her Snap. Played as routines | 10 / 5 | Slow + Snap |

Also used: Drowned Citizen (not Canal-born, 9 HP, threat 2, move 1, aimed line of 2, 6 damage; Riposte when no hero is in reach) and Choir Singer (Canal-born, 10 HP, threat 3, move 1, marked 3-hex cluster within 4, 4 damage). Night 1 uses the Brinebloat (Canal-born, 6 HP, threat 1, move 1, aimed adjacent hex, 2 damage, spawns with Proving 2), the Toll-Taker (not Canal-born, 8 HP, threat 2, move 1, aimed line of 4, 4 damage, push 1) and its boss, Old Gloam (90 HP at 1 player, scaled like an elite, three phases). Their data is in `data/enemies/`, and the tides and phase rules are in [the First Night](../campaign/first-night.md#3-the-night-1-arc).

**Simulation targeting:** each monster moves towards and targets the hero it can hit with the lowest current HP; if it can hit none, it moves towards the nearest hero. Marked intents pick the placement covering the most heroes. When two placements cover the same number, the one that covers more building hexes wins, then the one that takes fewer steps. A placement that covers no hero is not used just to hit a building. Elites and bosses Snap only as a step of a routine. Monsters choose routines by weight from the fight's seeded random stream (section 6.6); within a routine, each step targets by these rules unless it is marked same target, same facing or same hexes.

**Standard simulation encounter** (23 threat, 1 player): 7 Spawnlings, 3 Drowned Citizens, 1 Lamprey, 1 Dredger, 1 Choir Singer: 102 HP plus 7 shell, 109 in total. Larger parties scale the same mix by the threat multiplier, with Bell-Jar Abbesses added as in section 11 (each replacing 6 threat of the mix). 35% of the threat is present at Bell 0; the rest surfaces evenly over Bells 1 to 12, subject to the board's monster cap. Each standard arena defends a line of 3 building hexes on the rim behind the hero spawns.

### 16.7 Scaling and difficulty

| Parameter | Value |
|---|---|
| Base threat budget | 23 (1 player, Fathom 0) |
| Threat budget multiplier, N players | N |
| Monsters on the board at once | max 8 + 3 × N; the rest wait to surface |
| Elites in the standard encounter | 0 (1–2 players), 1 (3–4), 2 (5–6) |
| Elite and boss HP multiplier | 0.5 + 0.5 × N |
| Regular monster HP | not scaled by player count |
| Wellsprings | 2 (1–2 players), 3 (3–4), 4 (5–6) |
| Solo hero HP | × 1.25 |
| Solo, Fathom 0 only | hero HP × `solo_f0_hp_percent` / 100 instead of × 1.25 (default −1 keeps × 1.25); Last Breath only while `solo_f0_last_breath` is true (default true) |
| Fathom F (0–8) | threat × (1 + 0.10F), monster HP × (1 + 0.10F), rewards × (1 + 0.15F) |
| Fathom damage step | +1 damage on every monster intent at F = 2, 4, 6, 8 |
| Leviathan Surge | from Fathom 1, every 6 Bells: Slow Dread 7-hex flower on each hero not already targeted by Dread, 8 damage (+ Fathom damage step) |
| Omen: Quick Bells | Bell 3.5 s; rewards +20% |
| Omen: Spring Tide | +1 Wellspring; rewards +20% |
| Omen: Hungry Tide | undamaged monsters heal 2 per Bell; rewards +20% |
| Omen: Sticky Blanks | waiting Blanks reroll 1 s later; rewards +20% |
| Omen: Sealed Graves | no Revive (Ghosts still rekindle); rewards +20% |
| Easing: Gentle Fire | friendly damage × 0.5, no harmful ally statuses; rewards −20% |
| Easing: Steady Clock | game speed × 0.8; rewards −20% |
| Easing: Long Tray | face lifetime 12.0 s; rewards −20% |
| Easing: Second Wind | Revive 1.0 s, returns at 10 HP; rewards −20% |
| Burden: Heavy Hands / Bad Luck / Glass | cooldowns × 1.15 / the last face of each of your dice counts as a Blank / max HP × 0.7; personal rewards +25% |
| Boon: Light Load / Thick Skin | cooldowns × 0.85 / max HP × 1.3; personal rewards −25% |

Worked budget at 4 players, Fathom 0: 23 × 5.5 = 126.5, rounded to 126 threat: one Abbess (6 threat, 24 × 2.5 = 60 HP) plus 120 threat of the standard mix (about 4.6 HP per threat), about 610 HP in total.

### 16.8 Damage-per-second goals

**What counts:** HP removed from monsters per second of fight, credited to the hero who caused it. That includes summons, status damage, drownings (the victim's remaining HP), and monster-on-monster hits caused by a redirect (Blot, Countersigned, Binding Contract, pushes). **Support** is extra damage or healing the class enables in others: Exposed and Corroded bonuses, extra uses from Change-Ringing, Stars and faces handed over, and healing.

Bot assumptions: the `batch` bot (section 16.3), 1.0 s aim time, Fathom 0, no Omens or Easings, standard encounter. A class passes if its simulated mean lands within ±15% of the goal.

| Class | Solo DPS | 4-player DPS (own) | 4-player support goal |
|---|---|---|---|
| Kitchen Witch | 1.9 | 1.5 | 0.6 healing per second to the party |
| Lamplighter | 1.85 | 1.8 | 0.3 DPS from Exposed guards stripped |
| Lockkeeper | 1.9 | 1.9 | none |
| Notary of the Deep | 1.7 | 1.9 | none (redirected hits count as own) |
| Bellringer | 1.65 | 1.4 | 0.6 DPS from faster ally cooldowns |
| Stoker | 1.9 | 2.1 | none |
| Affineur | 1.75 | 1.7 | 0.4 damage per second absorbed by Rind on allies |
| Scrap Shepherd | 1.9 | 1.9 | 0.3 DPS from Corroded |
| Underwriter | 1.65 | 1.3 | 0.6 DPS from faces set and given |
| The Half-Drowned | 1.85 | 2.1 | none |

**Checks these goals imply:**

- Solo: 109 HP (102 plus 7 shell) at 1.65 to 1.9 DPS clears in 57 to 66 s. Target 55 to 65 s.
- 4 players: the mean 4-player own DPS is 1.76, so an average party removes about 7.0 HP per second plus about 0.5 from support, and clears 610 HP in about 81 s. Target 70 to 95 s.
- Damage taken: a solo hero at Fathom 0 should lose 15 to 25 HP over a fight, counting Ward and Rind absorption (the Stoker up to 30).
- Timing skill: at Fathom 1 and above, the `asap` bot loses most standard fights or ends them below 25% HP, and the `batch` bot wins 85% or more (expected values in section 14.3).

### 16.9 Moves

Each class has one Move. A Move is data: one resource per class, so new Moves need no new script unless they add a verb.

| Field | Meaning |
|---|---|
| `verb` | `glide`, `jump`, `swim`, `swap`, `beat`, `dash`, `ride`, `crook`, `leap` or `sink` |
| `range` | Hexes, and a fallback range (1) when the verb's condition is not met (no lamp, wheel or lamb you can use, a wheel that cannot roll a hex, off the beat, on the street) |
| `cooldown` | Seconds, 2.5 to 4.0 |
| `cost` | A face, a class gauge (and HP when it is short), the anchor summon's HP or Bells, the Satchel roll, or drawback keywords (section 5.8) paid on every Move |
| `fallback_cost` | Drawbacks paid instead when no face pays, or when the verb falls back |
| `path_effect` | Damage, status or terrain applied along the path, at the struck unit, or beside the landing hex |
| `sockets` | [M] and any [W] socket, as on cards |

| Class | Move | Range and shape | Cooldown | Cost | Path and landing | Sockets |
|---|---|---|---|---|---|---|
| Kitchen Witch | Butter Glide | Lay butter on 3 hexes in a straight line from an adjacent hex, then glide to any of them | 3.0 | Ward face; else Jam 2 | Butter, 3 Bells (section 8.1) | [M]: 5 hexes |
| Lamplighter | Wick Jump | To a free hex beside one of your lamps within 6 | 3.0 | That lamp loses 2 HP; with no lamp: 1 hex and Recoil 1 | 1 damage to every unit on the straight line crossed, allies included; melts butter | [M]: range 8; [W]: the lamp loses no HP |
| Lockkeeper | Lock Swim | Up to 4 hexes through connected canal; else up to 2 hexes (street, or into or out of the canal) | 2.5 | Jam 2. Every second swim that ends in the canal costs 1 HP | A Canal-born unit in the swim path is pushed 1 aside (Bump applies) | [M]: +2 canal hexes; [W]: no Jam |
| Notary | Substitution | Swap places with an ally, summon or object within 4, or a monster within 2 | 4.0 | Motion face; else Recoil 2 | The swapped unit takes your place in every telegraph; a monster swapped into another's intent is a redirect (Turnabout, Answer) | [M]: +2 range |
| Bellringer | Carry on the Peal | Up to 3 hexes, any path, within 1.0 s after a Bell; otherwise 1 hex | 2.5 | The Satchel group goes on its cooldown without rolling | none | [M]: +1 hex |
| Stoker | Steam Dash | Straight line up to 3 hexes, through units, ending on a free hex | 4.0 | 2 Boiler; at Boiler 0 to 1, 2 HP instead (which feeds the Boiler) | Every unit passed through takes 2 damage and 1 Pressure, allies included; melts butter | [M]: +1 hex |
| Affineur | Ride the Wheel | Step onto an adjacent wheel and ride it in a line until it strikes something, up to 6 hexes | 4.0 | The wheel loses 3 HP; when no adjacent wheel can roll at least 1 hex: 1 hex and Jam 2 | The struck unit takes (4 + hexes rolled) halved, rounded down, and is Curdled; the wheel stops beside it and you end on the hex behind the wheel | [M]: +2 hexes |
| Scrap Shepherd | Shepherd's Crook | Swap places with one of your lambs within 5, or vault 1 hex | 3.0 | That lamb loses 1 Bell of duration; the vault costs Spoil 1 | The lamb takes your place in every telegraph | [M]: range 7 |
| Underwriter | Hedged Leap | Choose a free hex within 3 and toss a coin: heads, land there; tails, land on a random free hex beside it | 2.5 | Any 1 face | A Motion face as the cost skips the toss | [M]: range 4 |
| Half-Drowned | Drag Under | Sink and surface on a free hex within 4 that is canal, beside the canal, or beside a Proving unit | 3.0 | Corruption +1 | Surfacing beside a Proving unit gives it +1 Proving | [M]: range 6 |

| Butter parameter | Value |
|---|---|
| Duration | 3 Bells; at most 8 hexes per Witch, oldest melts first |
| Ally glide | to any hex of the connected trail, on entry by a hero's own Move or by a summon |
| Skid (monsters, and heroes pushed onto butter) | same direction until blocked or 5 hexes; collision 2 damage to both |
| Skid and intents | aimed intent moves with the monster and faces the skid direction; marked intents stay |
| Monster pathing | avoids butter unless it is the only way to a hero |
| Heat (melts at once) | Steam hits, Steam Dash path, Overheat, Arc the Wick flame, Wick Jump flash; lamps melt adjacent butter each Bell |

**Butter check** (hex Monte Carlo, radius-4 arena, 6 monsters within 3 hexes, 5,000 boards): after a 3-hex trail laid in the best direction, a push onto it is available on every board. A planned push re-aims the skidding monster's intent onto another monster 81% of the time and makes it collide with a monster 81% of the time, and never leaves the intent on the Witch; a push onto butter at random re-aims onto a monster only about 10% of the time. Because monsters avoid butter on their own, butter adds no passive damage: its value is the Witch's own escape, allies' glides, denial, and the party's planned pushes.

### 16.10 Fuse

| Parameter | Value |
|---|---|
| Fuse length | 1.5 to 6.0 s in 0.5 s steps; at least 2.5 s if it can damage, push, pull or swap an ally or the caster |
| Anchors | Set (fixed hexes), Carried (moves with the caster), Clung (moves with one unit; every single-target Fuse) |
| Live Fuses per hero | 2 of their own |
| Attention cap | another hero's Fuse that would damage, push, pull or swap a hero counts as a telegraph on that hero (2 new per Bell, 3 live) |
| Open socket closes | when the final 1.0 s pulse begins |
| Charge socket | at most 1 per card; own dice must fill it 60%+ within the Fuse; empty when it closes: the Fuse gutters and the slot unlocks at half cooldown from the play |
| Snuffed | caster Downed or a Ghost; fight ends; Set Fuse whose aimed hex becomes canal; Carried Fuse whose caster enters the canal (not Sealed) |
| Clung unit lost | single-target effect fizzles; an area becomes Set where the unit was |
| Backfire | 3 s after the play; N damage to the caster and every unit adjacent to them |
| Resolution on a Bell tick | step 1, before monster intents; same-tick Fuses in lighting order |
| Answer | judged when the Fuse resolves; slot unlocks at half cooldown counted from the play |

**Damage budget for Fuse cards** (on top of section 16.3):

- **Delay:** a Set or Carried Fuse can miss, because monsters move at the Bell and the caster can be pushed: **+15%** for Fuse 3 s or less, **+30%** for 3.5 to 6 s. A Clung Fuse follows its target: **+0%** for 3 s or less, **+15%** for longer.
- **Caster in the area:** a Carried area that includes the caster counts the caster's own share as Recoil of that amount.
- **Fused drawbacks:** Backfire 1 **+15%**, Backfire 2 **+25%**, Backfire 3 or more **+35%**. Kick (Fuse) **+20%** for Kick 1 and **+35%** for Kick 2 or more, because the landing is decided by where the board has moved, not by the aim. Recoil (Fuse) and Jam (Fuse) keep their section 16.3 bonus. Spoil (Fuse) is **+10%** for Spoil 1 or 2, because the faces can be spent first.
- **Open sockets** are valued at their fill rate by the time the socket closes, not at play (the timing check in the [Fuse design notes](../design/fuse.md)).
- **Charge sockets:** expected damage is the charged damage × the fill rate, measured against the card's effective cooldown, C × (fill rate + (1 − fill rate) / 2), because a guttered Fuse unlocks its slot early.

**Fuse cards in the class pools.** Not in any starter deck; they are drafted (class overview). Range is in hexes. "Fill" is the chance the open socket is filled by the time it closes, from the class's own dice and Satchel, with other plays spending faces (design notes, light to heavy spending).

| Class | Card | Category | Cooldown | Fuse | Anchor and target | Effect when it resolves | Open sockets (fill) | Drawback | Budget check |
|---|---|---|---|---|---|---|---|---|---|
| Kitchen Witch | Packed Lunch | Arts | 4.0 | 4 | Clung: an ally or you, range 3 | Heal 4 | [W]: they also gain 3 Ward (86 to 95%) | none | support |
| Kitchen Witch | Boil-Over | Arts | 5.0 | 3 | Clung: your cauldron, range 4; area: every unit adjacent to it | **Milk.** 2 damage, allies included; then those hexes are buttered | [W]: monsters hit are Lulled (85 to 93%) | none | area 2 per unit against 1.9 |
| Lamplighter | Long Wick | Arts | 5.0 | 3 | Clung: one of your lamps, range 6; area: every unit adjacent to it | **Steam.** 2 damage, allies included; melts butter | [F] 2+: +2 Pressure (49 to 61%) | none | area 2 against 1.9 |
| Lamplighter | Gas Main | Calls | 8.0 | 5 | Set: the line between two of your lamps (up to 6 hexes) | **Gaslight.** 5 damage to every unit on the line, allies included; monsters Exposed | **charge** [F], the spark (94 to 99%) | none | 3.2 expected against 3.2 |
| Lockkeeper | Floodgate Hook | Arts | 3.5 | 3 | Clung: any unit, range 4 | **Rust.** Push 2 in the direction chosen at play; Bump and canal rules apply | [F] 2+: Corroded 1 (30 to 39%) | none | control |
| Lockkeeper | Sluice Timer | Arts | 5.0 | 4 | Set: a line of 4 from you | Push every unit on it 2 along the line, 1 damage per hex moved; a non-Canal-born unit moved 2 or more is knocked down | **Brine**, [F] 2+: Salted (30 to 43%) | Kick 1 (Fuse 4) | area 2 + knockdown against 2.9 |
| Notary | Postdated Clause | Arts | 4.0 | 4 | Clung: a monster, range 4 | Blot its live intent 60° the way chosen at play; the turned intent deals +1 damage to every monster it hits; lapses if it has no live intent | [F] 2+: 120° (if chosen at play) and Exposed (43 to 60%) | none | control |
| Notary | Power of Attorney | Calls | 8.0 | 3 | Clung: an ally, range 4 | You and the ally swap places; each takes the other's place in every telegraph | [W]: both gain 2 Ward (75 to 85%) | Jam 2 (Fuse 3) | support |
| Bellringer | Wake-Up Chime | Arts | 4.0 | 2.5 | Clung: an ally or you, range 4 | Hasten 1.0 s on each of their locked hand slots; on the beat (within 1.0 s after a Bell) 1.5 s, and also their Move and both dice groups | [W]: they also gain 2 Ward per Ward (66 to 74%) | none | support |
| Bellringer | Cracked Bell | Calls | 8.0 | 3 | Carried: every unit within 2 of you, you included | 3 damage, allies included; monsters hit are Lulled | [W]: you gain 4 Ward as it rings (67 to 78%) | none (your own share counts as Recoil 3) | area 3 + Lull against 4.5 |
| Stoker | Hot Coal in the Pocket | Arts | 6.0 | 3 | Carried: every unit within 1 of you, you included | **Steam.** 2 damage each, monsters +1 Pressure; your share feeds the Boiler | [F] 2+: +2 damage (70 to 81%) | none (your own share counts as Recoil 2) | area 3.4 against 3.4 |
| Affineur | Rind Wrap | Arts | 4.0 | 3 | Clung: an ally or you, range 3 | Rind 4, and the unit cannot be pushed or pulled until the next Bell | [W]: Rind 6 (74 to 84%) | none | support |
| Affineur | Washed-Rind Parcel | Arts | 5.0 | 4 | Clung: a unit, range 3 | 4 damage to it and 1 to every unit adjacent to it, allies included; all Curdled | **Brine**, [F] 2+: Salted (26 to 38%) | Spoil 1 (Fuse 4) | 4 + splash against 4.7 |
| Scrap Shepherd | Lamb in a Crate | Calls | 7.0 | 3 | Set: an empty hex, range 4 | A tin lamb (3 HP, 5 Bells) springs out; every adjacent monster takes 1. If the hex is taken, the lamb lands on the nearest free hex and the unit there takes 1 | **Rust**, [M]: the lamb's nibbles apply Corroded 2 (67 to 78%) | none | summon |
| Scrap Shepherd | Overwound | Arts | 4.0 | 3 | Clung: one of your lambs, range 5; area: every unit adjacent to it | 2 damage, allies included; the lamb is destroyed and counts as killed (a Motion face drops) | **Rust**, [M]: Corroded 1 on all hit (67 to 77%) | none (spends a lamb) | area 2 + a lamb against 1.5 |
| Underwriter | Futures Contract | Arts | 4.0 | 5 | Clung: an ally, range 4 | They gain a `force x2` face | [S]: they also gain a second, and a monster within 4 of them takes 3 (37 to 56%) | none | support |
| Underwriter | Margin Call | Arts | 5.0 | 4 | Clung: a monster, range 4 | **Ink.** Blotted; 2 damage + 2 per bright face in your Tray then (at most 3 count) | none | Spoil 2 (Fuse 4) | about 4.4 against 4.7 |
| Half-Drowned | Borrowed Breath | Arts | 4.0 | none | A unit, range 3 in a line | Pull it next to you; 3 damage | none | Backfire 2 | 3 + pull against 3.75 |
| Half-Drowned | Hold Your Breath | Arts | 6.0 | 4 | Carried, Sealed: every unit adjacent to you | **Ferment.** 3 damage, allies included; monsters gain 1 Proving | **charge** [F] 2+ (69 to 85%) | none | 2.4 expected against 2.6 |
