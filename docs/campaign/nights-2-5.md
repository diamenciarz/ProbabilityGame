# Nights 2 to 5

The campaign after [the First Night](first-night.md): four more canal districts, one a night, ending in the finale at the Constant, the city's great Bell. This document has the story, the district maps, the fights, the new enemies and bosses, the rewards and what each night teaches. Game feel, hints and the reward screen work as in the First Night; rules and numbers are in [core rules](../rules/core-rules.md), [elements](../rules/elements.md) and the [class overview](../classes/overview.md). The endless mode that reuses this content is [the Long Night](long-night.md).

Every table maps onto data, one row per resource. All monster figures are at 1 player and Fathom 0, scaled by the standard rules (core rules sections 11 and 12).

**Timing and dice basis.** These nights are written for the timing model in `docs/design/timing.md`: a **5 s Bell**, a 2.5 s half-Bell for Snaps, Slow intents with 10 s of warning, the attention cap of 2 new and 3 live telegraphs per hero (4 live from Fathom 3), dice groups that **roll themselves**, dice with no Blank or Crack faces except where a class trait uses Cracks, and cards whose rolls only add **Bonuses** (Face, Pair, Triple, Run, Sum, Match) on top of a baseline that works with an empty Tray. Rule durations are given in Bells, so they hold if the Bell changes again.

The story follows the recommended through-line; the alternatives are in [section 9](#9-story-directions-for-stan).

---

## 1. The campaign at a glance

### 1.1 The story

Lockhaven's great Bell, **the Constant**, has rung every five seconds for three hundred years. Its beat is not only a clock: it keeps the thing under the city asleep. That thing is **the Leviathan of the Locks**, and the canals are its veins. Each night the Leviathan's breath pushes something new up through the water.

Someone is teaching the city's lesser bells to ring on the Leviathan's beat instead. The **Quiet Choir**, citizens who have heard the canal sing and want the Constant to stop, are led by **the Precentor**, once master of the cathedral choir, who lost his voice to the canal and found another one there. Each night the party silences one turned bell. Each bell they silence tells them where the next one is.

| Night | District | Turned bell | Boss | The Choir's plan, as the party learns it |
|---|---|---|---|---|
| 1 | The Tallow Reach | The sunken first bell | Old Gloam, the Sunken Bell | A drowned bell rings back at something upriver |
| 2 | The Brewery Wharves | The brewery's shift bell, inside the Great Vat | Mother Barm, the Vat Bell | A score is found: "Counter-Peal for Five Bells", signed P. |
| 3 | The Chancery Cut | The Exchange's Closing Bell | The Auditor | The Choir has sold the city's debts to the deep and bought the Bell Foundry |
| 4 | The Foundry Locks | A new bell, cast in canal water | The Unrung | The Unrung was cast to drown out the Constant; its one toll makes the Constant falter |
| 5 | The Constant | The great Bell itself | The Precentor, and the Hand of the Leviathan | The finale |

Tone stays as the vision sets it: funny on the surface (a bailiff repossessing a lamp-post, a toad full of steam), sincere underneath. Corrupted citizens are brought home, never killed (First Night section 1.9), and the night summary counts them.

### 1.2 What a night looks like

From Night 2 the district map **branches**. Every route is 3 fights and the boss, with a Workshop after the second fight and, on Nights 2 to 4, an optional **Detour**: a fourth, harder fight with a better reward and a second Workshop after it.

```mermaid
flowchart LR
  F1[Fight 1, fixed] --> A[Fight 2a]
  F1 --> B[Fight 2b]
  A --> W[Workshop]
  B --> W
  W --> C[Fight 3a]
  W --> D[Fight 3b]
  C --> X{Detour?}
  D --> X
  X -->|yes| DT[Detour fight] --> W2[Second Workshop] --> BOSS[Boss]
  X -->|no| BOSS
```

- **Choosing a branch.** The map shows each node's arena, the building it defends, the enemy types met there (new ones marked with a star), its threat as a share of a standard fight, and its reward tag. Any player can ping a node; the host confirms. Solo, the player picks.
- **Reward tags.** Every node offers all three reward kinds (First Night section 3.6). A tag adds one thing on top: **Cards+** (choose 1 of 4 cards), **Relic+** (choose 1 of 3 relics), **Dice+** (both dice rewards are etchings or dice, player's choice of 1 of 3) or **Renown+** (+50% Renown for the fight).
- **The Detour** offers its fight's normal pick, a Relic+ pick, and +50% Renown. Skipping it costs nothing.
- **Length.** A night without the Detour is about 17 to 20 minutes at Fathom 0, with the Detour about 22 to 25 (section 7).

### 1.3 Difficulty across the nights

Each node's threat is a share of the standard budget (core rules section 11), so every fight scales with player count and Fathom by the standard rules. The nights grow harder mainly through new monster mechanics, not raw numbers; threat rises about 5% a night.

| Night | Fight 1 | Fights 2a, 2b | Fights 3a, 3b | Detour | Boss HP (1 player) | Boss adds (% of the 1-player threat) |
|---|---|---|---|---|---|---|
| 1 | 50% | 75% | 100% | none | 90 | 50 |
| 2 | 90% | 100% | 110% | 125% | 110 | 50 |
| 3 | 95% | 105% | 115% | 130% | 120 | 50 |
| 4 | 100% | 110% | 120% | 135% | 130 | 55 |
| 5 | 105% | 115% | 125% | none | 150 | 60 |

- **Fathom.** From Night 2 the party chooses Fathom before each night (Night 1 is always Fathom 0). The lobby suggests one from the party's average Renown. At Fathom 1 and above the Leviathan Surge (core rules section 12.1) runs in every fight; Night 2 introduces it in the story.
- **Bosses** follow the rules already used for Old Gloam (First Night section 3.5): boss HP × (0.5 + 0.5N) and × Fathom; the adds are the 1-player list, built from the boss's add share of the 1-player threat after Fathom, repeated once per player; at most **4 + 2N** adds alive at once, the rest queued.
- **Elites** follow `elites_by_players` (core rules section 11). A node marked "Abbess" has one Bell-Jar Abbess at every party size, replacing 6 threat of its mix, and adds the usual elites on top at 3 or more players.
- **Readability caps** apply in every fight: the attention cap (at most 2 new intents covering a hero per Bell and 3 live, 4 live from Fathom 3) and at most one Dread intent on a hero at a time (core rules section 6.4). A monster that would break a cap waits one Bell before declaring. At Fathom 0 to 2 a tide has at most one Dread source per hero; extra Dredgers use their Rake.

### 1.4 Building objectives

Every fight defends buildings (core rules section 6.2). Some nodes add an **objective**, shown on the map and in the fight's HUD.

| Objective | Rule | Reward when met |
|---|---|---|
| Defend (every fight) | Building hexes still standing when the fight is won are saved | +1 Renown per saved hex |
| **Hold** | The node names a building of 3 to 4 hexes; monsters with `prefers_buildings` walk to it | Met if at least 2 hexes stand: the reward pick gains its tag a second time (for example Relic+ becomes 1 of 4 relics) |
| **Critical** (finale only) | The named building has its own HP per hex; if every hex falls, the fight is lost | None: it is the fight |

Buildings never shoot back and have no telegraphs. A building is a target to protect, and every monster that attacks one shows that attack like any other intent, so the party can turn it.

---

## 2. Night 2: the Brewery Wharves

**Teaches:** Dread as something to read and answer (Dredger, Bell-Jar Abbess, Leviathan Surge), cover (an attack that stops at the first thing it hits), and pulls. **New enemies:** Drayman, Wort Gulper. **Returning for the first time in the campaign:** Dredger, Bell-Jar Abbess.

### 2.1 Story intro

| Panel | Picture | Caption |
|---|---|---|
| 1 | Upriver at dusk: brewery chimneys, barges of barrels, a long timber wharf with cranes | "The Brewery Wharves make half the beer in Lockhaven and all of the smell." |
| 2 | The brewery's shift bell on its gantry, its rope hanging into the Great Vat below | "The shift bell has been ringing all day. Nobody is pulling the rope." |
| 3 | A drayman at a loading bay, black water at his collar, rolling a barrel at nobody | "The draymen still load the barges. They just don't stop." |
| 4 | The canal heaving, a dark shape far below the barges, a bell-jar on a convent roof glowing | "Below it all, something very large turns over in its sleep." |

### 2.2 The district map

```mermaid
flowchart LR
  M[1. Malt Quay] --> C[2a. Cooperage Yard]
  M --> H[2b. Hop Lofts]
  C --> W[Workshop: the Cooper's Bench]
  H --> W
  W --> BL[3a. Bottling Line]
  W --> TR[3b. Tun Room]
  BL --> X{Detour}
  TR --> X
  X --> AC[Detour: Abbey Cellars] --> W2[Workshop: the Abbey Kitchen] --> V[Boss: the Great Vat]
  X --> V
```

| Node | Arena | Building | Threat | Objective | Tag | Monsters at 1 player, Fathom 0 |
|---|---|---|---|---|---|---|
| 1. Malt Quay | `malt_quay` (small, one canal edge, 2 Wellsprings) | the Malt House | 90% (21) | Defend | none | 6 Spawnlings, 2 Brinebloats, 2 Drowned Citizens, 1 Lamprey, 1 Dredger |
| 2a. Cooperage Yard | `cooperage_yard` (medium, stacked barrels as walls, one canal) | the Cooperage | 100% (23) | Defend | Relic+ | 2 Draymen★, 2 Toll-Takers, 6 Spawnlings, 1 Lamprey, 2 Brinebloats, 1 Drowned Citizen |
| 2b. Hop Lofts | `hop_lofts` (medium, two canals with footbridges) | the Hop Store | 100% (23) | Defend | Cards+ | 3 Wort Gulpers★, 1 Dredger, 4 Brinebloats, 4 Spawnlings, 1 Choir Singer, 1 Drowned Citizen |
| Workshop | none | none | none | none | none | Remove or upgrade one card |
| 3a. Bottling Line | `bottling_line` (medium, a long hall with a conveyor lane) | the Bottling Hall | 110% (25) | Defend | Dice+ | Abbess, 1 Drayman, 2 Wort Gulpers, 6 Spawnlings, 2 Brinebloats, 2 Drowned Citizens |
| 3b. Tun Room | `tun_room` (medium, four tuns as building hexes around a canal sump) | the Tuns (4 hexes) | 110% (25) | Hold | Renown+ | 2 Draymen, 1 Dredger, 2 Wort Gulpers, 2 Toll-Takers, 4 Spawnlings, 3 Brinebloats |
| Detour: Abbey Cellars | `abbey_cellars` (medium, vaulted, narrow lanes) | the Abbey | 125% (29) | Defend | Relic+ | Abbess, 2 Draymen, 2 Wort Gulpers, 1 Lamprey, 2 Drowned Citizens, 6 Spawnlings |
| Boss: the Great Vat | `great_vat` (medium, a 10-hex oval vat two hexes wide; every vat hex is next to the gangway) | the Brewhouse | boss + 50% adds | Defend | none | Mother Barm and adds (section 2.5) |

- New monsters are met one per node (★), and the first fight of the night has exactly one Dread source, the Dredger, so Dread is read alone before it is mixed.
- The Tun Room's tuns sit in the lines Draymen like to roll along. A barrel stopped by a tun damages it, which is the night's building lesson: stand in front, or turn the Drayman.
- Draymen and Wort Gulpers both stop at the first thing they hit, so in Night 2 a body (a monster, a summon, a lamp, a wheel or a cauldron) is cover.

### 2.3 New enemies

| Monster | Family | HP | Threat | Move | Intent | Guard | Data |
|---|---|---|---|---|---|---|---|
| **Drayman** (`drayman`) | Corrupted citizen | 12 | 3 | 1 | **Barrel Roll**: Standard, aimed line of up to 5, stops at the first unit or building, 5 damage, push 2 along the line | none | `first_unit_only` |
| **Wort Gulper** (`wort_gulper`) | Canal-born, canal-bound | 10 | 2 | 2 | **Sour Tongue**: Standard, aimed line of 3 from the canal, first unit only, 2 damage, pull 2 towards the Gulper, 1 Proving | none | `first_unit_only`, `effects`: PULL 2, APPLY_STATUS Proving 1 |

**Drayman.** *Thirty years rolling casks down the wharf ramps. The canal got into the beer, and then into him.* A broad man in a leather apron behind a barrel he never lets go of. His telegraph draws the whole line in orange, but only the first hex that holds something is filled solid: that is where the barrel stops. The rest of the line is drawn as a faint dotted trail, so the player sees both the reach and the stop.

- **Opening (Into the Breach).** Put any body between yourself and him: a Spawnling standing in the line takes the 5 and is pushed 2 into whatever is behind it (Bump). Rotate him (Blot, Amend the Clause) and the barrel bowls along his friends. Push him one hex sideways and his line now starts at a monster.
- **Friendly fire.** A hero standing in front of an ally shields them, but is pushed 2 back into them for a Bump. The aiming preview of a Drayman's line shows the push arrow and the Bump.
- **Answer.** Kill him, rotate him, push him, or put something in front.

**Wort Gulper.** *A pale, bloated eel that lives in the sumps under the vats and drinks what drips.* It lies in the canal with only its mouth above water. Its tongue line is drawn like the Drayman's (first hex solid), with a pull arrow pointing back to its mouth.

- **Opening.** A pulled monster lands next to the canal with a fresh Proving stack: it becomes a small bomb at the water's edge, which a party can pop on the Gulper itself. A Gulper can also pull a monster out of a hero's path or into another monster's telegraph.
- **Friendly fire.** A pulled hero lands next to the canal, often inside another monster's area; the preview draws where they will land.
- **Answer.** Kill it, stand behind a body, or Lull it. It cannot leave the canal, and every canal hex in Night 2 arenas is next to a street, so melee heroes always reach it.

**Returning monsters.** The Dredger (Undertow, a Slow Dread flower) and the Bell-Jar Abbess (Slow Dread flower, Snap, Riposte after the Snap) are used as written in core rules section 9.1. Night 2 is where players meet them first, so each gets a one-time edge hint (section 2.7).

### 2.4 The Leviathan Surge in the story

At Fathom 1 or higher, the Surge (core rules section 12.1) starts in Night 2. The first time it is declared in a profile's campaign, the camera does not move, but the canal under the whole arena darkens for the Bell and a long low note plays under the Dread drum. The Codex entry reads: *"The Leviathan breathes out. The whole canal comes up to meet you."* Surge hexes follow the normal Dread rules, including at most one Dread on a hero at a time.

### 2.5 Boss: Mother Barm, the Vat Bell

*The brewery's shift bell fell into the Great Vat in the flood of '62 and was left there to season the beer. Something has been growing on it, the way yeast grows on everything. Tonight it is ringing the shift change for a different crew.*

Mother Barm is a towering head of grey-gold foam rising from the vat, with the bell hanging inside her like a heart. She is Canal-born and moves 1 along the vat's hexes. **110 HP** at 1 player, scaled as a boss. Adds: 50% of the 1-player threat (11 at Fathom 0), repeated once per player.

| Phase | HP | Intents (alternating, starting with the first) | Snap | Guard | Adds (1-player list) |
|---|---|---|---|---|---|
| 1, Krausen | 100% to 60% | **Froth Lob**: marked 3-hex cluster within 5, 4 damage to heroes; monsters in it take no damage and gain 2 Proving. **Slosh**: aimed line of 3, 5 damage, push 2 | none | none | 2 Brinebloats, 2 Spawnlings: 2 at a time every 3rd Bell |
| 2, Pitching | 60% to 25% | **Head of Foam**: Slow **Dread** marked 7-hex flower centred on a hero within 4, 9 damage. **Pitch the Yeast**: Slow, marks 2 single hexes within 4; at resolution a **Barm Pod** grows on each free one; a unit on the hex takes 2 instead, and a monster there gains 2 Proving | none | none | 2 Wort Gulpers, 3 Brinebloats, over 4 Bells |
| 3, Boil-over | 25% to 0% | **Overspill**: marked ring of the 12 hexes 2 away from her, 5 damage, push 1 away from her. **Slosh** | **Bung Shot**: aimed adjacent hex, 6 damage, at most once every 3 Bells | none | none; Wellsprings close |

**Barm Pod** (`barm_pod`): a quivering sac of live yeast. 5 HP, threat 0, move 0, no intent, starts with Proving 3. It counts as a monster for hits, pushes and Bumps. At most 3 pods per hero are alive at once; Pitch the Yeast does not mark more.

| Phase break | Look and sound | Opening intent |
|---|---|---|
| Into phase 2, at 60% | The foam surges over the vat's rim, the bell inside her swings and clangs off-key, the brewery's pipes shriek; tier 3 shake for everyone | Head of Foam on the highest-HP hero not already under a Dread intent |
| Into phase 3, at 25% | The vat boils; she drops to half her height and the bell shows through the foam; every Wellspring seals with a belch | Overspill |

- **Enemy-on-enemy.** Froth Lob feeds her own adds Proving, so any monster near a hero becomes a bomb by phase 2. Pods are bombs she places for the party: push a pod next to her and pop it, and the burst lands on her. Head of Foam hits pods and adds in its flower and pops them on each other. Overspill pushes adds outwards into the gangway's walls and into each other.
- **Melee is safe at her side in phase 3.** Overspill leaves the 6 hexes next to her untouched, and her only adjacent attack is the Snap, which has no Riposte after it. A solo Stoker or Kitchen Witch wins phase 3 by standing close.
- **Dread.** Head of Foam can be answered by Lulling her, by leaving its 2-hex area, or by bracing; and because it also hits monsters, pushing a pod or a Proving add into it turns her Dread into a chain of bursts.

**Data.** `data/enemies/mother_barm.tres` with three `BossPhaseData`; `data/enemies/barm_pod.tres`; encounter `data/encounters/mother_barm.tres` on `data/arenas/great_vat.tres`, `add_threat_percent` 50. Froth Lob uses `ally_status` (Proving 2) and `spares_allies`. Pitch the Yeast uses the new `SPAWN_ENEMY` effect with `enemy` = Barm Pod.

### 2.6 Outro and the Night 3 hook

| Panel | Picture | Caption |
|---|---|---|
| 1 | The vat drained; the party hauls the shift bell out of the dregs, dented and quiet | "The shift bell is just a bell again. It smells terrible." |
| 2 | Pinned inside the bell, a sheet of wet manuscript: a musical score with five staves | "Counter-Peal for Five Bells. Signed only with a P." |
| 3 | The hooded figure from Night 1 on the wharf, their tentacle arm in a sling, handing the party a ledger page | "'They're called the Quiet Choir,' says the hooded stranger. 'And they pay their debts in the Chancery.'" |

The hooded figure is the Half-Drowned (Codex: Seen). The night summary adds "draymen brought home".

### 2.7 Rewards and hints

**Relics** added to the night pool once a profile has cleared Night 2 (they are offered from Night 2 on, alongside the Night 1 pool):

| Relic | Flavour | Effect | Hook | Teaches |
|---|---|---|---|---|
| **Cooper's Hoop** | Iron hoop off a burst cask. | The first Dread intent each fight that would Stagger you does not. | `stagger_ward` (1) | Dread |
| **Spent Grain Sack** | Still warm from the mash. | Proving bursts caused by your hits or pushes deal +2 to monsters. | `burst_bonus` (2) | Bursts, waiting |
| **Tap Spile** | A wooden peg for letting a cask breathe. | Answers to a Dread intent lock the slot for a quarter of the cooldown instead of half. | `dread_answer_refund` | Dread, Answers |
| **Drayman's Strap** | Worn smooth by a thousand barrels. | When a monster's intent damages another monster for 5 or more, you gain a Motion face. | `turnabout_motion` | Enemy-on-enemy |

**Etching** added to the pool: **Barm stamp**, Pips 1 → a Ferment Essence (Cog d4, Brass d6).

**Edge hints** (as First Night section 2.3, one row each, `max_shows` 2):

| id | Trigger | Text | Retire |
|---|---|---|---|
| `dread_read` | a Dread intent declared on you | "Skull: brace with 4 Ward, or leave." | brace, Answer or leave a Dread intent twice |
| `cover` | a Drayman or Gulper line declared on you | "It stops at the first thing hit." | a first-unit intent hits a monster instead of you |
| `abbess_riposte` | the Abbess takes Riposte | "Crossed blades: hitting her hurts you." | a Bell with Riposte up and no parry taken |
| `surge` | the first Leviathan Surge | "The canal itself attacks. Same skull rules." | avoid or brace one Surge |

---

## 3. Night 3: the Chancery Cut

**Teaches:** geometry (lines between monsters, rows across the arena), protecting buildings from monsters that want them, and turning heavy artillery onto its own side. **New enemies:** Witness, Repossessor, Galley Press.

### 3.1 Story intro

| Panel | Picture | Caption |
|---|---|---|
| 1 | Counting-houses leaning over a straight, black canal; clerks' windows lit late | "The Chancery Cut is where Lockhaven keeps its money and its promises." |
| 2 | Inside the Exchange: a trading floor, a brass bell over the clock, ledgers stacked to the ceiling | "Tonight the Closing Bell rang at noon, and the Exchange never opened again." |
| 3 | Two clerks walking in step, a ribbon of red tape stretched between them, through a crowd | "The clerks work in pairs now. Nothing passes between them." |
| 4 | A bailiff carrying off a lamp-post, a house's front door under his other arm | "And the bailiffs are collecting. Everything." |

### 3.2 The district map

```mermaid
flowchart LR
  S[1. Chancery Steps] --> L[2a. Ledger Row]
  S --> P[2b. Printers' Cut]
  L --> W[Workshop: the Copying Room]
  P --> W
  W --> E[3a. Exchange Steps]
  W --> B[3b. Bonded Warehouse]
  E --> X{Detour}
  B --> X
  X --> D[Detour: the Debtors' Prison] --> W2[Workshop: the Turnkey's Lodge] --> F[Boss: the Exchange Floor]
  X --> F
```

| Node | Arena | Building | Threat | Objective | Tag | Monsters at 1 player, Fathom 0 |
|---|---|---|---|---|---|---|
| 1. Chancery Steps | `chancery_steps` (small, wide steps down to a straight canal) | the Notary's Office | 95% (22) | Defend | none | 1 Witness pair★, 2 Drowned Citizens, 1 Lamprey, 5 Spawnlings, 1 Dredger, 2 Brinebloats |
| 2a. Ledger Row | `ledger_row` (medium, a long street of counting-houses, canal behind) | the Counting-houses (4 hexes) | 105% (24) | Hold | Relic+ | 2 Repossessors★, 1 Witness pair, 2 Toll-Takers, 5 Spawnlings, 1 Drayman |
| 2b. Printers' Cut | `printers_cut` (medium, presses on a raised floor, two canals) | the Print Works | 105% (24) | Defend | Cards+ | 2 Galley Presses★, 1 Witness pair, 2 Wort Gulpers, 1 Choir Singer, 4 Spawnlings, 1 Toll-Taker, 1 Brinebloat |
| Workshop | none | none | none | none | none | Remove or upgrade one card |
| 3a. Exchange Steps | `exchange_steps` (medium, colonnade, open square) | the Exchange portico | 115% (26) | Defend | Dice+ | Abbess, 1 Repossessor, 1 Galley Press, 1 Witness pair, 5 Spawnlings, 2 Drowned Citizens |
| 3b. Bonded Warehouse | `bonded_warehouse` (medium, crates as walls, a loading canal) | the Bonded Stores (4 hexes) | 115% (26) | Hold | Renown+ | 2 Repossessors, 1 Dredger, 2 Draymen, 1 Witness pair, 4 Spawnlings |
| Detour: the Debtors' Prison | `debtors_prison` (medium, a yard of cells around a canal well) | the Cell Block | 130% (30) | Defend | Relic+ | Abbess, 2 Witness pairs, 1 Galley Press, 2 Repossessors, 5 Spawnlings |
| Boss: the Exchange Floor | `exchange_floor` (medium, trading pits as low walls, the Counting-house row on one rim, canal on the other) | the Counting-house row (4 hexes) | boss + 50% adds | Hold | none | The Auditor and adds (section 3.5) |

### 3.3 New enemies

| Monster | Family | HP | Threat | Move | Intent | Guard | Data |
|---|---|---|---|---|---|---|---|
| **Witness** (`witness`), always a pair | Corrupted citizen | 8 each | 2 each | 1 | **Red Tape**: Standard, every hex strictly between the two Witnesses on a straight line 2 to 6 hexes long, 4 damage, Blotted. If one Witness has fallen, the other uses **Testify**: aimed adjacent hex, 3 damage | none | anchor `TETHER`, `partner`, `spawn_in_pairs` |
| **Repossessor** (`repossessor`) | Corrupted citizen | 16 | 4 | 1 | **Foreclose**: Standard, aimed adjacent hex, 7 damage, push 1 | none | `prefers_buildings` |
| **Galley Press** (`galley_press`) | Object (not Canal-born) | 18 | 3 | 0 | **Print Run**: Slow, aimed line of 6, 6 damage, Blotted. It faces the line that covers the most heroes when it declares | none | `immovable` |

**Witness.** *Two junior clerks who must countersign everything. They have not been apart since the canal took the office.* They walk in step and stretch a ribbon of red tape between them. A pair declares one intent (it counts once towards the readability caps), drawn as a red-ribboned orange line between the two of them. The pair moves at step 7 to line up through a hero; if they cannot, they declare nothing that Bell.

- **Opening.** The tape hits every unit between them, and Blotted turns a monster's aimed intent 60°. Push a monster into the tape and its next attack turns, possibly onto another monster. Push one Witness a single hex off the line and the tape is gone: that is an Answer.
- **Friendly fire.** Blotted on a hero turns their next line or cone card 60° clockwise (elements). The hero's aiming preview shows the turned shape in red, so they can wait one card or aim around it.
- **Answer.** Push or kill either Witness, or step out of the line.

**Repossessor.** *He has a warrant for the building. He has a warrant for you. He has a warrant for the lamp-post.* A tall bailiff in a waxed cape, carrying a ledger and a hand-cart of seized doors. He walks towards the nearest standing building hex of the node's objective and Forecloses on it (7 damage, so two hits fell a 12-HP hex). If a hero or monster stands on the adjacent hex in his way, his Foreclose lands on them instead, with push 1.

- **Opening.** He is slow and always heads for the same place, so a party can line him up for others' attacks. A Foreclose turned by Blot or Amend hits whatever is beside him, often another monster. Standing in his path is a choice: take 7 to save the building, or let it take the hit.
- **Answer.** Kill, push, Lull or body-block. He is the night's "protect the building" teacher and the reason the Hold objective exists.

**Galley Press.** *A printing press that kept printing after the printers drowned. Every sheet says the same thing, and nobody can read it.* An iron press on rollers; it cannot move or be pushed (a push deals its Bump damage to it and the pusher, as if it were a wall). Every second Bell it rolls out a 6-hex line of wet type.

- **Opening.** Print Run is Slow (two Bells of warning), Aimed and long: the best Turnabout tool of the night. Blot or Amend it onto a row of monsters, or lure monsters into its line, and it hits each of them for 6 and Blots them, which turns their own attacks.
- **Answer.** It has no guard and no reach of its own, so the party can kill it, turn it, or simply stay off its line.

### 3.4 Into the Breach on the Chancery Cut

Night 3 is built so that one push changes three attacks. A typical moment: a Witness pair's tape runs through a Lamprey; the Lamprey's line is aimed at a hero. Pushing the Lamprey into the tape gets it Blotted at the Bell, and the tape resolves before the Lamprey only if its order number is lower. The order badges (core rules section 6.2) and the enemy-on-enemy hint arrow (First Night section 1.8, item 10) show the result before the player commits. Night 3 is where order numbers start to matter, and its one Codex tip says so: *"Lower numbers strike first. Change the first, and you change the rest."*

### 3.5 Boss: the Auditor, at the Closing Bell

*The Exchange's Closing Bell hangs in the Auditor's ribcage. It has many arms, each holding a pen, and it is checking every account in the city. Yours does not balance.*

The Auditor is a tall grey figure in a frock coat, too thin, with eight writing arms. Not Canal-born; moves 1 on the trading floor. **120 HP** at 1 player, scaled as a boss. Adds: 50% of the 1-player threat (11 at Fathom 0), repeated once per player.

| Phase | HP | Intents (alternating) | Snap | Guard | Adds (1-player list) |
|---|---|---|---|---|---|
| 1, Opening Bell | 100% to 65% | **Gavel**: aimed line of 3, 6 damage, push 1. **Margin Call**: marked straight line across the arena, wall to wall, through a hero, 4 damage to every unit on it | none | none | 1 Witness pair, 1 Spawnling: on Bell 3 |
| 2, Indemnity | 65% to 30% | **Co-sign**: binds the Auditor to the 2 nearest adds within 4 at the next Bell, for 2 Bells. While bound, damage dealt to the Auditor is dealt to the bound adds instead, split evenly. **Final Notice**: Slow **Dread**, aimed band 3 hexes wide and 4 long (12 hexes), 10 damage | none | none | 1 Repossessor, 2 Spawnlings, over 4 Bells |
| 3, Closing Bell | 30% to 0% | **Shutters**: Slow, marked straight line across the arena through a hero, 7 damage to every unit on it. **Gavel** | **Stamp**: aimed adjacent hex, 6 damage, at most once every 3 Bells | Riposte at the Bell after its Snap | none; Wellsprings close |

| Phase break | Look and sound | Opening intent |
|---|---|---|
| Into phase 2, at 65% | Every arm stops writing at once; the Auditor turns a page; red tape whips out to its nearest clerks | Co-sign |
| Into phase 3, at 30% | The Closing Bell rings inside it, three times; iron shutters fall over the Exchange's windows; the music's high layer starts | Shutters through the hero with the most HP |

- **Co-sign** is a support intent: it shows red tapes from the Auditor to the two adds it will bind, with a countdown ring, and no hexes. While the tapes stand, the Auditor's HP bar shows a padlock and hits on it show the damage moving along the tape to the adds. Pushing a bound add more than 4 hexes away cuts its tape. With no adds within 4, Co-sign binds nothing.
- **Enemy-on-enemy.** Margin Call and Shutters cross the whole arena and hit every monster on the line, so a party that keeps adds between itself and the Auditor turns its rows on them. Final Notice is the night's Dread, and it is Aimed: Blot or Amend it, or push the Auditor, and a 10-damage band lands on its adds. Area cards on bound adds hit twice as hard in effect, because the Auditor is shedding damage onto them.
- **Buildings.** The Repossessor in phase 2 walks to the Counting-house row; Hold is met if 2 of its 4 hexes stand.
- **Solo.** Indemnity binds at most the adds a solo party has (1 or 2), so damage is never fully blocked for long: killing or pushing those adds ends it.

**Data.** `data/enemies/auditor.tres`; encounter `auditor` on `exchange_floor`, `add_threat_percent` 50. Margin Call and Shutters use `line_to_walls`. Co-sign uses the new `INDEMNITY` effect (a status on the Auditor naming the bound units). Final Notice is an aimed `dread` intent.

### 3.6 Outro and the Night 4 hook

| Panel | Picture | Caption |
|---|---|---|
| 1 | The Exchange floor, quiet, ledgers everywhere; the Closing Bell lies cracked among them | "The Closing Bell is closed." |
| 2 | The party reading a ledger by lamplight: one line circled in red ink | "The Quiet Choir sold the city's debts to the deep. In return, it bought the Bell Foundry." |
| 3 | The Foundry Locks at night: furnaces lit, and in the casting pit, something glowing and bell-shaped | "Down at the Foundry, they are casting a new bell. In canal water." |

### 3.7 Rewards and hints

| Relic | Flavour | Effect | Hook | Teaches |
|---|---|---|---|---|
| **Notarised Seal** | Pressed in green wax. | Turnabouts you cause deal +2 damage. | `turnabout_damage` (2) | Enemy-on-enemy |
| **Clerk's Sleeve-guards** | Keep the ink off your cuffs. | The first ally your cards would hit each fight is not hit. | `first_ally_spare` (1) | Friendly fire |
| **Deed of Title** | To a house you saved. | Building hexes next to you take half damage, rounded down. | `building_guard_adjacent` | Buildings |
| **Red Pencil** | Every error, underlined. | Monsters you Blot also become Exposed. | `blot_exposes` | Turning intents |

**Etching:** **Ink stamp**, Pips 1 → an Ink Essence (Brass d6), so Ink Bonuses and Pairs land more often.

| id | Trigger | Text | Retire |
|---|---|---|---|
| `tape` | a Red Tape declared on you | "Push either clerk off the line." | break a tape with a push or a kill |
| `order` | two intents on one unit with different order numbers | "Lower numbers strike first." | cause a Turnabout that changed a later intent |
| `hold` | a Repossessor's first Foreclose on a building | "Save the building: block or turn him." | meet a Hold objective |

---

## 4. Night 4: the Foundry Locks

**Teaches:** guards and how to break them (the Mould, Riveter plates), charges that relocate an enemy, and radial pushes that move everything at once. **New enemies:** Slag Hauler, Riveter, Kiln Toad.

### 4.1 Story intro

| Panel | Picture | Caption |
|---|---|---|
| 1 | Foundries along a canal of locks, chimneys glowing orange, water steaming where slag is dumped | "The Foundry Locks cast every bell in Lockhaven, and most of the pans." |
| 2 | Foundrymen hauling a crucible barrow, eyes black, steam rising off them | "The foundrymen are still pouring. They're pouring into the canal now." |
| 3 | Barnacled things clinging to the lock gates, hammering plates onto a Lamprey's back | "Things in the locks are learning to rivet." |
| 4 | The casting pit: a mould the height of a house, and from inside it, a low hum | "Something in the great mould is humming. It hasn't been rung yet." |

### 4.2 The district map

```mermaid
flowchart LR
  S[1. Slag Quay] --> R[2a. Rivet Shop]
  S --> K[2b. Kiln Banks]
  R --> W[Workshop: the Pattern Shop]
  K --> W
  W --> P[3a. Pouring Floor]
  W --> L[3b. The Lock Cut]
  P --> X{Detour}
  L --> X
  X --> G[Detour: the Gun-metal Yard] --> W2[Workshop: the Fettling Bench] --> C[Boss: the Casting Pit]
  X --> C
```

| Node | Arena | Building | Threat | Objective | Tag | Monsters at 1 player, Fathom 0 |
|---|---|---|---|---|---|---|
| 1. Slag Quay | `slag_quay` (small, slag heaps as walls, one canal) | the Weigh-house | 100% (23) | Defend | none | 2 Slag Haulers★, 1 Lamprey, 1 Dredger, 2 Toll-Takers, 6 Spawnlings |
| 2a. Rivet Shop | `rivet_shop` (medium, a lock basin through the middle) | the Rivet Shop | 110% (25) | Defend | Cards+ | 3 Riveters★, 1 Dredger, 2 Lampreys, 1 Drayman, 6 Spawnlings |
| 2b. Kiln Banks | `kiln_banks` (medium, kilns as walls on both banks) | the Kiln House | 110% (25) | Defend | Relic+ | 4 Kiln Toads★, 2 Slag Haulers, 1 Wort Gulper, 1 Choir Singer, 6 Spawnlings |
| Workshop | none | none | none | none | none | Remove or upgrade one card |
| 3a. Pouring Floor | `pouring_floor` (medium, crucible rails as lanes) | the Pattern Store | 120% (28) | Defend | Dice+ | Abbess, 2 Slag Haulers, 2 Kiln Toads, 2 Riveters, 1 Galley Press, 5 Spawnlings |
| 3b. The Lock Cut | `lock_cut` (medium, a flight of three locks) | the Lock-keeper's House and Pump House (4 hexes) | 120% (28) | Hold | Renown+ | 2 Repossessors, 2 Kiln Toads, 1 Dredger, 2 Riveters, 1 Slag Hauler, 5 Spawnlings |
| Detour: the Gun-metal Yard | `gunmetal_yard` (medium, cannon moulds as walls) | the Proof House | 135% (31) | Defend | Relic+ | Abbess, 3 Slag Haulers, 3 Riveters, 2 Kiln Toads, 6 Spawnlings |
| Boss: the Casting Pit | `casting_pit` (medium, the pit at the centre, ringed by street; canal locks on two sides) | the Bell Tower model | boss + 55% adds | Defend | none | The Unrung and adds (section 4.5) |

### 4.3 New enemies

| Monster | Family | HP | Threat | Move | Intent | Guard | Data |
|---|---|---|---|---|---|---|---|
| **Slag Hauler** (`slag_hauler`) | Corrupted citizen | 14 | 3 | 1 | **Tip the Crucible**: Standard, aimed line of up to 4. At resolution he charges along it to the hex before the first unit or solid hex; that unit takes 4 damage and Corroded 1 and is pushed 1; a building takes 4; a wall gives him 2 | none | new effect `CHARGE` |
| **Riveter** (`riveter`) | Canal-born | 9 | 2 | 1 | Alternates **Plate** (support: the adjacent monster with the most HP gains Barnacle 3 at the next Bell, to at most 6) and **Hot Rivet** (Standard, aimed line of 2, 3 damage, Corroded 1) | none | new effect `GRANT_GUARD` |
| **Kiln Toad** (`kiln_toad`) | Canal-born | 10 | 2 | 1 | **Blowback**: Standard, marked ring of the 6 hexes around itself, 3 damage, push 2 away from it | none | `start_statuses`: Pressure 2 |

**Slag Hauler.** *He pushed the crucible barrow for twenty years. He doesn't stop at the edge of the pour any more.* A stooped foundryman behind an iron barrow of glowing slag. His telegraph is an orange lane with his silhouette drawn at the hex where he will stop and a bright hex where he will strike.

- **Opening.** He moves himself. A Hauler rotated or pushed before the Bell charges into his own side: the struck monster takes 4, Corroded 1 and is pushed 1 (often into a Bump), and the Hauler ends up somewhere new, often inside another monster's area. His charge into the Unrung's Mould is a Bump that breaks it (section 4.5).
- **Friendly fire.** A hero in his lane is pushed 1 back along it, into whatever is behind them. The preview draws the push and any Bump.
- **Answer.** Kill, push or rotate him, Curdle him (he cannot charge while Curdled, as it stops moving by his own action), or put a body in his lane.

**Riveter.** *A barnacle that learned to use a hammer.* A crab-like cluster of shells with one great riveting arm. Its Plate is not a telegraph on a hero, so it draws no hexes: a grey shell icon with a countdown ring appears over the monster that will be plated, with a "+3" badge.

- **Opening.** Plate makes a monster harder to hit but never stops the party: Barnacle breaks on any push, pull or Bump (core rules 6.5), so a plated Lamprey is an invitation to push it. Killing the Riveter before the Bell cancels the plate. Plate on a Kiln Toad means its Blowback pushes are now paired with a shell that one Bump removes.
- **Answer to Hot Rivet.** As any short aimed line.

**Kiln Toad.** *Squats on the warm kiln banks and fills up with steam until something has to give.* A fat toad of glazed clay, wisps of steam leaking from its back. Blowback is a violet ring on every hex around it, with six push arrows pointing out.

- **Opening.** Blowback pushes every unit around it 2 hexes outwards: monsters into walls (Bumps), into the canal (small ones drown), into other monsters' telegraphs. A party that stands just outside the ring and lets monsters crowd the toad gets a free mass push. It starts with Pressure 2, so a Steam hit vents it early (the Vent pushes 1), and it is a natural Froth or Limelight target.
- **Friendly fire.** Heroes next to it are pushed too; the preview draws each hero's landing hex and colours it red if it is in the canal, a telegraph or a Bump.
- **Answer.** Step away (one hex), kill it, or Lull it.

### 4.4 Into the Breach at the Foundry

Night 4 is about forcing positions. Slag Haulers relocate on every charge, Kiln Toads push everything around them, and Riveters make a monster you cannot simply shoot through. The lesson: **move monsters instead of hitting them**. Every guard here breaks to a push or a Bump, so the classes that push (Lockkeeper, Affineur's Bowl, Stoker's Shovel and Blow the Valve, the Kitchen Witch's butter skids) and those that redirect (Notary) all have a strong answer.

### 4.5 Boss: the Unrung

*The Quiet Choir paid the Foundry to cast a bell in canal water, tuned to the Leviathan's breath. It was never rung, and it wants to be. It is still in the mould, and it is still molten.*

The Unrung is a bell-shaped mass of glowing brass in the centre of the Casting Pit, wrapped in a cracked clay mould, with a crane hook above it. It is not Canal-born and is **immovable**: pushes and pulls deal their Bump damage to it and do not move it. **130 HP** at 1 player, scaled as a boss. Adds: 55% of the 1-player threat (12 at Fathom 0), repeated once per player.

| Phase | HP | Intents (alternating) | Snap | Guard | Adds (1-player list) |
|---|---|---|---|---|---|
| 1, In the Mould | 100% to 70% | **Sprue Burst**: aimed, three lines of 3 at 120° to each other, 5 damage. **Pour**: marked line of 3 within 4, 4 damage, lays Slag for 3 Bells | none | **Mould**: Barnacle 30 that breaks at once to a single hit of 8+, any Bump or skid into it, or any monster intent that hits it | 2 Slag Haulers: one on Bell 2 and one on Bell 5 |
| 2, Quench | 70% to 35% | **Bell Mouth**: Slow **Dread**, aimed 7-hex flower centred 2 hexes in front of it, 9 damage, 2 Pressure to every unit hit. **Sprue Burst** | none | Riveter plates only | 1 Riveter, 1 Kiln Toad, 2 Spawnlings, over 4 Bells |
| 3, First Toll | 35% to 0% | **First Toll**: marked, every hex 1 or 2 away from it (18 hexes), 5 damage; as it resolves it declares **Second Toll**: marked, every hex exactly 3 away (18 hexes), 4 damage, at the next Bell. Then **Sprue Burst**, then First Toll again | **Lip Strike**: aimed adjacent hex, 6 damage, at most once every 3 Bells | Riveter plates only | none; Wellsprings close |

**Slag** (terrain, `slag`): glowing slag on a street hex. A unit that enters it or starts a Bell on it gains Corroded 1. Slag counts as heat: it melts butter on its hex and blocks a butter trail from being laid through it.

| Phase break | Look and sound | Opening intent |
|---|---|---|
| Into phase 2, at 70% | The crane lowers the Unrung into the quench tank: a column of steam, the mould shards fly, a deep unfinished hum; tier 3 shake | Bell Mouth, aimed at the hero with the most HP |
| Into phase 3, at 35% | It rings for the first time: one enormous, wrong note; every lamp in the Foundry gutters; the high music layer starts | First Toll |

- **Breaking the Mould.** The Mould is the night's lesson in one guard. No ordinary card breaks it (8+ in one hit needs a Volley or a met Sum Bonus), but anything that moves a body into it does: a Slag Hauler charging at a hero who stands in front of the pit, a Kiln Toad's Blowback pushing an add into it, a Shovel or Open the Sluice pushing a Spawnling into it, a butter skid. When the Mould breaks, the Unrung's live intent is cancelled and it is Exposed. The Mould does not grow back.
- **Enemy-on-enemy.** Sprue Burst's three lines cross the ring of street around the pit and hit adds as readily as heroes. Bell Mouth is aimed: Blot it and its Dread lands on the adds, adding Pressure 2 to each, which Kiln Toads and Steam then vent. First Toll and Second Toll hit everything in their rings.
- **First Toll's rhythm.** The two tolls make a safe pattern a party can feel: stand 3 or more hexes away for the first, step in to 1 or 2 away for the second. Melee heroes stay close for the second toll and for Lip Strike's gaps; there is no Riposte in this fight.
- **Solo.** The two Haulers in phase 1 arrive on Bells 2 and 5, so a solo player always has a charge to steer into the Mould. A solo Stoker breaks it by standing beside the pit in a Hauler's lane, or by Shovelling a Spawnling into it.

**Data.** `data/enemies/unrung.tres` with `immovable`; guard `data/guards/mould.tres` (Barnacle 30, `break_damage` 8, reflect 1); terrain `data/statuses/slag.tres`; encounter `unrung` on `casting_pit`, `add_threat_percent` 55. Pour uses `effects`: TERRAIN slag. First Toll uses `follow_up` (Second Toll). Bell Mouth is an aimed `dread` intent with `effects`: APPLY_STATUS Pressure 2. The Mould's break on a monster's intent is the one new guard rule (`breaks_on_monster_hit`).

### 4.6 Outro and the Night 5 hook

| Panel | Picture | Caption |
|---|---|---|
| 1 | The Unrung cooled and cracked in the quench tank, steam drifting | "It rang once. Once was enough." |
| 2 | Across the city, the Constant's tower: its bell swinging, and for the first time, missing a beat | "For one stroke, the Constant was silent." |
| 3 | On the tower's steps, a choir in grey robes, and at their head a man with a conductor's baton and a ruined throat | "The Precentor is climbing the tower. The whole Choir is with him." |
| 4 | The hooded figure taking off their hood: the Half-Drowned, offering the party their hand | "'He took my sister to the canal,' they say. 'I'm coming with you.'" |

Clearing Night 4 unlocks the Half-Drowned through the data-driven unlock rules (the unlock is data; the class must also be finished).

### 4.7 Rewards and hints

| Relic | Flavour | Effect | Hook | Teaches |
|---|---|---|---|---|
| **Pig-Iron Ingot** | Heavier than it looks. | Bumps you cause also apply Corroded 1 to both units. | `bump_corrode` (1) | Pushes |
| **Shell Chisel** | For barnacles, and worse. | Your single hits break a Barnacle shell at 3 damage instead of 4. | `barnacle_break_minus` (1) | Guards |
| **Quench Bucket** | The water's still hissing. | Riposte parries deal you no damage. | `riposte_immune` | Guards |
| **Crucible Tongs** | Long enough to be safe. Nearly. | Once per Bell, a push you cause moves its target 1 hex further. | `push_bonus` (1) | Pushes |

**Etching:** **Rivet head**, Pips 1 → Ward (Copper d8).

| id | Trigger | Text | Retire |
|---|---|---|---|
| `charge` | a Slag Hauler's charge declared on you | "He moves: turn him into his friends." | a charge hits a monster |
| `plate` | a Plate declared | "Shells break on any push or Bump." | break a shell with a push, pull or Bump |
| `mould` | the Unrung fight starts | "Bump something into the Mould." | break the Mould |

---

## 5. Night 5: the Constant

**Teaches:** priorities under pressure: deny summons, turn the biggest attack of the night, and protect a building the fight depends on. It is the exam: every earlier monster appears again. **New enemies:** Hush Acolyte, Leviathan Tendril. **Finale:** the Precentor, and the Hand of the Leviathan.

### 5.1 Story intro

| Panel | Picture | Caption |
|---|---|---|
| 1 | The whole city from above at midnight: every canal glowing faintly, all leading to the tower | "Every canal in Lockhaven runs to the Constant." |
| 2 | The great Bell in its tower, its keeper slumped at the winding gear, the grey choir on the stairs | "The Quiet Choir has the tower stairs. The keeper can't wind the Bell much longer." |
| 3 | The moat around the tower's foot heaving, a shape like a hand the size of a street under the water | "Under the tower, the Leviathan is waking up." |
| 4 | The party (from the lobby's classes) on the bridge to the tower square, lamps lit | "Keep the Bell ringing until dawn." |

### 5.2 The district map

Night 5 has no Detour: the finale is the night's fourth fight.

```mermaid
flowchart LR
  T[1. Tower Steps] --> R[2a. Ringers' Gallery]
  T --> C[2b. Choir Loft]
  R --> W[Workshop: the Belfry Stair]
  C --> W
  W --> M[3a. Moat Bridge]
  W --> K[3b. Keepers' Walk]
  M --> F[Finale: the Tower Square]
  K --> F
```

| Node | Arena | Building | Threat | Objective | Tag | Monsters at 1 player, Fathom 0 |
|---|---|---|---|---|---|---|
| 1. Tower Steps | `tower_steps` (medium, broad stairs, canal on both sides) | the Lower Belfry | 105% (24) | Defend | none | 2 Hush Acolytes★, 2 Choir Singers, 2 Drowned Citizens, 1 Lamprey, 1 Drayman, 4 Spawnlings |
| 2a. Ringers' Gallery | `ringers_gallery` (medium, a ring gallery around an open drop to the moat) | the Rope Room | 115% (26) | Defend | Relic+ | 2 Leviathan Tendrils★, 2 Hush Acolytes, 1 Witness pair, 1 Slag Hauler, 2 Kiln Toads, 3 Spawnlings |
| 2b. Choir Loft | `choir_loft` (medium, pews as low walls) | the Organ | 115% (26) | Defend | Cards+ | Abbess, 3 Hush Acolytes, 2 Choir Singers, 1 Galley Press, 1 Riveter, 3 Spawnlings |
| Workshop | none | none | none | none | none | Remove or upgrade one card |
| 3a. Moat Bridge | `moat_bridge` (medium, a bridge with houses along it over the moat) | the Bridge Houses (4 hexes) | 125% (29) | Hold | Renown+ | 2 Leviathan Tendrils, 1 Dredger, 2 Repossessors, 1 Hush Acolyte, 7 Spawnlings |
| 3b. Keepers' Walk | `keepers_walk` (medium, the tower's outer walk) | the Keeper's Lodge | 125% (29) | Defend | Dice+ | Abbess, 1 Witness pair, 2 Slag Haulers, 1 Galley Press, 2 Kiln Toads, 1 Riveter, 4 Spawnlings |
| Finale: the Tower Square | `tower_square` (large at every party size: the tower's foot, a moat ring, 3 Wellsprings; every moat hex is next to the square) | **the Constant** (3 hexes, 20 HP each) | boss + 60% adds | Critical | none | The Precentor and adds (section 5.4) |

### 5.3 New enemies

| Monster | Family | HP | Threat | Move | Intent | Guard | Data |
|---|---|---|---|---|---|---|---|
| **Hush Acolyte** (`hush_acolyte`) | Corrupted citizen | 9 | 2 | 1 | **Call the Deep**: Slow, marks 2 street hexes within 4, no damage. At resolution a Spawnling surfaces on each free marked hex; a unit standing there takes 2 (as surfacing) and nothing surfaces | none | new effect `SPAWN_ENEMY` |
| **Leviathan Tendril** (`leviathan_tendril`) | Canal-born, canal-bound | 18 | 4 | 0 | **Sweep**: Standard, aimed arc of the 3 hexes in front of it (front and both front corners), 5 damage, push 2 sideways (clockwise around the Tendril) | none | `immovable`, `push_turn` 2 |

**Hush Acolyte.** *A member of the Quiet Choir in a grey robe, mouth sewn into a smile. It sings without sound, and the canal listens.* Its marks are drawn as violet sigils with a Spawnling outline in each and a Slow ring. A marked hex that is occupied when it resolves shows the occupant's 2 damage in the preview.

- **Opening.** Deny the summons: stand on a mark (2 damage), or push a monster onto one (it takes the 2 and blocks the spawn). Killing the Acolyte cancels both marks. The Spawnlings an Acolyte calls are extra monsters, not paid from the fight's threat, but they count towards the monster cap, and an Acolyte does not call while the board is at its cap or while 4 Spawnlings it called are alive.
- **Answer.** It deals no damage itself, so it is the night's priority lesson: ignore it and the board fills; kill it and the threat stops.

**Leviathan Tendril.** *One finger of something much bigger.* A grey-green tentacle as thick as a mooring post rising from the moat at a Wellspring; it never moves once risen. Sweep draws three orange hexes in an arc and three curved push arrows sweeping round the Tendril.

- **Opening.** The sideways push slides units along the moat's edge into each other (Bumps) or into the moat (small monsters drown). A party that stands so its enemies are between it and the Tendril's sweep gets a Bump chain. It is canal-bound and the moat ring is next to the square everywhere, so it is always in reach.
- **Friendly fire.** Swept heroes slide into allies for a Bump; the preview shows each landing hex.
- **Answer.** Kill it, rotate it, or stand behind its arc. It cannot be pushed.

### 5.4 Finale: the Precentor, and the Hand of the Leviathan

*The Precentor conducted the cathedral choir for forty years, until the night the canal took his voice. Now he conducts for the thing that took it, and he is very good.*

The Precentor is a gaunt man in a grey cassock with a black-water stain spreading from his throat, holding a conductor's baton made from a bell clapper. He is a corrupted citizen and moves 1. **150 HP** at 1 player, scaled as a boss. Adds: 60% of the 1-player threat (13 at Fathom 0), repeated once per player.

**The Constant** is the critical building: 3 hexes at the tower's foot, **20 HP each**, not scaled. Monsters target it as any building, Leviathan Tendrils and Repossessors prefer it, and if all 3 hexes fall the fight is lost (and may be retried as usual).

| Phase | HP | Intents (alternating) | Snap | Guard | Adds (1-player list) |
|---|---|---|---|---|---|
| 1, Overture | 100% to 70% | **Downbeat**: picks the monster whose live intent covers the most heroes and Constant hexes; at the next Bell that intent deals double damage and resolves first. If no monster has a live intent, he declares **Hush** instead. **Hush**: marked 7-hex flower centred on a hero within 4, 4 damage | none | none | 1 Choir Singer, 1 Hush Acolyte: on Bells 2 and 4 |
| 2, Counter-Peal | 70% to 40% | **Off-Beat Toll**: Slow **Dread** marked 7-hex flower centred on a hero within 4, 10 damage. **Downbeat** | none | none | 1 Leviathan Tendril, 1 Drowned Citizen, 2 Spawnlings, over 4 Bells |
| 3, The Hand | 40% to 0% | **Close the Fist**: Slow **Dread** marked 7-hex flower centred on the hex that covers the most heroes and Constant hexes, within 5, 9 damage. **Knuckle Sweep**: aimed arc of 3, 7 damage, push 2 sideways | **Fingertip**: aimed adjacent hex, 6 damage, at most once every 3 Bells | none | none; Wellsprings close |

| Phase break | Look and sound | Opening intent |
|---|---|---|
| Into phase 2, at 70% | The Precentor raises both arms and the whole Choir's silent song becomes audible: a rising, wrong chord under the Constant's toll; the moat boils | Off-Beat Toll on the highest-HP hero |
| Into phase 3, at 40% | A hand the size of a house rises from the moat and closes around the Precentor; his baton falls; the boss bar's name changes to "the Hand of the Leviathan"; tier 3 shake for everyone; the Leviathan Surge stops for the rest of the fight | Close the Fist |

- **Downbeat is the finale's big Turnabout.** A Downbeat badge (a baton and "×2") sits on the chosen intent, and that intent gets order number 1. Rotate it, push its owner, or swap a monster into it, and the doubled attack lands on monsters: a Lamprey's 6 becomes 12 into the adds. Left alone, it is the hardest hit in the night. It is not an intent on a hero, so it adds no telegraph to the attention cap; it changes one that is already there.
- **The Hand.** In phase 3 the Precentor's body is the Hand's wrist: same unit, same hex, new intents. Close the Fist is Dread and also lands on the Constant: buildings in the flower take its damage whatever the heroes do, so leaving or bracing saves a hero but not the Bell. The answers that save the Constant are the ones that stop the intent: Lull the Hand (one Bell's delay) or kill it. A party learns to keep a Lull for the Fist.
- **Surge.** At Fathom 1 and above the Leviathan Surge runs in phases 1 and 2 and stops at the Hand's break, so the last phase has exactly one Dread source.
- **Enemy-on-enemy.** Knuckle Sweep's sideways push slides adds into each other and into the moat; Hush and Close the Fist are marked and hit every monster in them.
- **Kill.** The Hand lets go, sinks, and the moat stills. The Constant rings, in time and true, the fullest chord in the game, and every lamp in Lockhaven relights outwards from the tower (the room-clear sequence at full length, with a 1.5 s slow-motion step).

**Data.** `data/enemies/precentor.tres` (phase 3 `display_name` "the Hand of the Leviathan"); encounter `precentor` on `tower_square` with `add_threat_percent` 60; the Constant as `critical_buildings` with `building_hp` 20 on the arena. Downbeat uses the new `EMPOWER_INTENT` effect (`amount` 2). The phase that stops the Surge sets `stop_surge` on its `BossPhaseData`.

### 5.5 Outro: dawn

| Panel | Picture | Caption |
|---|---|---|
| 1 | Dawn over Lockhaven; the Constant swinging, the keeper winding the gear again | "The Constant rang until dawn. It always has." |
| 2 | Citizens coming out of their houses along the canals, the Precentor among them, wrapped in a blanket, silent | "We brought them home. Even him." |
| 3 | The moat at sunrise, flat and calm; far below, the faint outline of an eye, closing | "The Leviathan isn't dead. It's asleep again. It will wake whenever the Bell falters." |
| 4 | The party on the tower walk, lamps going out one by one as the sun comes up | "Somebody has to keep the Bell. Every night." |

Clearing Night 5 unlocks **the Long Night** in full (it opens earlier with Night 1's content; [the Long Night](long-night.md) section 6). The campaign summary shows citizens brought home across all five nights, the best moment of each boss fight, and every building saved.

### 5.6 Rewards and hints

| Relic | Flavour | Effect | Hook | Teaches |
|---|---|---|---|---|
| **Bell-rope Fibre** | From the Constant's own rope. | When an ally within 3 goes Down, your Move is ready at once. | `ally_down_move` | Co-op |
| **Choir Hymnal** | Water-stained, every page blank. | Killing a monster whose live intent covers a building gives you a Star. | `save_building_star` (1) | Buildings |
| **Clapper Pin** | Holds the Constant's clapper on. | An Answer made in the last 1.0 s before its intent resolves locks the slot for a quarter of the cooldown instead of half. | `late_answer_refund` | Timing |
| **Precentor's Tuning Fork** | Hums a note nobody else can hear. | You see a monster's Downbeat or Plate one Bell early, as the Notary's Fine Print shows intents. | `foresee_support` | Priority |

**Etching:** **Bell metal**, Pips 1 → Pips 5 (Cog d4), which feeds Sum and Run Bonuses.

| id | Trigger | Text | Retire |
|---|---|---|---|
| `deny` | a Call the Deep mark declared | "Stand on a mark to stop the spawn." | deny a spawn |
| `downbeat` | a Downbeat declared | "Turn the doubled attack onto them." | a Downbeat intent hits a monster |
| `critical` | the finale starts | "If the Constant falls, the night is lost." | clear the finale |

---

## 6. Data and code needed

Everything above is data on the existing resources, plus the items below. The content freeze while `battle.gd` is refactored means none of this is built yet; the list is the work order.

### 6.1 New effect kinds

| Kind | What it does | Used by |
|---|---|---|
| `CHARGE` | The owner moves along its aimed line to the hex before the first unit or solid hex. The struck unit takes the intent's damage and statuses and is pushed `amount` along the line (Bump applies); a building takes the damage; a wall deals `value` to the owner. Live intents of the owner end. | Slag Hauler |
| `SPAWN_ENEMY` | For each hex of the resolved area: if free, place `enemy` there (respecting the monster cap); if occupied, the occupant takes the surfacing damage (and `status` if set, monsters only). | Hush Acolyte, Mother Barm's Pitch the Yeast |
| `GRANT_GUARD` | The target monster gains `guard`; Barnacle shells add up to `value` at most. | Riveter |
| `EMPOWER_INTENT` | The target monster's live intent deals ×`amount` damage and gets order number 1 until it resolves. | The Precentor's Downbeat |
| `INDEMNITY` | The owner is bound to up to `amount` monsters within `radius` for the status's Bells; damage dealt to the owner is dealt to them instead, split evenly. A bound unit more than `radius` away is released. | The Auditor's Co-sign |

### 6.2 New data fields

| Resource | Field | Meaning |
|---|---|---|
| `IntentData` | `effects: Array[EffectData]` | Effects applied to each unit hit, using existing kinds (PULL, APPLY_STATUS, TERRAIN) and the new ones above. One plumbing change for every intent. |
| `IntentData` | `first_unit_only` | An aimed line stops at its first unit or building; only that hex is hit. |
| `IntentData` | anchor `TETHER` | The hexes strictly between the owner and its `partner` on a straight line. |
| `IntentData` | `line_to_walls` | Marked line that runs across the arena to the walls through the chosen hex. |
| `IntentData` | `push_turn` | Push direction turned this many hex sides clockwise from the line's direction (a sideways sweep). |
| `IntentData` | `ally_status`, `ally_status_stacks` | Status given to units on the owner's side in the area (they take no damage when `spares_allies` is set). |
| `IntentData` | `follow_up: IntentData` | Declared at once by the owner when this intent resolves. |
| `IntentData` | `support` | A no-hex intent on a monster (Plate, Co-sign, Downbeat); drawn as an icon with a countdown, not counted towards the attention cap. |
| `EnemyData` | `prefers_buildings` | Moves towards and targets the nearest standing building hex of the node's objective; hits a unit in its way. |
| `EnemyData` | `partner`, `spawn_in_pairs` | Two of this enemy surface together and are each other's `partner`. |
| `EnemyData` | `immovable` | Pushes and pulls deal their Bump damage and do not move it. |
| `GuardData` | `breaks_on_monster_hit` | A monster intent that hits the shell breaks it. |
| `BossPhaseData` | `stop_surge`, `display_name` used on the boss bar | The phase ends the Leviathan Surge; the bar shows the phase's name. |
| `ArenaData` | `critical_buildings`, `building_hp` | Hexes whose loss loses the fight; HP for those hexes. |
| `MapNodeData` | `next: PackedStringArray`, `optional`, `reward_tag`, `objective` | Branching routes, the Detour, the node's reward tag and objective. |
| `RelicData` | new `effect` hooks | `stagger_ward`, `burst_bonus`, `dread_answer_refund`, `turnabout_motion`, `turnabout_damage`, `first_ally_spare`, `building_guard_adjacent`, `blot_exposes`, `bump_corrode`, `barnacle_break_minus`, `riposte_immune`, `push_bonus`, `ally_down_move`, `save_building_star`, `late_answer_refund`, `foresee_support` |

New terrain: `slag` (applies Corroded 1 on entry and at the start of a Bell; counts as heat for butter), as a `StatusData` laid by TERRAIN like Salt Ground.

### 6.3 Content files

New enemies: `drayman`, `wort_gulper`, `witness`, `repossessor`, `galley_press`, `slag_hauler`, `riveter`, `kiln_toad`, `hush_acolyte`, `leviathan_tendril`, `barm_pod`; bosses `mother_barm`, `auditor`, `unrung`, `precentor`. New guard `mould`. Four `NightData` resources (`night2` to `night5`) with their maps, tide lists, reward pools and story sequences, and the arenas named in each node table. Every arena keeps every canal hex next to a street hex.

---

## 7. Scaling estimates

These are expected-value estimates from the same model as core rules sections 14.2 and 16.8, extended to the campaign. Assumptions: the batch bot's fight DPS (1.82 solo, about 1.89 per hero in a party, including support); each drafted card raises a hero's damage by about 3%, and each cleared night's Renown unlocks by about 5%; boss fights convert 70% of DPS into boss and add damage, which reproduces Old Gloam's 100 to 130 s solo target; HP lost per hero is the standard 13 at Fathom 0 (16 at Fathom 1, core rules 14.3), scaled by the node's threat share, a factor for each night's mechanics (1.10 to 1.20), the Fathom damage steps and the Surge. The simulation must confirm them.

### 7.1 Threat budget per fight

Threat = 23 × (1.5N − 0.5) × (1 + 0.1F) × the node's share.

| Night, node | 1 player | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| 2, fight 1 (90%) | 21 | 52 | 83 | 114 | 145 | 176 |
| 3, fight 2 (105%) | 24 | 60 | 97 | 133 | 169 | 205 |
| 4, fight 3 (120%) | 28 | 69 | 110 | 152 | 193 | 235 |
| 5, fight 3 (125%) | 29 | 72 | 115 | 158 | 201 | 244 |
| Detour, Night 4 (135%) | 31 | 78 | 124 | 171 | 217 | 264 |

Monster cap 8 + 3N and elites per party size are unchanged; on a full board the rest waits to surface.

### 7.2 Clear time and HP lost

| Night | Fight 3, solo | Fight 3, 4 players | Fight 3, 6 players | Boss, solo | Boss, 4 players | Boss, 6 players |
|---|---|---|---|---|---|---|
| **Fathom 0** | | | | | | |
| 2 | 65 s, 14 HP | 76 s, 15 HP | 79 s, 15 HP | 110 s, 19 HP | 79 s, 16 HP | 76 s, 16 HP |
| 3 | 65 s, 13 HP | 76 s, 15 HP | 78 s, 15 HP | 112 s, 19 HP | 79 s, 16 HP | 76 s, 16 HP |
| 4 | 65 s, 14 HP | 76 s, 15 HP | 78 s, 15 HP | 116 s, 20 HP | 83 s, 17 HP | 80 s, 16 HP |
| 5 | 65 s, 14 HP | 76 s, 15 HP | 78 s, 15 HP | 126 s, 21 HP | 90 s, 18 HP | 86 s, 17 HP |
| **Fathom 2** | | | | | | |
| 2 | 83 s, 20 HP | 110 s, 23 HP | 113 s, 24 HP | 141 s, 29 HP | 103 s, 24 HP | 99 s, 24 HP |
| 3 | 83 s, 20 HP | 110 s, 23 HP | 113 s, 23 HP | 142 s, 29 HP | 103 s, 24 HP | 99 s, 24 HP |
| 4 | 82 s, 20 HP | 109 s, 23 HP | 113 s, 24 HP | 148 s, 29 HP | 107 s, 25 HP | 103 s, 24 HP |
| 5 | 82 s, 21 HP | 109 s, 24 HP | 113 s, 24 HP | 160 s, 31 HP | 116 s, 26 HP | 111 s, 26 HP |

HP lost is per hero and counts Ward and Rind absorption and Last Breath. Model: the core rules 14.3 figures for a standard solo fight (13, 16, 19 and 22 HP at Fathom 0 to 3), scaled by the square root of the fight's length against that standard fight (more Bells, more intents, but the attention cap keeps the rate per hero flat), by each night's mechanics factor (1.10 to 1.20), by 1.1 for boss intents, and down by the square root of deck growth. With a 5 s Bell the 12 Bells of surfacing take 60 s, so no fight ends much before 65 s.

What the estimates show:

- **Ordinary fights stay in the vision's 60 to 120 s** at every party size and at Fathom 0 to 2, and HP lost stays in the 15 to 25 target, a little under it for solo fights at Fathom 0 because the deck grows faster than threat. Clear time at Fathom 0 solo sits on the surfacing floor.
- **Solo bosses at Fathom 2 run long and hurt**: 141 to 160 s and 29 to 31 HP, past a solo hero's 25 HP, so they lean on Last Breath. The lobby therefore suggests a Fathom one lower for a solo boss than for the night's other fights.
- **Party bosses are short**: 76 to 90 s at 4 to 6 players at Fathom 0 against 110 to 126 s solo, because boss HP × (0.5 + 0.5N) grows slower than party damage (about 1.9 per hero). Old Gloam has the same gap. This is the boss rule in core rules and these bosses keep it.

---

## 8. Pillar check

| Pillar | How Nights 2 to 5 serve it | Risk | Guard |
|---|---|---|---|
| High dopamine | Every night adds a new kind of enemy-on-enemy moment: barrels into friends, tapes that turn attacks, charges into the Mould, a doubled Downbeat turned onto the adds; bosses with two loud breaks each; branching routes with visible rewards | Novelty fatigue by Night 5 | Night 5 adds only 2 new monsters and is built from the ones players already know |
| Readable telegraphs | Every new intent is one shape a player already knows (line, ring, flower, arc) plus at most one twist (stops at first unit, moves the owner, sideways push, a tape between two bodies). Support intents (Plate, Co-sign, Downbeat) draw icons, not hexes | Downbeat and Co-sign change other monsters' threat | Badges sit on the changed intent itself (a baton and ×2, a padlock on the boss bar); neither adds a telegraph on a hero |
| Timing choice matters | Slow intents (Print Run, Final Notice, Call the Deep) reward holding a card for the right moment; Answers refund more against Dread with Tap Spile and in the last second with Clapper Pin; guards break to well-timed pushes, not to fast hits | A spam bot still wins early nights | The Mould, Indemnity and Downbeat punish blind damage (shell reflects, damage sent to adds, a doubled attack left unturned); the anti-spam target is tested at Fathom 1 per night |
| Dread is read and answered | Each new Dread source has an answer besides leaving: Head of Foam and Off-Beat Toll can be Lulled; Final Notice and Bell Mouth are aimed and can be turned onto monsters; Close the Fist can be Lulled or ended by the kill | The open choice between bigger Dread areas and Dread that slows Moves | Every source above keeps at least two answers that are not a Move, so either fix works |
| Deep but easy to graph | Each new monster links to existing rules by one arrow: Gulper → Proving, Witness → Blotted, Riveter → Barnacle, Kiln Toad → Pressure, Slag → Corroded, Mould → Bump | Too many new fields | Five new effect kinds and one intent plumbing change carry all fifteen monsters and bosses |
| Co-op 1 to 6 | All fights and bosses scale by the standard rules; Witness pairs and Indemnity reward party area damage; solo checks for every boss (adjacent safe zones, Haulers on fixed Bells) | Solo melee against bosses | No boss fight here has more than one Riposte phase; Mother Barm and the Unrung have none |
| Original flavour | Draymen, bailiffs, galley presses, kiln toads, a yeast mother in a vat, an auditor with eight pens, a bell cast in canal water, a choirmaster with a clapper baton | none | none |
| Fighting only | No levers, keys or riddles; objectives are buildings to defend | none | none |

---

## 9. Story directions for Stan

The story after Night 2 is not settled. Nights 2 to 5 above follow direction A. The fights, monsters and bosses are built so that most of them fit any of the three; the table under each option says what would change.

### A. The Leviathan and the Quiet Choir (recommended)

- **What the bells answer:** the Leviathan of the Locks, asleep under the city. The Constant's beat keeps it asleep; the Quiet Choir is retuning the lesser bells to its breath so they drown the Constant out.
- **Nights:** 5.
- **Ending:** the party holds the Constant through the night and beats the Precentor and the Leviathan's Hand. The Leviathan sleeps again but does not die, which is why the Long Night exists: somebody has to keep the Bell every night. The Precentor is brought home.
- **Nights 3 to 5:** as written in sections 3 to 5.
- **Why recommended:** it uses the Bell the game already runs on as the stakes, gives a human villain who can be saved (the game's tone), keeps the Leviathan Surge as the monster's own breath, and hands straight over to endless mode. Five nights matches the city map and keeps the campaign near 90 minutes.

### B. The city under the city

- **What the bells answer:** the bells of **Lowhaven**, the old city that sank when Lockhaven was built on top of it. Its drowned citizens never stopped ringing for help, and the canal carries their peal up into Lockhaven's bells. The horrors are what Lowhaven's dead became while nobody answered.
- **Nights:** 6.
- **Ending:** the party goes down through a drained lock into Lowhaven and rings its sunken cathedral bell to lay its dead to rest. Bittersweet: the monsters stop, but the party learns Lockhaven's founders flooded Lowhaven on purpose.
- **Nights 3 to 5:** Night 3 stays the Chancery Cut but its outro finds the founders' deeds that flooded Lowhaven (the Auditor becomes the founders' drowned clerk). Night 4 becomes **the Great Sluice**, where the party opens the city's oldest lock (the Unrung's fight moves there as a drowned bell being raised, not cast). Night 5 becomes **the Drowned Market**, a half-sunk district with water rising each phase (Tendrils and Hush Acolytes fit; the Precentor becomes the last ringer of Lowhaven). Night 6 is new: **Lowhaven** itself, with arenas of drained streets and a final boss, the Cathedral Bell, needing one more boss design and its arenas.
- **Cost:** one more night (about 20 minutes, a boss and 6 to 7 arenas), and the Leviathan Surge needs a new story meaning (the old city's tide).

### C. The Constant is the monster

- **What the bells answer:** the Constant itself. It does not keep the deep asleep; it is the deep's leash on the city, and every Bell it takes a little of the citizens who hear it. The turned bells are the city's other bells waking up and fighting it, badly. The Quiet Choir are people who found out.
- **Nights:** 4.
- **Ending:** the party learns the Bell-keepers' guild has fed the Constant with citizens for three hundred years, and on Night 4 they climb the tower and silence it. Darker and morally grey: the canal horrors fade, but so does the city's clock, and the party must ring the hours by hand.
- **Nights 3 to 5:** Night 3 (Chancery Cut) reveals the guild's tithe contracts; its boss stays the Auditor, now the guild's collector. Night 4 becomes the finale at **the Constant**, with the Bell-keeper as the boss (the Precentor's Downbeat and the Hand's phases fit a keeper conducting the Bell). The Foundry Locks night and the Unrung are cut, or move to the Long Night as content only. The Long Night is reframed as keeping the city safe without a Bell.
- **Cost:** shortest campaign (about 70 minutes); the twist turns the game's core clock into the villain, which fights the tone pillar ("the city is worth saving") and may confuse players about whether the Bell is good.

