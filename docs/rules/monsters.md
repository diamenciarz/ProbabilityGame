# Monster roster and routines

Every monster in the game, with its numbers and its **routines**: the fixed sequences of intents it fights with (core rules [section 6.6](core-rules.md#66-routines)). Numbers are the authored base, at 1 player and Fathom 0 with no default-difficulty scaling. In a fight, a non-boss monster's HP and intent damage are multiplied by the party-size percents in core rules [section 11](core-rules.md#11-player-count-scaling) (at 1 player: HP × 0.75, damage × 3), and Fathom adds its own scaling (section 12). Warnings are never scaled: every attack is due at least 2.5 s after it is declared. The data lives in `data/enemies/`, and the fields for routines are in [data formats](../data-formats.md#enemies-summons-and-encounters).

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

**Time.** The Bell is `bell_seconds` on CoreRules, 5 s. A standard fight of 55 to 65 s is 11 to 13 Bells at every party size. A routine of 2 to 4 Standard steps lasts 10 to 20 s; a Slow step adds one Bell.

**Lengths follow how long a monster lives.** A monster that dies before its routine ends teaches nothing, so routine length is set from the typical number of Bells a monster is on the board (estimated from the party's damage per Bell in core rules section 16.8 and each monster's HP; the simulation measures it, section 6):

| Tier | Typical life | Routine length | Routines seen per life |
|---|---|---|---|
| Fodder (Spawnling, Brinebloat) | 2 to 4 Bells | 2 steps | 1 to 2 |
| Soldier (Drowned Citizen, Toll-Taker, Lamprey, Choir Singer, Dredger) | 4 to 8 Bells | 2 to 3 steps | 2 to 3 |
| Elite (Bell-Jar Abbess) | 8 to 12 Bells | three to four steps | 2 to 3 |
| Boss (per phase) | 6 to 9 Bells | three to four steps | each routine of the phase at least once |

**Learnable within 2 to 3 encounters.** A routine is learnt after it has been seen about 3 times, the same count at which the Codex marks an enemy Known. Two rules keep every routine above that bar:

- The first routine of every monster has a weight of at least 40% and no conditions, so it is the one a player sees most and learns first. No routine of a non-boss monster has a weight under about 15% once its conditions hold.
- Every Night 1 monster but the Choir Singer appears in at least two tides ([first-night section 3.3](../campaign/first-night.md#33-fights-and-tides)), and the Singer is part of the standard encounter mix (core rules section 16.6). The rarest routine of each monster is expected at least once in every fight it appears in. Spawnlings, the most common monster, show both of their routines several times in the very first fight.

Bosses are met once per attempt, so they do not rely on chance: each phase plays its routines in a fixed order, opens with the same routine every time, and names the routine on the boss bar as it starts. A party that loses to Old Gloam meets the same opening routines on the retry.

**Knowledge is an edge, never a requirement.** No step is declared early, no warning is shortened, and the tell never replaces a telegraph. A player who has never met a routine faces exactly the warning of a monster that picks intents one at a time. What knowledge buys is a Bell of planning: keeping a Move or an Answer for the payoff, spreading out before a leap, standing where a throw sends you into a monster, or holding cards for a Winded step.

**Attention.** A routine is still one live intent per monster, so the attention cap (2 new and 3 live intents per hero) counts it exactly as before. A step that would break the cap waits (core rules section 6.6); a quiet step covers no hexes and adds nothing to read.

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
| Call of the Deep (`choir_call`) | 2 | 2 or more heroes within 4 | Opens its arms to the water; a rising two-note call | 1. Lure: marked single hex on a hero within 4, 1, pull 2 towards the Singer. **2. Chorus: marked 7-hex flower within 4, placed to cover the most heroes, 4.** | The lure drags a hero towards the party's fight, and the chorus covers whoever is bunched up. Spread out after the lure; Ward and a short step both work. |
| Harmony (`choir_harmony`) | 1 | Another monster within 2; no repeat | Sways; a held hum | 1. Hum, wind-up: every other monster within 2 gains 2 Ward until the next Bell. **2. Crescendo: marked 3-hex cluster within 4, 6.** | During the hum its neighbours are warded and the Singer is not: hit the Singer, or wait a Bell to hit the others. |

## 4. Monsters met after Night 1

### Dredger

Canal-born. 16 HP, threat 4, move 1. Guard: Barnacle 4. Basic attacks: Rake, line of 2, 4 damage; Undertow, Slow heavy marked 7-hex flower centred on a hero within 3, 9 damage.

| Routine (id) | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| Dredge the Bed (`dredger_dredge`) | 3 | Any | Drags its rake across the canal bed; gravel scrape | 1. Rake, line of 2, 4. **2. Undertow: Slow heavy flower on a hero within 3, 9.** | The Undertow comes every third Bell of this routine: keep a Move, a Ward face or an Answer back after the rake. |
| Undertow and Backwash (`dredger_backwash`) | 2 | A hero within 3; no repeat | Raises the rake high; a sucking drain | 1. Undertow: Slow heavy flower on a hero within 3, 9. **2. Backwash, same hexes: ring of 12 around the Undertow's centre, 3, push 1 outward.** | Leaving the flower the short way (2 hexes) puts you in the backwash. Leave by 3, Ward up and stay in the centre, or Answer the Undertow. |
| Scoop and Dump (`dredger_dump`) | 1 | A hero adjacent | Hunches low; its shell grinds | 1. Scoop: arc of 3, 2. **2. Dump, rooted, same facing: arc of 3, 4, push 2.** | The dump throws heroes into each other or into the canal. Step out of the arc, or stand so the push sends you along open street. |

### Bell-Jar Abbess (elite)

Not Canal-born. 24 HP (elite scaling), threat 6, move 1. Guard: Riposte at the Bell after her Snap. Basic attacks: Toll, Slow heavy marked 7-hex flower within 4, 10 damage; Glass Snap, Snap, adjacent hex, 5 damage.

| Routine (id) | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| Vespers (`abbess_vespers`) | 3 | Any | Lifts the bell-jar in both hands; a ringing glass note | 1. Hush, rooted: ring of 6 around herself, 3, push 1 outward. **2. Toll: Slow heavy flower within 4, 10.** 3. Winded. | The Hush pushes melee heroes out, ready for the Toll. Her Winded Bell is the party's opening: hold your best cards for it. |
| Compline (`abbess_compline`) | 2 | A hero adjacent; her Snap is available | Cups the jar to her chest; a muffled hum | 1. Wind-up. **2. Glass Snap: Snap, adjacent hex, 5.** 3. Riposte. | Step away during the wind-up, then stop hitting her with cards for the Riposte Bell: push her or hit something else. |
| Procession (`abbess_procession`) | 2 | HP below 60%; 2 or more heroes within 4; her Snap is available; no repeat | Lowers the jar over her face; footsteps on glass | 1. Wind-up. **2. Glide, leap: marked 3-hex cluster within 3 placed to cover the most heroes, 4.** 3. Glass Snap: Snap, adjacent hex, 5. 4. Riposte. | She lands in the middle of the party, and area cards aimed at her now hit allies, then her Riposte parries them. Spread out before the glide, and move her rather than hit her. |

### Night 2 monsters

The Brewery Wharves' monsters ([nights 2 to 5, section 2](../campaign/nights-2-5.md#2-night-2-the-brewery-wharves)). Their routine tells are not drawn yet, so their tables give each routine id in a column of its own and the ids are not in the tell table; until the art lands, the routine starts with its caption and no pose.

#### Drayman

Corrupted citizen (brought home, never killed). 9 HP, threat 2, move 1. Basic attack: Hand-cask, marked single hex centred on a hero within 4, 3. A marked hit ignores walls, casks and monsters between him and his target.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Hand-casks | `drayman_hand_casks` | 3 | Any | Hefts a cask onto one shoulder; a grunt | 1. Hand-cask on a hero within 4, 3. **2. Hand-cask, same target, 3.** | Cover does not help: step off the marked hex. The second cask follows the same hero. |
| Shoulder and Lob | `drayman_shoulder_and_lob` | 2 | A hero within 1 | Drops his head like a bull; boots scrape | 1. Shoulder: adjacent hex, 2, push 1. **2. Hand-cask on a hero within 4, 3.** | The shove opens the distance he lobs into; stand so the push lands you behind another monster. |

#### Hop Bine

Canal-born. 10 HP, threat 2, move 1 (it creeps a pile at a time). Basic attack: Lash, line of 3, 1, pull 1. The lash pulls every unit it hits, monster or hero, a hex towards the bine.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Creep | `hop_bine_creep` | 3 | Any | The bine uncurls along the pile; leaves rustle | 1. Lash, line of 3, 1, pull 1. **2. Lash, rooted, same facing.** | Stand so the pull drags a monster into another's telegraph, or out of the line before step 2. |
| Coil | `hop_bine_pull` | 2 | 2 or more units in its first step's area | Tendrils draw in tight; a wet creak | 1. Lash, rooted. **2. Coil, rooted: ring of 6, 2, pull 1.** | After the lash, everything beside it is pulled in and hit: leave its ring, or leave monsters in it. |

#### Head of Froth

Canal-born. 10 HP, threat 2, move 1. Basic attack: Slap, line of 2, 3. **Splits:** one hit that takes 4 HP or more from it, even a hit that would kill it, removes it and puts 2 Froth Dollops on the nearest free street hexes.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Wobble | `froth_wobble` | 3 | Any | Slops from side to side; a fizz | 1. Slap, line of 2, 3. **2. Slap, rooted, same facing.** | Finish it with hits of 3 or less, or split it where the halves land in a telegraph. |
| Spill Over | `froth_spill_over` | 2 | 2 or more units in its first step's area | Swells over its rim; a long hiss | 1. Slap. **2. Spill, rooted: ring of 6, 2, push 1.** | Leave its ring after the slap. |

#### Froth Dollop

Canal-born. 3 HP, threat 1, move 1. Half a Head of Froth; it never splits again. Basic attack: Dab, adjacent hex, 1.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Bob | `head_of_froth_split_bob` | 1 | Any | Wobbles up on its tip; a pop of bubbles | 1. Dab, adjacent hex, 1. **2. Dab, rooted, same facing.** | Any small hit pops it. |

### Night 4 monsters

The Foundry Locks' monsters ([nights 2 to 5, section 4](../campaign/nights-2-5.md#4-night-4-the-foundry-locks)). Their routine tells are not drawn yet, so their tables give each routine id in a column of its own and the ids are not in the tell table; until the art lands, the routine starts with its caption and no pose.

#### Slag Hauler

Corrupted citizen (brought home, never killed). 12 HP, threat 3, move 1. Basic attack: Charge, a lane of 4, 4, push 1. On resolve he walks that lane and stops at the first unit, wall, canal or edge; the unit he meets takes the hit. A Hauler turned before the Bell charges into his own side, or into the Unrung's Mould.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Barrow Run | `hauler_barrow_run` | 3 | Any | The barrow tips; slag sloshes | 1. Charge, lane of 4, 4, push 1. **2. Charge, same.** | Step off the lane, or stand so the charge meets another monster or the Mould. |
| Return Trip | `hauler_return_trip` | 2 | A hero within 2 | He plants his feet and leans into the handles | 1. Charge, rooted. **2. Charge, same facing.** | The second charge follows the first facing: turn him after step 1 and the return trip runs the new way. |

#### Riveter

Canal-born. 8 HP, threat 2, move 1. Basic attack: Hammer, adjacent hex, 3. **Plate:** a quiet step that puts Barnacle 3 on the neighbouring monster with the most HP. The shell breaks on any push or Bump, so a plated monster is an invitation to shove it.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Plate and Hammer | `riveter_plate_and_hammer` | 3 | Any | Barnacles click; the hammer lifts | 1. Plate, wind-up: Barnacle 3 on the biggest neighbour. **2. Hammer, adjacent hex, 3.** | Push the plated monster: the shell breaks, and the Riveter's hammer is wasted if you have stepped away. |
| Double Hammer | `riveter_double_hammer` | 2 | A hero within 1 | Two quick taps on the lock gate; iron rings | 1. Hammer. **2. Hammer, rooted, same facing.** | Step out of reach after the first hammer. |

#### Kiln Toad

Canal-born. 10 HP, threat 2, move 1. Basic attack: Steam, ring of 6, 2, push 1 outward. Every unit around it, hero or monster, is blown a hex away.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Steam Burst | `toad_steam_burst` | 3 | Any | The throat swells; a kettle hiss | 1. Fill, wind-up. **2. Steam, rooted: ring of 6, 2, push 1.** | Leave the ring, or crowd monsters beside it so the blast shoves them into walls, the canal or the Mould. |
| Double Blow | `toad_double_blow` | 2 | 2 or more units in its first step's area | It gulps the kiln air twice | 1. Steam. **2. Steam, rooted, same facing.** | After the first blast, everything that stayed in the ring is hit again. |

## 5. Bosses

### Old Gloam, the Sunken Bell (Night 1)

Canal-born, canal-bound, 90 HP at 1 player (elite and boss scaling), move 1 along the basin. Phases, adds and breaks are in [the First Night](../campaign/first-night.md#35-boss-old-gloam-the-sunken-bell). Old Gloam never leaps. Its attacks:

- **Clapper Swing:** aimed line of 3, 5, push 2. One swing strikes ceil(p/2) heroes (1, 1, 2, 2, 3, 3 for 1 to 6 heroes alive at the start of the fight), each on its own facing from the same hex, as one telegraph. p is the players alive at fight start. **Backswing:** the same line behind it, 4, push 2. Backswing stays one line.
- **Toll Ring:** marked concentric rings within 4, placed to cover the most heroes, with a safe centre. The ring count is 1, 2, 2, 3, 3, 4 (1 / 2 / 3 / 4 for p = 1 / 2 or 3 / 4 or 5 / 6). Ring 1 is the 6 hexes around the centre; each further ring is the next hex ring out. Damage is 4 on every ring (5 in the Last Peal). **Hush:** the Toll Ring's centre hex alone, 6 (7 in the Last Peal).
- **Undertoll:** Slow heavy marked 7-hex flower centred on a hero within 4, 9. **Backwash:** ring of 12 around the Undertoll's centre, 3, push 1 outward.
- **Clapper Snap:** Snap, adjacent hex, 6.

Each surfacing brings 1, 2, 4, 7, 8 or 10 adds for 1 to 6 players. The open wells take the first of them; the rest of that toll come up on the nearest free hex, and at most 4 + 4p adds are alive. Adds other than the boss have +0 / 0 / 150 / 300 / 350 / 400% HP at those party sizes. An add reaches its attention threshold floor((p − 1) / 2) Bells sooner than it does at 1 player. The roster and the per-p table are in [the First Night](../campaign/first-night.md#35-boss-old-gloam-the-sunken-bell).

A Toll Ring or a Clapper Swing that catches 2 or more heroes spawns one extra Spawnling. One hit spawns one add, however many heroes stood in it. No add spawns when the hit catches fewer than 2 heroes, or when 4 + 4p adds are already alive. The Spawnling takes the first free wellspring in the arena's list. When none is free, it takes the nearest free hex to the bell, and an equal distance keeps the earlier hex in board order. Backswing, Hush, Undertoll and Clapper Snap do not spawn one. The Last Peal's Toll Ring does, the same as the first.

A **Gloam toll's big hit** warns for 70% of its normal telegraph and resolves on that tick. The big hits are the Muffled Toll's Hush, the Undertoll, the Last Peal's Hush, and both hits of the Knell that deal 5 (the Clapper Swing and the Toll Ring). Other steps keep a full warning. A phase break between Bells still adds a Bell before that percent is applied, so the warning is not pulled onto an earlier Bell.

Each phase plays its routines in the order listed, starting with the first at the phase break (or at Bell 0), then repeating.

| Phase | Routine (id) | Tell | Steps | Outplay |
|---|---|---|---|---|
| 1, Muffled | Clapper Drill (`gloam_clapper_drill`), opening | The drowned ringer hauls the rope back; a dull clank | 1. Clapper Swing. **2. Backswing, rooted, same facing.** 3. Toll Ring. | The clapper swings back through the hexes behind the bell. Heroes who slip behind it are hit; adds there are hit too. |
| 1, Muffled | Muffled Toll (`gloam_muffled_toll`) | The bell rocks once without sound; water ripples outward | 1. Toll Ring. **2. Hush, same hexes: the centre, 6.** 3. Winded. | The safe centre is safe once. Stand in it for the ring, then leave before the Hush; push an add into the centre instead. The Winded Bell is the time to unload. |
| 2, Cracked | Undertoll (`gloam_undertoll`), opening | The crack glows; a deep, off-key hum | 1. Undertoll. **2. Backwash, same hexes.** 3. Clapper Swing. | As the Dredger: leave the flower by 3 or Ward up in the centre. |
| 2, Cracked | Verdigris Swing (`gloam_verdigris_swing`) | Barnacles grind; the tentacles tense | 1. Clapper Swing. 2. Clapper Swing, at a new target. **3. Winded: the cracked bell tips.** | The Winded Bell is the moment to break the Barnacle 6 shell with one big hit. |
| 3, Last Peal | Last Peal (`gloam_last_peal`), opening | The ringer's eyes open; the bell swings in a full circle | 1. Toll Ring (5). **2. Hush, same hexes (7).** 3. Clapper Snap. 4. Riposte. | The Muffled Toll returns, louder and followed by a Snap and a Riposte: leave the centre, step away from the bell after the Hush, and stop striking it on the Riposte Bell. |
| 3, Last Peal | Knell (`gloam_knell`) | The bell tolls twice, in tune | 1. Clapper Swing. **2. Backswing, rooted, same facing.** 3. Toll Ring (5). | The Clapper Drill from the first phase, harder. A party that learnt it then knows it now. |

Old Gloam's phases are each about 6 to 9 Bells, so each routine of a phase plays at least once, and the opening routine plays every attempt.

### The Vat-Mother (Night 2)

Boss. 90 HP at 1 player (elite and boss scaling), move 0: she stands in the Great Vat for the whole fight. Kegs, turning them and her adds are in [nights 2 to 5, section 2.7](../campaign/nights-2-5.md#27-the-vat-mother-and-her-kegs). Her attacks:

- **Keg:** a rolling keg down a lane of 8 ([projectiles 4.5](projectiles.md#45-kegs-shots-a-hero-can-turn)), 5, push 1, to the first unit it meets. One Keg rolls a keg for each of 1, 2, 2, 3, 3 or 4 heroes for 1 to 6 heroes alive at the start of the fight. A keg a hero turned deals her 15 and cancels her declared intents and her routine.
- **Slosh:** ring of 6 around her, 4, push 1.

Each phase plays its routines in the order listed. Her tells are not drawn yet; ids are in their own column.

| Phase | Routine | Id | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| 1, Brewing | Roll Out the Barrel | `vat_roll_out` | The shift bell clangs in her chest; hoops creak | 1. Keg. **2. Keg.** | Meet a keg in its lane with a line, area or adjacent card and send it home. |
| 1, Brewing | Slosh and Roll | `vat_slosh_and_roll` | Wort heaves over the vat lip; a deep gurgle | 1. Slosh. **2. Keg.** | Step back from her ring for the Slosh, then into a lane to meet the keg. |
| 2, Boiling Over | Boil Over | `vat_boil_over` | Froth pours from every stave; the bell rings itself | 1. Keg. 2. Slosh. **3. Keg.** | Two volleys around a Slosh: a returned keg cancels the rest of the routine. |
| 2, Boiling Over | Roll Out the Barrel | `vat_roll_out` | As in Brewing | 1. Keg. **2. Keg.** | As in Brewing. |

### Night 3 monsters

The Chancery Cut's monsters ([nights 2 to 5, section 3](../campaign/nights-2-5.md#3-night-3-the-chancery-cut)). Their routine tells are not drawn yet, so their tables give each routine id in a column of its own and the ids are not in the tell table; until the art lands, the routine starts with its caption and no pose. The Dredger and the Bell-Jar Abbess also fight here.

#### Witness

Corrupted citizen (brought home, never killed). 8 HP, threat 2, move 1. Pairs with another Witness. Basic attack: Tape, the hexes strictly between the pair when they share a line at least 2 apart, 3; monsters hit are Blotted. Alternate: Poke, adjacent hex, 2, when the tape is broken.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| In Step | `witness_in_step` | 3 | Any | Two clerks match pace; red tape snaps taut | 1. Tape. **2. Tape, rooted.** | Push one clerk off the line and the tape breaks. Stand off the hexes between them. |

#### Repossessor

Corrupted citizen. 12 HP, threat 3, move 1. Walks to the fight's building. Basic attack: Foreclose, line of 3, 4, push 1. Alternate: Stamp, adjacent hex, 5.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Collect | `repossessor_collect` | 3 | Any | Hoists a door onto one shoulder; keys jangle | 1. Foreclose. **2. Stamp, same facing.** | Kill or stall him before he reaches the hall. A Hold fight is lost if fewer than half the building hexes still stand. |

#### Galley Press

Object. 14 HP, threat 3, move 0, immovable. Basic attack: Wet Type, Slow line of 7, 5.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Roll Out | `galley_roll_out` | 3 | Any | The platen drops; wet type slaps the galley | 1. Reset, quiet, rooted. **2. Wet Type, rooted, Slow.** | Every other Bell it rolls a long Slow line. Turn the press onto a row of monsters. |

### The Auditor (Night 3)

Boss. 90 HP at 1 player (elite and boss scaling), move 1. Indemnity, rows and adds are in [nights 2 to 5, section 3.6](../campaign/nights-2-5.md#36-the-auditor-and-indemnity).

Each phase plays its routines in the order listed. Its tells are not drawn yet; ids are in their own column.

| Phase | Routine | Id | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| 1, Co-sign | Co-sign | `auditor_co_sign` | Two pens dip at once; red tape runs to the clerks | 1. Row, Slow, wall to wall, 4, push 1. **2. Row, Slow.** | Break a tape by killing a bound clerk or pushing it past 3 hexes, then hit the Auditor. |
| 2, Audit | Audit | `auditor_audit` | Eight arms turn a page together; paper tears | 1. Row, Slow. **2. Row, Slow.** | Same as Co-sign; more clerks surface. |
| 3, Closing Bell | Closing Bell | `auditor_closing_bell` | The Closing Bell rings in its ribs; shutters fall | 1. Closing Row, Standard, wall to wall, 4, push 1. **2. Pen Snap: Snap, 6.** 3. Riposte. | The rows come faster. Step off the row, then stop hitting it on the Riposte Bell. |

### The Unrung (Night 4)

Boss. 90 HP at 1 player (elite and boss scaling), move 0, immovable: it stands in the casting pit for the whole fight. The Mould, slag and rings are in [nights 2 to 5, section 4.6](../campaign/nights-2-5.md#46-the-unrung-and-the-mould). Its attacks:

- **Slag Pour:** marked 7-hex flower centred on a hero within 4, 3, and slag on those hexes for 4 Bells.
- **Near ring:** marked ring of 6 around it, 4, push 1 outward. **Far ring:** marked ring of 12, 3, push 1 outward.

Each phase plays its routines in the order listed. Its tells are not drawn yet; ids are in their own column.

| Phase | Routine | Id | Tell | Steps | Outplay |
|---|---|---|---|---|---|
| 1, Moulded | Slag Pour | `unrung_slag_pour` | The mould ticks; slag runs from a crack | 1. Slag Pour. **2. Slag Pour.** | Cards cannot crack the Mould. Drive a Hauler, a Toad blast or a pushed monster into it. |
| 2, Quenched | Step Out, Step In | `unrung_step_out_step_in` | The brass hums; a ring of sound leaves it | 1. Near ring. **2. Far ring.** | Step out of the near ring, then step in before the far ring. |
| 3, Rung | Full Peal | `unrung_full_peal` | The bell wants to be rung; the pit shakes | 1. Near ring. 2. Far ring. **3. Near ring.** | The same step-out, step-in, with a second near ring. Wellsprings are sealed. |
| 3, Rung | Step Out, Step In | `unrung_step_out_step_in` | As in Quenched | 1. Near ring. **2. Far ring.** | As in Quenched. |

### Night 5 monsters

The Constant's monsters ([nights 2 to 5, section 5](../campaign/nights-2-5.md#5-night-5-the-constant)).

#### Hush Acolyte

Corrupted citizen. 9 HP, threat 2, move 1. **Call the Deep**: Slow, marks 2 street hexes within 4; a Spawnling surfaces on each free mark, and a unit standing there takes 2. **Detune**: support, no hexes, interrupted by a hit, a push, a pull, a Lull or death. It alternates the two.

#### Leviathan Tendril

Canal-born, canal-bound. 18 HP, threat 4, move 0, immovable. **Sweep**: Standard, aimed arc of 3 hexes, 5 damage, push 2 clockwise.

#### The Precentor

Boss. 150 HP at 1 player, move 1. Phases Overture, Counter-Peal and Last Verse at 100%, 65% and 30%. Downbeat doubles a live monster intent. Hush is a marked flower, 4. Detune and Double Detune shift notes. Off-Beat Toll is a Slow flower, 10. Baton Jab is an aimed adjacent hit, 6, and a Snap in the last phase. At 0 HP he kneels; the fight ends when the Slumber meter is full.

## 6. Shooters


Shooters fight with slow projectiles ([projectiles](projectiles.md)): a **Shoot** step is declared and telegraphed like any intent, fires on the Bell, and the shot then crosses the board one hex every 2.5 s, hitting the first unit in its way. Their shots hit monsters as readily as heroes, so every shooter is also a Turnabout waiting to happen. Each shooter has at most 3 shots on the board. Their routine tells are not drawn yet ([art guide section 28](../art-audio-guide.md#28-projectiles)), so their tables give each routine id in a column of its own and the ids are not in the tell table. Shooters are not in any Night's tides, the standard simulation encounter or a boss's adds yet; they enter the campaign when the nights after Night 1 are designed.

Shot words in the tables:

- **Shot at a hero within N:** a Shoot along one of its six lines; the first unit on that line within range 6 is the target (projectiles section 4.2).
- **Fan of 3:** three shots fired at once from the three hexes in front of it, along its facing and 60° either side.
- **Two lanes:** two shots side by side, from the hex in front and the hex beside it, both along its facing.
- **Bending:** the shot flies 2 hexes, then turns 60° towards the side its target stood on (projectiles section 4.3). The whole bent path is drawn.
- **Recoil 1:** as it fires, the monster slides 1 hex directly backwards. It is the monster's own movement, not a push: it does not break its shell, but it Bumps whatever is behind it (1 damage to both), and the monster just swims if that hex is canal.

### Bilge Spitter

Canal-born, canal-bound (it stays in canal and Wellspring hexes). 7 HP, threat 2, move 2. A drowned carp swollen with bilge, cheeks like wet sacks, that spits gobs of black canal sludge from the water at anything on the quay. Basic attack: Spit, shot at a hero within 6, Bilge Gob, 4 damage.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Spit and Gulp | `spitter_spit_gulp` | 3 | Any | Cheeks balloon; a wet glug | 1. Gulp, wind-up. **2. Spit, rooted: shot at a hero within 6, 4.** | The Gulp Bell is your warning: be off its lines before it spits, or put a monster or a lamb in the lane. It is canal-bound, so a push that would take it out of the water stops at the edge. |
| Double Gob | `spitter_double_gob` | 2 | A hero within 6; no repeat | Throat pulses twice; a double croak | 1. Spit: shot at a hero within 6, 3. **2. Spit again, rooted, same facing: 3.** | The second gob follows the first down the same lane a Bell later, two hexes behind it. Step out once and stay out; a hero who steps back in after the first gob passes takes the second. It is the easiest shot in the game to shoot down head-on. |
| Retch | `spitter_retch` | 1 | HP below 50% | Rolls belly-up; a long retch | 1. Wind-up. **2. Retch, rooted: fan of 3, 3 each.** 3. Winded. | The fan covers its whole front and the lanes spread apart as they fly. Stand beside it, not in front, or stand far enough out to step between two lanes. Its Winded Bell is the moment to finish it. |

### Lantern Angler

Canal-born. 12 HP, threat 3, move 1. A drowned anglerfish that drags itself up the steps on its fins. Its lure is a ship's lamp with something pale inside, and what it fires is a **Corpse-Light**: a cold wisp that drifts across the street and turns, as if it were looking for someone. Basic attack: Corpse-Light, bending shot at a hero within 6, 5 damage.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Drifting Light | `angler_drifting_light` | 3 | Any | The lure swells to full brightness; a low glassy hum | 1. Wind-up. **2. Corpse-Light, rooted: bending shot at a hero within 6, 5.** | The bend lets it shoot round a monster or a lamb, so cover only works after the turn. Read the hexes past the bend: a monster standing there takes the light instead. |
| Lure | `angler_lure` | 2 | No hero within 2; a hero within 5 | The lure dims to a pinprick; a slow ticking click | 1. Lure: marked single hex on a hero within 5, 1, pull 2 towards the Angler. **2. Corpse-Light, same target: a straight shot (no bend), 5.** | The lure drags you closer, onto its line, and the next shot comes straight. Step sideways after the pull, not back along the line, or let it pull you behind a monster. |
| Snap Jaw | `angler_snap_jaw` | 1 | A hero adjacent | Its jaw unhinges; a wet crack | 1. Wind-up. **2. Bite, rooted: arc of 3, 6.** | A shooter is not helpless up close. Leave the arc during the wind-up, or push another monster in front of its jaw. |

### Hermit Carronade

Canal-born. 16 HP, threat 4, move 1. Guard: Barnacle 3. A hermit crab the size of a cart that has made its shell out of a drowned ship's carronade. It loads barnacles and stones into the barrel with its claws, and the gun still fires. Basic attack: Round Shot, shot at a hero within 6, 5 damage, push 1, Recoil 1.

| Routine | Id | Weight | When | Tell | Steps | Outplay |
|---|---|---|---|---|---|---|
| Load and Fire | `carronade_load_fire` | 3 | Any | Claws ram a stone into the muzzle; an iron scrape | 1. Load, wind-up. **2. Fire, rooted: shot at a hero within 6, 5, push 1. Recoil 1.** | The ball pushes whoever it hits 1 further along its line, into whatever is behind them. The recoil slams the crab into whatever is behind it: leave a monster there for a free Bump. |
| Chain Shot | `carronade_chain_shot` | 2 | 2 or more heroes within 6; no repeat | Swings its shell broadside; a rattle of chain | 1. Load, wind-up. **2. Chain Shot, rooted: two lanes, 4 each, push 1. Recoil 1.** 3. Winded. | Two lanes side by side: move two hexes sideways, or shoot one ball down and stand in its lane. The Winded Bell is when one big hit breaks its shell. |
| Point Blank | `carronade_point_blank` | 2 | A hero adjacent | Digs its legs in and lowers the muzzle; a deep click | 1. Pinch: adjacent hex, 3. **2. Point Blank, rooted, same facing: shot into the hex in front, 6, push 2; a unit that is not Canal-born pushed 2 is knocked down. Recoil 1.** | The muzzle hex is hit the moment it fires, so anything still standing there takes the whole ball. Step off it, or push a monster into it: the crab blasts its own ally two hexes down the street. |

## 7. Measuring it

The simulation records, per monster type: Bells on the board, routines started, routines finished and broken, and for each payoff step whether it hit a hero, an ally of the target, or another monster. A routine that finishes in under half of its starts is too long for its monster, and a routine seen under once per encounter on its nights is too rare to learn. Night 1 telemetry (first-night section 3.9) adds, per player, the share of payoff steps dodged on their first, second and third encounter with each monster; the target is a clear rise by the third.
