# Monster roster and routines

Every monster in the game, with its numbers and its **routines**: the fixed sequences of intents it fights with (core rules [section 6.6](core-rules.md#66-routines)). Base numbers are at 1 player and Fathom 0; scaling is in core rules sections 11 and 12. The data lives in `data/enemies/`, and the fields for routines are in [data formats](../data-formats.md#enemies-summons-and-encounters).

## 1. How to read the tables

- **Weight** is the routine's share when its conditions hold. "Fixed" means a boss phase plays its routines in the order listed, from its opening routine.
- **When** lists the conditions. "Any" means none; the first routine of every monster is always "Any".
- **Tell** is the pose and sound played when the routine starts. Every tell of one monster differs in silhouette and in sound.
- **Steps** are on consecutive Bells. The **payoff** step is in bold. Step words:
  - **rooted**: the monster does not move before declaring this step.
  - **same facing**: keeps the facing of the step before, including any rotation a hero gave it.
  - **same target**: aims at the hero that step 1 targeted.
  - **same hexes**: reuses the previous step's marked hexes or centre.
  - **wind-up**: a quiet step with no hexes; the monster shows its tell again.
  - **Winded**: a quiet step with no hexes; the monster gains Corroded 2 (every hit on it deals +2, fading by 1 at each Bell).
  - **leap**: the monster lands on the area's centre hex (or the nearest free hex beside it) after the hit.
- Shapes, facing east: *adjacent hex*; *line of N* in front; *line of N behind* (the same line pointing the other way); *arc of 3* (the hex in front and its two neighbours that touch the monster); *ring of 6* (the six hexes around a centre, not the centre); *ring of 12* (the twelve hexes two away from a centre); *3-hex cluster*; *7-hex flower* (a hex and its six neighbours).
- **Outplay** says what a player who knows the routine does differently. It always also has an ordinary answer: every step is telegraphed in full when it is declared.

## 2. Fairness and learning

**Time.** The Bell is `bell_seconds` on CoreRules, 4 s. A standard fight of 70 to 95 s at 4 players is 18 to 24 Bells, and a solo fight of 55 to 65 s is 14 to 16. A routine of 2 to 4 Standard steps lasts 8 to 16 s; a Slow step adds one Bell.

**Lengths follow how long a monster lives.** A monster that dies before its routine ends teaches nothing, so routine length is set from the typical number of Bells a monster is on the board (estimated from the party's damage per Bell in core rules section 16.8 and each monster's HP; the simulation measures it, section 6):

| Tier | Typical life | Routine length | Routines seen per life |
|---|---|---|---|
| Fodder (Spawnling, Brinebloat) | 2 to 4 Bells | 2 steps | 1 to 2 |
| Soldier (Drowned Citizen, Toll-Taker, Lamprey, Choir Singer, Dredger) | 4 to 8 Bells | 2 to 3 steps | 2 to 3 |
| Elite (Bell-Jar Abbess) | 8 to 12 Bells | 3 to 4 steps | 2 to 3 |
| Boss (per phase) | 6 to 9 Bells | 3 to 4 steps | each routine of the phase at least once |

**Learnable within 2 to 3 encounters.** A routine is learnt after it has been seen about 3 times, the same count at which the Codex marks an enemy Known. Two rules keep every routine above that bar:

- The first routine of every monster has a weight of at least 40% and no conditions, so it is the one a player sees most and learns first. No routine of a non-boss monster has a weight under about 15% once its conditions hold.
- Every Night 1 monster but the Choir Singer appears in at least two tides ([first-night section 3.3](../campaign/first-night.md#33-fights-and-tides)), and the Singer is part of the standard encounter mix (core rules section 16.6). The rarest routine of each monster is expected at least once in every fight it appears in. Spawnlings, the most common monster, show both of their routines several times in the very first fight.

Bosses are met once per attempt, so they do not rely on chance: each phase plays its routines in a fixed order, opens with the same routine every time, and names the routine on the boss bar as it starts. A party that loses to Old Gloam meets the same opening routines on the retry.

**Knowledge is an edge, never a requirement.** No step is declared early, no warning is shortened, and the tell never replaces a telegraph. A player who has never met a routine faces exactly the warning of a monster that picks intents one at a time. What knowledge buys is a Bell of planning: keeping a Move or an Answer for the payoff, spreading out before a leap, standing where a throw sends you into a monster, or holding a Volley for a Winded step.

**Attention.** A routine is still one live intent per monster, so the attention cap (2 new and 3 live intents per hero) and the Dread limit (one per hero) count it exactly as before. A step that would break the cap waits (core rules section 6.6); a quiet step covers no hexes and adds nothing to read.

**Damage.** Quiet steps and rooted steps that a hero can simply walk away from lower a monster's damage per Bell compared with repeating its basic attack every Bell, while payoffs concentrate damage where knowledge pays. Expected damage per Bell if every step hits, averaged over a monster's routines by weight, is about 70 to 100% of its basic attack repeated (the Lamprey lowest, the Toll-Taker highest). Retuning puts damage back into payoff steps, not into new steps.

## 3. Night 1 monsters

### Spawnling

Canal-born, small. 5 HP, threat 1, move 2. Basic attack: Bite, adjacent hex, 4 damage.

| Routine (id) | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| Gnaw (`spawnling_gnaw`) | 3 | Any | Teeth chatter; dry clicking | 1. Bite, adjacent hex, 4. **2. Bite again, rooted, same facing: the same hex, 4.** | Step 2 bites the same hex: step off it and leave it empty, or push another monster into it. |
| Pounce (`spawnling_pounce`) | 2 | No hero adjacent; a hero within 3 | Flattens to the ground, tail rattling | 1. Wind-up. **2. Pounce, leap: marked single hex on a hero's hex, 5.** | It lands where you stood. Step aside at the last moment and it lands beside you, inside your allies' card areas: spread out during the wind-up, or leave a monster standing where it will land. |

### Brinebloat

Canal-born, small. 6 HP, threat 1, move 1. Spawns with Proving 2. Basic attack: Bite, adjacent hex, 2 damage.

| Routine (id) | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| Nibble (`brinebloat_nibble`) | 3 | Any | Wobbles side to side; wet squeak | 1. Bite, adjacent hex, 2. **2. Bite again, rooted, same facing, 2.** | As Gnaw: the second bite does not follow. |
| Belch (`brinebloat_belch`) | 2 | Proving 4 or more; a unit adjacent | Puffs up; deep gurgle | 1. Wind-up; it gains 1 Proving. **2. Belch, rooted: ring of 6 around itself, 2, push 1 outward.** | Everything next to it is pushed away: heroes into each other (Bumps), monsters into heroes, small units into the canal. Step away during the wind-up, or stand so a monster is pushed into the water. A Bloat that has belched has room around it, so killing it then bursts on nobody. |

### Drowned Citizen

Not Canal-born. 9 HP, threat 2, move 1. Guard: Riposte when no hero is in reach (checked only when it would start a routine). Basic attack: Swing, line of 2, 6 damage.

| Routine (id) | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| Old Habits (`citizen_old_habits`) | 3 | Any | Squares its shoulders; a cough of canal water | 1. Swing, line of 2, 6. **2. Backhand, rooted, same facing: line of 2 behind, 4.** | Heroes who circle behind it after the first swing are hit. Monsters queued behind it are hit too (Turnabout): rotate step 1 and the backhand turns with it. |
| Last Embrace (`citizen_last_embrace`) | 2 | HP below 50%; a hero within 3 | Arms spread wide; a wet sob | 1. Clutch: line of 3, 1, pull 2. **2. Embrace, same target: arc of 3, 7.** | The pulled hero ends up beside it, so area cards on the Citizen hit them too. Move out, push the Citizen (a knockdown breaks the routine), or kill it before step 2. |

### Toll-Taker

Corrupted citizen, not Canal-born. 8 HP, threat 2, move 1. Basic attack: Toll-pole Thrust, line of 4, 4 damage, push 1.

| Routine (id) | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| Collect the Toll (`toll_taker_collect`) | 3 | Any | Taps the toll-pole twice on the cobbles; coin clink | 1. Thrust, line of 4, 4, push 1. **2. Second Notice, rooted, same facing: line of 4, 4, push 1.** | The second thrust does not follow you. Leave the line, then push, skid or Turnabout another monster into it. Rotating step 1 turns step 2 too: two Turnabouts for one card. |
| Final Demand (`toll_taker_final_demand`) | 2 | A hero within 5 | Holds out an open palm; a single coin rings | 1. Coin Toss: marked single hex on a hero within 5, 2; a hero hit is Exposed. **2. Thrust, same target: line of 4, 4, push 1.** | Dodge the cheap coin and the thrust is ordinary; take it and the thrust deals 7. |
| Lamp Sweep (`toll_taker_lamp_sweep`) | 1 | 2 or more units in his arc of 3 after moving; no repeat | Lifts the toll-lamp high; lamp creak | 1. Wind-up. **2. Lamp Sweep, rooted: arc of 3, 5, push 1.** | Usually catches his own side. Push a monster beside him during the wind-up for a Turnabout, and keep heroes out of the arc. |

### Lamprey

Canal-born. 14 HP, threat 3, move 2. Guard: Barnacle 3. Basic attack: Lunge, line of 3, 6 damage, push 1.

| Routine (id) | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| Lunge and Thrash (`lamprey_lunge_thrash`) | 3 | Any | Rears up; jaws click | 1. Lunge, line of 3, 6, push 1. **2. Thrash, rooted: ring of 6 around itself, 3.** | Do not close to melee right after the lunge. Monsters beside it are thrashed too. |
| Leap from the Lock (`lamprey_leap`) | 2 | A hero 3 to 5 hexes away | Coils into an S; rattling hiss | 1. Wind-up. 2. Leap: marked 3-hex cluster on a hero within 5, 5. **3. Lunge, same facing (the direction it leapt): line of 3, 6, push 1.** | It lands among the party, inside allies' card areas. After the landing it lunges straight on along its flight: dodge sideways, not backwards. |
| Coil and Hurl (`lamprey_hurl`) | 1 | HP below 50%; a hero within 3 | Wraps its tail around itself; creak of wet rope | 1. Lash: line of 3, 2, pull 2. **2. Hurl, same target: adjacent hex, 3, push 3 directly away.** | The thrown hero Bumps whatever is behind them, 1 damage per hex left, to both: stand with a monster behind you, not an ally, or with open street. A push on the Lamprey before step 2 breaks its shell and turns the hurl aside. |

### Choir Singer

Canal-born. 10 HP, threat 3, move 1. Basic attack: Dirge, marked 3-hex cluster within 4, 4 damage.

| Routine (id) | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| Dirge and Echo (`choir_dirge_echo`) | 3 | Any | Lifts its head; one long sung note | 1. Dirge: marked 3-hex cluster within 4, 4. **2. Echo, same hexes: 3.** | The echo lands on the hexes the dirge just hit. Do not step back in; push a monster in instead. |
| Call of the Deep (`choir_call`) | 2 | 2 or more heroes within 4 | Opens its arms to the water; a rising two-note call | 1. Lure: marked single hex on a hero within 4, 1, pull 2 towards the Singer. **2. Chorus: marked 7-hex flower within 4, placed to cover the most heroes, 4.** | The lure drags a hero towards the party's fight, and the chorus covers whoever is bunched up. Spread out after the lure; the flower is not Dread, so Ward and a short step both work. |
| Harmony (`choir_harmony`) | 1 | Another monster within 2; no repeat | Sways; a held hum | 1. Hum, wind-up: every other monster within 2 gains 2 Ward until the next Bell. **2. Crescendo: marked 3-hex cluster within 4, 6.** | During the hum its neighbours are warded and the Singer is not: hit the Singer, or wait a Bell to Volley the others. |

## 4. Monsters met after Night 1

### Dredger

Canal-born. 16 HP, threat 4, move 1. Guard: Barnacle 4. Basic attacks: Rake, line of 2, 4 damage; Undertow, Slow **Dread** marked 7-hex flower centred on a hero within 3, 9 damage.

| Routine (id) | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| Dredge the Bed (`dredger_dredge`) | 3 | Any | Drags its rake across the canal bed; gravel scrape | 1. Rake, line of 2, 4. **2. Undertow: Slow Dread flower on a hero within 3, 9.** If no hero in range is free of Dread: Rake instead. | The Undertow comes every third Bell of this routine: keep a Move, a Ward face or an Answer back after the rake. |
| Undertow and Backwash (`dredger_backwash`) | 2 | A hero within 3 who is free of Dread; no repeat | Raises the rake high; a sucking drain | 1. Undertow: Slow Dread flower on a hero within 3, 9. **2. Backwash, same hexes: ring of 12 around the Undertow's centre, 3, push 1 outward.** | Leaving the flower the short way (2 hexes) puts you in the backwash. Leave by 3, brace and stay in the centre, or Answer the Undertow. |
| Scoop and Dump (`dredger_dump`) | 1 | A hero adjacent | Hunches low; its shell grinds | 1. Scoop: arc of 3, 2. **2. Dump, rooted, same facing: arc of 3, 4, push 2.** | The dump throws heroes into each other or into the canal. Step out of the arc, or stand so the push sends you along open street. |

### Bell-Jar Abbess (elite)

Not Canal-born. 24 HP (elite scaling), threat 6, move 1. Guard: Riposte at the Bell after her Snap. Basic attacks: Toll, Slow **Dread** marked 7-hex flower within 4, 10 damage; Glass Snap, Snap, adjacent hex, 5 damage.

| Routine (id) | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| Vespers (`abbess_vespers`) | 3 | Any | Lifts the bell-jar in both hands; a ringing glass note | 1. Hush, rooted: ring of 6 around herself, 3, push 1 outward. **2. Toll: Slow Dread flower within 4, 10** (no hero free of Dread: Hush again). 3. Winded. | The Hush pushes melee heroes out, ready for the Toll. Her Winded Bell is the party's opening: hold the Volley for it. |
| Compline (`abbess_compline`) | 2 | A hero adjacent; her Snap is available | Cups the jar to her chest; a muffled hum | 1. Wind-up. **2. Glass Snap: Snap, adjacent hex, 5.** 3. Riposte. | Step away during the wind-up, then stop hitting her with cards for the Riposte Bell: push her or hit something else. |
| Procession (`abbess_procession`) | 2 | HP below 60%; 2 or more heroes within 4; her Snap is available; no repeat | Lowers the jar over her face; footsteps on glass | 1. Wind-up. **2. Glide, leap: marked 3-hex cluster within 3 placed to cover the most heroes, 4.** 3. Glass Snap: Snap, adjacent hex, 5. 4. Riposte. | She lands in the middle of the party, and area cards aimed at her now hit allies, then her Riposte parries them. Spread out before the glide, and move her rather than hit her. |

## 5. Bosses

### Old Gloam, the Sunken Bell (Night 1)

Canal-born, canal-bound, 90 HP at 1 player (elite and boss scaling), move 1 along the basin. Phases, adds and breaks are in [the First Night](../campaign/first-night.md#35-boss-old-gloam-the-sunken-bell). Old Gloam never leaps. Its attacks:

- **Clapper Swing:** aimed line of 3, 5, push 2. One swing strikes ceil(p/2) heroes (1, 1, 2, 2, 3, 3 for 1 to 6 heroes alive at the start of the fight), each on its own facing from the same hex, as one telegraph. p is the players alive at fight start. **Backswing:** the same line behind it, 4, push 2. Backswing stays one line.
- **Toll Ring:** marked concentric rings within 4, placed to cover the most heroes, with a safe centre. The ring count is 1, 2, 2, 3, 3, 4 (1 / 2 / 3 / 4 for p = 1 / 2 or 3 / 4 or 5 / 6). Ring 1 is the 6 hexes around the centre; each further ring is the next hex ring out. Damage is 4 on every ring (5 in the Last Peal). **Hush:** the Toll Ring's centre hex alone, 6 (7 in the Last Peal).
- **Undertoll:** Slow **Dread** marked 7-hex flower centred on a hero within 4, 9. **Backwash:** ring of 12 around the Undertoll's centre, 3, push 1 outward.
- **Clapper Snap:** Snap, adjacent hex, 6.

Each surfacing brings 1, 2, 4, 7, 8 or 10 adds for 1 to 6 players. The open wells take the first of them; the rest of that toll come up on the nearest free hex, and at most 4 + 4p adds are alive. Adds other than the boss have +0 / 0 / 150 / 300 / 350 / 400% HP at those party sizes. An add reaches its attention threshold floor((p − 1) / 2) Bells sooner than it does at 1 player. The roster and the per-p table are in [the First Night](../campaign/first-night.md#35-boss-old-gloam-the-sunken-bell).

A Toll Ring or a Clapper Swing that catches 2 or more heroes spawns one extra Spawnling. One hit spawns one add, however many heroes stood in it. No add spawns when the hit catches fewer than 2 heroes, or when 4 + 4p adds are already alive. The Spawnling takes the first free wellspring in the arena's list. When none is free, it takes the nearest free hex to the bell, and an equal distance keeps the earlier hex in board order. Backswing, Hush, Undertoll and Clapper Snap do not spawn one. The Last Peal's Toll Ring does, the same as the first.

A **Gloam toll's big hit** warns for 70% of its normal telegraph and resolves on that tick. The big hits are the Muffled Toll's Hush, the Undertoll, the Last Peal's Hush, and both hits of the Knell that deal 5 (the Clapper Swing and the Toll Ring). Other steps keep a full warning. A phase break between Bells still adds a Bell before that percent is applied, so the warning is not pulled onto an earlier Bell.

Each phase plays its routines in the order listed, starting with the first at the phase break (or at Bell 0), then repeating.

| Phase | Routine (id) | Tell | Steps | Outplay |
|---|---|---|---|---|
| 1, Muffled | Clapper Drill (`gloam_clapper_drill`), opening | The drowned ringer hauls the rope back; a dull clank | 1. Clapper Swing. **2. Backswing, rooted, same facing.** 3. Toll Ring. | The clapper swings back through the hexes behind the bell. Heroes who slip behind it are hit; adds there are hit too. |
| 1, Muffled | Muffled Toll (`gloam_muffled_toll`) | The bell rocks once without sound; water ripples outward | 1. Toll Ring. **2. Hush, same hexes: the centre, 6.** 3. Winded. | The safe centre is safe once. Stand in it for the ring, then leave before the Hush; push an add into the centre instead. The Winded Bell is the time to Volley. |
| 2, Cracked | Undertoll (`gloam_undertoll`), opening | The crack glows; a deep, off-key hum | 1. Undertoll (no hero free of Dread: Clapper Swing). **2. Backwash, same hexes.** 3. Clapper Swing. | As the Dredger: leave the flower by 3 or brace in the centre. |
| 2, Cracked | Verdigris Swing (`gloam_verdigris_swing`) | Barnacles grind; the tentacles tense | 1. Clapper Swing. 2. Clapper Swing, at a new target. **3. Winded: the cracked bell tips.** | The Winded Bell is the moment to break the Barnacle 6 shell with one big hit or Volley. |
| 3, Last Peal | Last Peal (`gloam_last_peal`), opening | The ringer's eyes open; the bell swings in a full circle | 1. Toll Ring (5). **2. Hush, same hexes (7).** 3. Clapper Snap. 4. Riposte. | The Muffled Toll returns, louder and followed by a Snap and a Riposte: leave the centre, step away from the bell after the Hush, and stop striking it on the Riposte Bell. |
| 3, Last Peal | Knell (`gloam_knell`) | The bell tolls twice, in tune | 1. Clapper Swing. **2. Backswing, rooted, same facing.** 3. Toll Ring (5). | The Clapper Drill from the first phase, harder. A party that learnt it then knows it now. |

Old Gloam's phases are each about 6 to 9 Bells, so each routine of a phase plays at least once, and the opening routine plays every attempt.

## 6. Measuring it

The simulation records, per monster type: Bells on the board, routines started, routines finished and broken, and for each payoff step whether it hit a hero, an ally of the target, or another monster. A routine that finishes in under half of its starts is too long for its monster, and a routine seen under once per encounter on its nights is too rare to learn. Night 1 telemetry (first-night section 3.9) adds, per player, the share of payoff steps dodged on their first, second and third encounter with each monster; the target is a clear rise by the third.
