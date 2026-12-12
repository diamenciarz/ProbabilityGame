# The Long Night

The endless mode: the party keeps the Constant ringing against wave after wave until the night beats them. It is built from the campaign's districts, monsters, bosses and rewards ([the First Night](first-night.md), [Nights 2 to 5](nights-2-5.md)) and adds only the rules for generating waves, pacing them and scoring them. Like the campaign it is fighting only.

Timing and dice follow the same basis as Nights 2 to 5: a 5 s Bell, the attention cap (2 new and 3 live telegraphs per hero, 4 live from Fathom 3), dice that roll themselves, and cards whose rolls only add Bonuses. Rules and numbers not stated here are in [core rules](../rules/core-rules.md).

---

## 1. A run at a glance

- **Players:** 1 to 6. **Fathom:** chosen once in the lobby, 0 to 8, fixed for the run. The lobby suggests one from the party's average Renown, as for the campaign.
- **Waves** are fights. Five waves make a **Watch**: three standard waves, an elite wave, then a **Bell wave** with a boss.
- **Between waves:** every hero makes one reward pick (cards, dice or relics, as in the campaign) and the next wave's district and threat are shown.
- **Between Watches:** a **Rest**, then a **Tide Mark** (section 5).
- **Decks** start from the class starter deck and grow through the run; they do not reset, but the deck limits (core rules 16.3) still apply. A **Workshop** follows every 3rd wave (core rules 16.3).
- **The run ends** when the party loses a wave, unless it still has its **Lantern Vigil** (section 6). The score is banked wave by wave.

```mermaid
flowchart LR
  W1[Wave] --> P1[Pick] --> W2[Wave] --> P2[Pick] --> W3[Wave] --> WS[Pick + Workshop] --> W4[Elite wave] --> P4[Pick] --> B[Bell wave: boss] --> R[Rest + Tide Mark] --> W1
```

| Beat | Length (practised party) |
|---|---|
| Standard wave | 50 to 90 s |
| Elite wave | 70 to 100 s |
| Bell wave | 90 to 130 s |
| Reward pick | about 20 s (the host's Continue moves everyone on) |
| Workshop | about 40 s |
| Rest and Tide Mark | about 45 s |
| One Watch | about 9 to 10 minutes |

A typical run at the suggested Fathom ends around wave 20, about 40 minutes (section 8.2).

---

## 2. Wave generation

### 2.1 Threat budget per wave

Each wave spends a threat budget on monsters, using the same rules as any encounter (core rules section 11):

**Budget(w) = 23 × (1.5N − 0.5) × (1 + 0.1F) × g(w)**

where w is the wave number counting from 1, N the player count, F the Fathom, and g(w) the **wave curve**:

| Wave | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 to ∞ |
|---|---|---|---|---|---|---|---|---|---|---|
| g(w) | 0.70 | 0.78 | 0.86 | 0.94 | Bell | 1.10 | 1.18 | 1.26 | 1.34 | 1.40 |

- Bell waves (every 5th) use a boss instead of the curve (section 2.5). Elite waves use the curve like any wave.
- The curve rises for two Watches and then holds at 1.40, so a wave never grows past about 1.4 standard fights (about 70 to 120 s). From then on the run gets harder through **Deepening** and **Tide Marks**, not size.
- **Deepening:** from wave 11, and every 5 waves after (11, 16, 21 and so on), every monster intent deals +1 damage, stacking with Fathom's damage steps.
- **Surfacing:** 35% of the budget is on the board at Bell 0; the rest surfaces over Bells 1 to 8 when g(w) is under 1.0, and over Bells 1 to 12 from 1.0, never past the monster cap (8 + 3N).
- **Fathom** adds its usual +10% threat and +10% monster HP per level, its damage steps at 2, 4, 6 and 8, and the Leviathan Surge from Fathom 1.

### 2.2 The district of a wave

Every wave takes place in one **district**: one of the campaign nights the party's host has unlocked (section 7). The district sets the arena (one of that night's fight arenas, chosen at random without repeats inside a Watch), the building defended, and the **home roster** the wave draws from. Each Watch moves through districts in campaign order, so a run that has every night unlocked visits the Tallow Reach, then the Brewery Wharves, and so on, and loops.

| District | Home roster |
|---|---|
| The Tallow Reach | Spawnling, Brinebloat, Drowned Citizen, Toll-Taker, Lamprey, Choir Singer |
| The Brewery Wharves | Spawnling, Brinebloat, Drowned Citizen, Drayman, Wort Gulper, Lamprey, Dredger |
| The Chancery Cut | Spawnling, Drowned Citizen, Witness, Repossessor, Galley Press, Lamprey, Dredger |
| The Foundry Locks | Spawnling, Toll-Taker, Slag Hauler, Riveter, Kiln Toad, Lamprey, Dredger |
| The Constant | Spawnling, Drowned Citizen, Hush Acolyte, Leviathan Tendril, Choir Singer, Galley Press |

A wave may also take **one guest**: one monster type from any other unlocked district's roster, chosen at random, spending at most 25% of the budget.

### 2.3 Roles

Every monster carries one **role** in its data (stored in `EnemyData.keywords`). Roles are what the mixing rules count.

| Role | What it does on the board | Monsters |
|---|---|---|
| **Fodder** | Small, fast, many: fills space, feeds bursts and drownings | Spawnling, Brinebloat |
| **Line** | Aimed lines that cross the board: the main Turnabout source | Drowned Citizen, Toll-Taker, Lamprey, Drayman, Witness pair |
| **Mover** | Moves units, its own or others: pulls, charges, radial pushes, sweeps | Wort Gulper, Slag Hauler, Kiln Toad, Leviathan Tendril |
| **Artillery** | Marked or long Slow attacks from range | Choir Singer, Galley Press |
| **Dread** | Has a Dread intent | Dredger, Bell-Jar Abbess (elite) |
| **Support** | Changes other monsters or the board without hurting heroes directly | Riveter, Hush Acolyte |
| **Raider** | Prefers buildings | Repossessor |

### 2.4 Mixing rules

The generator builds each wave in this order, with the host's seeded RNG:

1. **Elites first.** Place the wave's elites (section 3), each paid from the budget.
2. **Fodder floor.** Spend 20 to 30% of the budget on Fodder.
3. **Roles.** Fill the rest from the home roster (plus the guest) by role, at random, under these limits:

| Rule | Limit | Why |
|---|---|---|
| Line | at least 1 type in every wave | every wave has a Turnabout to find |
| Mover | at most 30% of the budget | pushes and pulls everywhere make telegraphs unreadable |
| Artillery | at most 25% of the budget | ranged attacks pile onto one hero |
| Dread | at most 1 Dread monster per hero; at most 1 per wave at Fathom 0 to 2 for a solo hero | the one-Dread-per-hero rule (core rules 6.4) |
| Support | at most 1 Support monster per 2 heroes, at least 1 | support only matters with targets; more is clutter |
| Raider | only in arenas with an objective building; at most 1 per hero | buildings need a fair chance |
| Distinct types | at most 5 monster types per wave, and at most 2 types the profile has met fewer than 3 times | a wave a player can learn in one look |
| Pairs | Witnesses always come as a pair (4 threat) | their intent needs both |
| Canal | Canal-bound monsters (Wort Gulper, Leviathan Tendril) only in arenas with canal hexes next to streets | melee parties must reach them |

4. **Round off.** Spend what is left on Fodder. Threat that cannot be spent rounds up to one Spawnling.
5. **Check the attention cap.** The cap is enforced at runtime (a monster that would break it waits a Bell), but the generator rerolls a mix whose Line, Artillery and Dread threat together exceed 60% of the budget, because such a mix would mostly wait.

### 2.5 Bell waves: bosses

Every 5th wave is a **Bell wave**: one campaign boss on its own arena, with its phases, adds and scaling exactly as in the campaign (boss HP × (0.5 + 0.5N), the add list repeated once per player, at most 4 + 2N adds alive).

- **Rotation:** Old Gloam, Mother Barm, the Auditor, the Unrung, the Precentor, in campaign order, using only bosses the host has unlocked. When the rotation loops, each boss returns **Deeper**: +15% boss HP and +10% add threat per loop.
- **Bell-wave objective:** the boss's own building rules apply. The finale's Critical building (the Constant) stays critical: losing it loses the wave.
- A Bell wave is never also an elite wave.

---

## 3. Elites

Elite waves (every 4th wave in a Watch) and the later standard waves have extra elites on top of the standard count by party size (core rules section 11):

| Waves | Elites added (on top of the party-size count) |
|---|---|
| Elite waves 4 and 9 | +1 |
| Elite waves from 14 | +2 |
| Standard waves from 21 | +1 |

An elite is either the **Bell-Jar Abbess** (6 threat, as written) or a **promoted** Line, Mover or Artillery monster with one **elite affix**. A promoted monster has ×2 HP and ×2 threat (paid from the budget), counts as an elite for HP scaling (× (0.5 + 0.5N)), and shows its affix as an icon over it.

| Affix | Effect | Built from |
|---|---|---|
| **Barnacled** | Barnacle 4 | the existing guard |
| **Riposting** | Riposte at the Bell after each of its intents that hits nothing | the existing guard with a new `When` |
| **Snapping** | Gains a Snap intent: aimed adjacent hex, its intent's damage, at most once every 3 Bells | `snap_intent` |
| **Swollen** | Spawns with Proving 4: it bursts big, on its friends if you steer it | `start_statuses` |
| **Inked** | Its aimed intent rotates to cover a hero once, as it is declared, if it would otherwise cover none | a declare-time rule on `EnemyData` (`ink_aim`) |

- At most one elite per hero has a Dread intent (the Abbess counts).
- Affixes never add a second telegraph to the elite. Snapping is the one exception, and Snaps already count towards the attention cap.

---

## 4. Player count and Fathom

The Long Night scales by the same rules as every encounter, so there is no separate table to balance:

| Players | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Threat multiplier (1.5N − 0.5) | 1.0 | 2.5 | 4.0 | 5.5 | 7.0 | 8.5 |
| Budget, wave 1, Fathom 0 | 16 | 40 | 64 | 89 | 113 | 137 |
| Budget, wave 10 on, Fathom 0 | 32 | 80 | 129 | 177 | 225 | 274 |
| Elites in a standard wave | 0 | 0 | 1 | 1 | 2 | 2 |
| Monster cap (8 + 3N) | 11 | 14 | 17 | 20 | 23 | 26 |
| Boss HP multiplier (0.5 + 0.5N) | 1.0 | 1.5 | 2.0 | 2.5 | 3.0 | 3.5 |
| Solo extras | HP × 1.25, Last Breath once per wave | | | | | |

- **Joining and leaving.** A player may leave between waves; the next wave is generated for the new count. Nobody joins mid-run (a fresh run is a new lobby).
- **Fathom** is fixed for the run so scores compare cleanly. Omens are added through Tide Marks (section 5); Easings may be chosen in the lobby and lower the score as usual (−20% each).
- **Burdens and Boons** (core rules 12.4) work as in the campaign and change that player's share of the score only.

---

## 5. Pacing: rest and reward beats

### 5.1 After every wave

Every hero makes one reward pick: 1 of 3 cards, 1 of 2 dice rewards (a Satchel die or a face etching), or 1 of 2 relics, or skip. Relics in the Long Night last the whole run, at most 3 per hero; taking a 4th replaces one. The pools are the union of every unlocked night's pools.

### 5.2 Workshops

After waves 3, 8, 13 and so on (the 3rd wave of each Watch) the party visits a Workshop: remove or upgrade one card, as in core rules 16.3.

### 5.3 Wounds

Every wave starts at full HP, as campaign fights do. What carries over is **Wounds**:

- A hero who goes Down in a wave takes 1 Wound; a hero who becomes a Lantern Ghost takes 2. A solo hero who uses Last Breath takes 1.
- Each Wound lowers that hero's max HP by 3 until the next Rest. At most 3 Wounds per hero.
- Wounds show on the hero's HUD panel as cracked lamp icons, so the party sees who is fragile.

Wounds make a careless wave cost something later without draining HP every fight, and they make the Rest worth reaching.

### 5.4 The Rest (after every Bell wave)

After each Watch's boss, the party rests at a lamplit stop in the district:

- every Wound heals and Lantern Ghosts return in full;
- each hero picks one **Boon** for the rest of the run, 1 of 3 (section 5.6);
- the party takes a **Tide Mark** (section 5.5).

### 5.5 Tide Marks

At each Rest the host is offered 2 Omens and must take 1 (the party can ping a preference). Omens stack for the rest of the run, and each raises the score multiplier by ×1.2. The pool is the five Omens of core rules 12.2 plus these:

| Omen | Effect |
|---|---|
| **Black Water** | Every wave has one more guest type (still at most 25% of the budget each). |
| **Choir in the Fog** | Hush Acolytes may appear in every district. |
| **Low Tide** | Wellsprings bubble for half a Bell instead of a full Bell before a monster surfaces. |
| **Rusted Bells** | Elite waves add one more elite. |
| **Gnawed Rope** | Building hexes have 8 HP instead of 12. |

An Omen already taken is not offered again; when the pool is empty, a Tide Mark adds one more Deepening step instead.

### 5.6 Boons

| Boon | Effect |
|---|---|
| **Second Lamp** | +3 max HP for the rest of the run. |
| **Keeper's Patience** | Your Answers lock the slot for 40% of its cooldown instead of half. |
| **Ringer's Ear** | Your Volley window is 0.5 s longer. |
| **Spare Satchel** | Your Satchel group rolls 0.5 s sooner. |
| **Old Habits** | Upgrade one card now. |
| **Gloves Off** | Your cards deal +1 damage to elites and bosses. |

Each Boon can be taken once per run.

---

## 6. Defeat and the Lantern Vigil

- A wave is lost when every hero is Down or a Ghost, or when a Critical building falls.
- Once per run, the party has a **Lantern Vigil**: after a loss it may replay the wave from the start (same mix, new seed for dice), with every hero at full HP and their Wounds kept. A wave won on a Vigil scores half.
- A second loss ends the run. Pressing **End the night** at any reward screen also ends it and banks the score.
- A run can be **saved and left** between waves by the host and resumed later with the same party size; a resumed run's score is marked as resumed on the leaderboard.

---

## 7. Reusing the campaign

| Campaign content | Long Night use |
|---|---|
| Districts (nights) | Unlocked for the Long Night when the host's profile clears that night. Night 1 alone opens the mode with the Tallow Reach only. |
| Fight arenas | The arena pool of each district; boss arenas only for Bell waves |
| Monsters | The home rosters (section 2.2), with roles in their data |
| Bosses | Bell-wave rotation (section 2.5) |
| Relics, etchings, card pools | The union of every unlocked night's pools |
| Building objectives | Each arena keeps its building; Hold objectives give their Renown bonus |
| Hints | Off in the Long Night except the one-time hint for a monster the profile has never met |
| Story | One painted panel at the start ("Keep the Bell ringing until dawn") and one at the end, which names the wave reached and the district where the night ended |

Renown earned in the Long Night counts towards permanent unlocks at 50% of the campaign rate, so the campaign stays the faster path to new cards.

---

## 8. Score

### 8.1 The formula

**Wave score = 10 × threat cleared + feats**, and **run score = the sum of wave scores × (1 + 0.15F) × 1.2 for each Omen × 0.8 for each Easing**. Bell waves count the boss as 30 threat plus its adds.

Feats reward the plays the game is built around, not speed or raw damage:

| Feat | Points |
|---|---|
| Turnabout kill (a monster killed by another monster's intent) | 20 |
| Combo fired | 10 |
| Volley card at ×1.75 | 5 |
| Answer | 3 |
| Building hex saved | 15 |
| Citizen brought home (a corrupted citizen beaten) | 10 |
| Wave with nobody Down | +10% of that wave's score |

- **Spam does not score.** Threat cleared is the same however fast it goes, and every feat comes from a planned play. There is no time bonus.
- **Party score** is shared; the end screen also shows each hero's feats.
- **Leaderboards** are kept per party size bracket (solo, 2 to 3, 4 to 6) and per Fathom, with friends and global views.
- **Tonight's Tide:** a daily run with a fixed seed, fixed districts and fixed Tide Mark offers, scored on its own board, so every party faces the same waves.

### 8.2 Expected run length

From the per-fight loss rates in core rules 14.3 (the batch bot loses about 0.5%, 2%, 7% and 12% of standard fights at Fathom 0 to 3), fitted to a difficulty index that multiplies a wave's threat share, the Fathom threat and HP increases, the damage steps (Fathom and Deepening), the Surge and the Tide Marks (about ×1.08 each), and divides by deck growth (+3% per pick for the first 8 picks, +1% after), with one Lantern Vigil:

| Fathom | Median last wave | Mean last wave | Loss chance at wave 10 | Loss chance at wave 20 |
|---|---|---|---|---|
| 0 | 27 | 26.6 | 1% | 7% |
| 1 | 20 | 19.7 | 4% | 18% |
| 2 | 13 | 13.1 | 14% | 43% |
| 4 | 7 | 6.7 | 52% | 81% |

The model holds Renown fixed. Because the lobby suggests a Fathom from Renown, a party at its suggested Fathom should sit near the Fathom 1 row: a median run of about 20 waves, four Watches, about 40 minutes. A skilled party one Fathom below its suggestion can play an hour; one above it, about 25 minutes. The simulation must confirm these.

### 8.3 HP lost per wave

Using the HP model of [Nights 2 to 5](nights-2-5.md#72-clear-time-and-hp-lost), a solo hero at Fathom 0 loses about 11 HP in wave 1 (a short wave) and about 12 to 14 from wave 10, as the deck keeps pace with the curve; each Deepening step then adds about 3. Waves start under the 15 to 25 HP target so a run warms up, reach it after the first or second Deepening (waves 11 to 16), and pass it after that: Deepening and Tide Marks, not wave size, are what end a run.

---

## 9. Data

The Long Night needs no new effect kinds beyond those of [Nights 2 to 5](nights-2-5.md#6-data-and-code-needed). It needs:

| Resource | Contents |
|---|---|
| `LongNightData` (`data/long_night/long_night.tres`) | The wave curve g(w), Watch length (5), elite-wave index (4), Workshop index (3), Deepening start and step (11, 5), surfacing Bells (8 and 12), the mixing limits of section 2.4, the boss rotation and the Deeper increments, the Vigil, and the score values of section 8 |
| `EnemyData.keywords` | One role per monster: `fodder`, `line`, `mover`, `artillery`, `dread`, `support`, `raider` |
| `DistrictData` | A night's Long Night entry: its arenas, home roster and boss; built from its `NightData` |
| `EliteAffixData` (`data/long_night/affixes/`) | The five affixes, each a guard, a `snap_intent`, `start_statuses` or the `ink_aim` flag |
| `ModifierData` | The five new Omens; Boons as personal modifiers |
| Run state | A `LongNightRun` beside `CampaignRun`: wave number, Watch, Wounds per hero, Vigil used, Omens taken, score, seed |

New hooks: the generator itself, Wounds on max HP, the `ink_aim` declare rule, Riposte's new `When` (after an intent that hits nothing), and the Omens' rules (extra guest, Acolytes anywhere, half-Bell bubbling, extra elite, building HP).

---

## 10. Pillar check

| Pillar | How the Long Night serves it | Risk | Guard |
|---|---|---|---|
| High dopamine | A pick after every wave, a boss every 5, a Boon at every Rest, a score that rises on Turnabouts and combos, a daily shared seed | Waves blur together | Each Watch moves to a new district with its own arenas and monsters, and ends on a boss |
| Readable telegraphs | Waves use only campaign monsters, at most 5 types and 2 the player barely knows; role limits cap Movers and Artillery; the attention cap holds at runtime | Generated mixes that stack threats on one hero | The 60% Line, Artillery and Dread reroll, and the per-hero Dread limit |
| Timing choice matters | Score has no speed term, feats come from Answers, Volleys, combos and Turnabouts, and Keeper's Patience and Ringer's Ear reward timed play | Endless modes reward farming | Threat cleared is fixed per wave, so there is nothing to farm |
| Deep but easy to graph | Every rule is a multiplier on the standard budget or a role count; no Long Night monster or effect is new | Hidden escalation | The next wave's district, threat and the Deepening count are shown before it starts |
| Co-op 1 to 6 | Standard scaling, per-size leaderboards, Wounds shown per hero, Burdens and Boons for mixed skill | Six-player chaos at high waves | The curve caps at 1.40 standard; escalation is damage and Omens, which do not add bodies |
| Fighting only | Every beat is a fight or a pick | none | none |
