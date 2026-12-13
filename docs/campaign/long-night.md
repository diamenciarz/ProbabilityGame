# The Long Night

The endless mode: the party keeps the Constant ringing against wave after wave until the night beats them. It is built from the campaign's districts, monsters, bosses and bag pool ([the First Night](first-night.md), [Nights 2 to 5](nights-2-5.md)) and adds only the rules for generating waves, pacing them and scoring them. Like the campaign it is fighting only.

Timing and dice follow the same basis as Nights 2 to 5: a 5 s Bell, the attention cap (2 new and 3 live telegraphs per hero, 4 live from Fathom 3), and symbol dice that roll themselves ([dice](../rules/dice.md)). Rules and numbers not stated here are in [core rules](../rules/core-rules.md).

---

## 1. A run at a glance

- **Players:** 1 to 6. **Fathom:** chosen once in the lobby, 0 to 8, fixed for the run, purely as the party's choice; the game makes no suggestion.
- **Waves** are fights. Five waves make a **Watch**: three standard waves, an elite wave, then a **Bell wave** with a boss.
- **Between waves:** no pick and no Workshop; the next wave's district and threat are shown (section 5.1).
- **Between Watches:** a **Rest** (section 5.4).
- **Decks** are each class's fixed deck (core rules 16.3). **Bags:** before the run each hero takes up to 4 bags from the campaign's pool, and each Bell wave cleared awards bags into it (section 5.2).
- **The run ends** when the party loses a wave (section 6). The score is banked wave by wave.

```mermaid
flowchart LR
  W1[Wave] --> W2[Wave] --> W3[Wave] --> W4[Elite wave] --> B[Bell wave: boss] --> R[Rest] --> W1
```

| Beat | Length (practised party) |
|---|---|
| Standard wave | 50 to 90 s |
| Elite wave | 70 to 100 s |
| Bell wave | 90 to 130 s |
| Between waves | about 10 s (the host's Continue moves everyone on) |
| Rest | about 30 s |
| One Watch | about 9 to 10 minutes |

The target for a practised party at Fathom 1 is a run of about 20 waves, about 40 minutes (section 8.2).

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
- The curve rises for two Watches and then holds at 1.40, so a wave never grows past about 1.4 standard fights (about 70 to 120 s). From then on the run gets harder through **Deepening**, not size.
- **Deepening:** from wave 11, and every 5 waves after (11, 16, 21 and so on), every monster intent deals +1 damage, stacking with Fathom's damage steps.
- **Surfacing:** 35% of the budget is on the board at Bell 0; the rest surfaces over Bells 1 to 8 when g(w) is under 1.0, and over Bells 1 to 12 from 1.0, never past the monster cap (8 + 3N).
- **Fathom** adds its usual +10% threat and +10% monster HP per level and its damage steps at 2, 4, 6 and 8.
- **The Leviathan Surge** runs in every standard and elite wave in the Constant, as on Night 5 (core rules 6.4), and nowhere else.

### 2.2 The district of a wave

Every wave takes place in one **district**: one of the campaign nights the party's host has unlocked (section 7). The district sets the arena (one of that night's fight arenas, chosen at random without repeats inside a Watch), the arena's objective (core rules 10.1), and the **home roster** the wave draws from. Each Watch moves through districts in campaign order, so a run that has every night unlocked visits the Tallow Reach, then the Brewery Wharves, then the Chancery Cut, and so on, and loops.

| District | Home roster |
|---|---|
| The Tallow Reach | Spawnling, Brinebloat, Drowned Citizen, Toll-Taker, Lamprey, Choir Singer |
| The Brewery Wharves | Spawnling, Brinebloat, Drayman, Hop Bine, Head of Froth, Dredger |
| The Chancery Cut | Spawnling, Drowned Citizen, Witness, Repossessor, Galley Press, Lamprey, Dredger |
| The Foundry Locks | Spawnling, Toll-Taker, Slag Hauler, Riveter, Kiln Toad, Lamprey, Dredger |
| The Constant | Spawnling, Drowned Citizen, Hush Acolyte, Leviathan Tendril, Choir Singer, Lamprey |

A wave may also take **one guest**: one monster type from any other unlocked district's roster, chosen at random, spending at most 25% of the budget.

### 2.3 Roles

Every monster carries one **role** in its data (stored in `EnemyData.keywords`). Roles are what the mixing rules count.

| Role | What it does on the board | Monsters |
|---|---|---|
| **Fodder** | Small, fast, many: fills space, feeds bursts and drownings | Spawnling, Brinebloat |
| **Line** | Aimed lines that cross the board: the main Turnabout source | Drowned Citizen, Toll-Taker, Lamprey, Witness pair |
| **Mover** | Moves units, its own or others: pulls, charges, radial pushes, sweeps | Slag Hauler, Kiln Toad, Leviathan Tendril |
| **Artillery** | Marked or long Slow attacks from range | Choir Singer, Galley Press |
| **Heavy** | Has a heavy Slow attack (core rules 6.4) | Dredger, Bell-Jar Abbess (elite) |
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
| Support | at most 1 Support monster per 2 heroes, at least 1 | support only matters with targets; more is clutter |
| Raider | only in arenas with a Defend or Hold objective; at most 1 per hero | buildings need a fair chance |
| Distinct types | at most 5 monster types per wave, and at most 2 types the profile has met fewer than 3 times | a wave a player can learn in one look |
| Pairs | Witnesses always come as a pair (4 threat) | their intent needs both |
| Canal | Canal-bound monsters (Leviathan Tendril) only in arenas with canal hexes next to streets | melee parties must reach them |

4. **Round off.** Spend what is left on Fodder. Threat that cannot be spent rounds up to one Spawnling.
5. **Check the attention cap.** The cap is enforced at runtime (a monster that would break it waits a Bell), but the generator rerolls a mix whose Line, Artillery and Heavy threat together exceed 60% of the budget, because such a mix would mostly wait.

### 2.5 Bell waves: bosses

Every 5th wave is a **Bell wave**: one campaign boss on its own arena, with its phases, adds and scaling exactly as in the campaign (boss HP × (0.5 + 0.5N), the add list repeated once per player, at most 4 + 2N adds alive).

- **Rotation:** Old Gloam, the Vat-Mother, the Auditor, the Unrung, the Precentor, in campaign order, using only bosses the host has unlocked. When the rotation loops, each boss returns **Deeper**: +15% boss HP and +10% add threat per loop.
- **Bell-wave objective:** the boss's own rules apply. The Precentor's Bell wave is the Night 5 finale whole: the stave, the Choir's song, the two Tuning Weights and the Leviathan, won when he is beaten and the Slumber meter is full ([Nights 2 to 5](nights-2-5.md) section 5.6). Which Weight does what is drawn again for each Precentor wave.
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

- **Joining and leaving.** A player may join or leave between waves; the next wave is generated for the new count. A joining hero starts at full HP with up to 4 bags from the campaign's pool, so there is nothing to catch up on.
- **Fathom** is fixed for the run. Omens are not used in the Long Night. Easings the campaign has unlocked may be chosen in the lobby; they do not change the score.
- **Burdens and Boons** (core rules 12.4) work as in the campaign and do not change the score.

---

## 5. Pacing: rests and bags

### 5.1 After every wave

There is no reward pick and no Workshop: decks are fixed (core rules 16.3). The screen shows the next wave's district and threat, and heroes may hand bags to each other.

### 5.2 Bags

Before the run each hero takes up to 4 bags from the campaign's pool, as before a Night. Each Bell wave cleared awards one bag per hero into the pool at the Long Night's curve centre for that wave and the Fathom played ([dice 8.7](../rules/dice.md#87-the-bag-pool)); the bags are in the pool for the next Rest and for the campaign.

### 5.3 HP between waves

HP carries from wave to wave as it does from fight to fight in a campaign night: each hero heals 30% of max HP after every won wave. A careless wave costs something later, and the Rest is worth reaching.

### 5.4 The Rest (after every Bell wave)

After each Watch's boss, the party rests at a lamplit stop in the district:

- every hero heals to full HP, and Lantern Ghosts return at full HP;
- heroes may trade bags with each other and swap bags with the campaign's pool, including the ones just awarded (a hero still holds at most 4, [dice 4.2](../rules/dice.md#42-how-many-bags));
- the next Watch's district is shown, with its home roster and the Deepening count.

There is no card pick: the Rest's reward is the healing and the new bags.

---

## 6. Defeat

- A wave is lost when every hero is Down or a Ghost, or when its objective fails (core rules 10.1).
- A loss ends the run. Pressing **End the night** between waves also ends it and banks the score.
- A run can be **saved and left** between waves by the host and resumed later with the same party size.

---

## 7. Reusing the campaign

| Campaign content | Long Night use |
|---|---|
| Classes | The classes the campaign has unlocked; no class appears twice in a party |
| Districts (nights) | Unlocked for the Long Night when the campaign clears that night. Night 1 alone opens the mode with the Tallow Reach only. |
| Fight arenas | The arena pool of each district; boss arenas only for Bell waves |
| Monsters | The home rosters (section 2.2), with roles in their data |
| Bosses | Bell-wave rotation (section 2.5) |
| Bags | Taken from and awarded into the campaign's pool ([dice 8.7](../rules/dice.md#87-the-bag-pool)) |
| Objectives | Each arena keeps its objective (core rules 10.1); a Hold wave is lost if its building falls below half |
| Hints | Off in the Long Night except the one-time hint for a monster the profile has never met |
| Story | One painted panel at the start ("Keep the Bell ringing until dawn") and one at the end, which names the wave reached and the district where the night ended |


---

## 8. Score

### 8.1 The formula

**Wave score = 10 × threat cleared + feats**, and **run score = the sum of wave scores**. The end screen shows it beside the Fathom, the Easings and the party size; no setting changes it. Bell waves count the boss as 30 threat plus its adds.

Feats reward the plays the game is built around, not speed or raw damage:

| Feat | Points |
|---|---|
| Turnabout kill (a monster killed by another monster's intent) | 20 |
| Detune interrupted | 5 |
| Answer | 3 |
| Building hex saved | 15 |
| Citizen brought home (a corrupted citizen beaten) | 10 |
| Wave with nobody Down | +10% of that wave's score |

- **Spam does not score.** Threat cleared is the same however fast it goes, and every feat comes from a planned play. There is no time bonus.
- **Party score** is shared; the end screen also shows each hero's feats.
- The profile keeps its best run score and furthest wave per party size; there are no leaderboards.

### 8.2 Expected run length

Target: a practised party at Fathom 1 reaches a median of about wave 20 (four Watches, about 40 minutes); one Fathom lower plays about an hour, one higher about 25 minutes. Run length comes from the per-wave loss rate, which rises with the wave curve, the Fathom threat and HP increases, and the damage steps (Fathom and Deepening), and falls with the bags the party brings and wins. The simulation measures it on whole runs; there is no current estimate.

### 8.3 HP lost per wave

Using the HP model of [Nights 2 to 5](nights-2-5.md#7-night-5-scaling-estimates), a solo hero at Fathom 0 loses about 11 HP in wave 1 (a short wave) and about 12 to 14 from wave 10, as the bags keep pace with the curve (this estimate assumed a growing deck as well; decks are now fixed, so it needs a rerun); each Deepening step then adds about 3. Waves start under the 15 to 25 HP target so a run warms up, reach it after the first or second Deepening (waves 11 to 16), and pass it after that: Deepening, not wave size, is what ends a run.

---

## 9. Data

The Long Night needs no new effect kinds beyond those of [Nights 2 to 5](nights-2-5.md#6-data-and-code-needed). It needs:

| Resource | Contents |
|---|---|
| `LongNightData` (`data/long_night/long_night.tres`) | The wave curve g(w), Watch length (5), elite-wave index (4), Deepening start and step (11, 5), surfacing Bells (8 and 12), the mixing limits of section 2.4, the boss rotation and the Deeper increments, and the score values of section 8 |
| `EnemyData.keywords` | One role per monster: `fodder`, `line`, `mover`, `artillery`, `heavy`, `support`, `raider` |
| `DistrictData` | A night's Long Night entry: its arenas, home roster and boss; built from its `NightData` |
| `EliteAffixData` (`data/long_night/affixes/`) | The five affixes, each a guard, a `snap_intent`, `start_statuses` or the `ink_aim` flag |
| Run state | A `LongNightRun` beside `CampaignRun`: wave number, Watch, HP per hero, bags per hero, score, seed |

New hooks: the generator itself, the `ink_aim` declare rule, and Riposte's new `When` (after an intent that hits nothing).

---

## 10. Pillar check

| Pillar | How the Long Night serves it | Risk | Guard |
|---|---|---|---|
| High dopamine | A new district every Watch, a boss, a Rest and new bags every 5 waves, a score that rises on Turnabouts and Answers | Waves blur together | Each Watch moves to a new district with its own arenas and monsters, and ends on a boss |
| Readable telegraphs | Waves use only campaign monsters, at most 5 types and 2 the player barely knows; role limits cap Movers and Artillery; the attention cap holds at runtime | Generated mixes that stack threats on one hero | The 60% Line, Artillery and Heavy reroll |
| Timing choice matters | Score has no speed term, and feats come from Answers and Turnabouts | Endless modes reward farming | Threat cleared is fixed per wave, so there is nothing to farm |
| Deep but easy to graph | Every rule is a multiplier on the standard budget or a role count; no Long Night monster or effect is new | Hidden escalation | The next wave's district, threat and the Deepening count are shown before it starts |
| Co-op 1 to 6 | Standard scaling, HP carried between waves, bag trades at Rests, Burdens and Boons for mixed skill | Six-player chaos at high waves | The curve caps at 1.40 standard; escalation is damage, which does not add bodies |
| Fighting only | Every beat is a fight or a short Rest | none | none |
