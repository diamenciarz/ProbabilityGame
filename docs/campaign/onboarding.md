# Onboarding

Fights run in real time, so a player has no time to read card text mid-fight. Bell & Brine therefore teaches in two layers before the campaign asks anything of the player, and keeps in-fight help down to edge hints of a few words.

| Layer | What | Players | Can pause to explain | Offered |
|---|---|---|---|---|
| **A. Drills** | 3 short shared tutorial fights on the core rules: telegraphs, timing, Answers, costed Moves, friendly fire and enemy-on-enemy hits | 1 to 6, any class | yes when solo; no in a party | auto-offered on a profile's first run; skippable; always in Play, Drills |
| **B. Class Trials** | 4 to 6 short solo scenarios per class, each revealing one card, die or rule, building to the class's signature combo and Move, then a Proving at real speed | 1 (solo only) | yes, except in the Proving | suggested the first time a player picks a class; always in Play, Trials |
| Night 1 | The campaign's first night, one idea per tide, with edge hints for anything the player has not yet shown they know | 1 to 6 | no (host pause only) | the campaign itself ([the First Night](first-night.md)) |

- **Never a gate.** Multiplayer, the campaign and every class are open whether or not a player has done any Drill or Trial. Layers A and B are offers, and every offer has **Not now**.
- **One learning record.** Each profile stores which ideas it has shown it knows (`lessons_done`). A Drill, a Trial and a Night 1 tide all write to it, so a player who did the Drills sees no Night 1 lesson hints for those ideas, and a player who skipped them sees the hints there instead.
- **Mastery badges.** Each class shows a badge on class select and on the player's row in the lobby, so a party can see at a glance who knows their class (section 3.5).

## 1. Pause and explain

Pause and explain is how Drills (solo) and Trials teach: the game stops, points at one thing, says one sentence, and carries on. It is only allowed when one player is in the fight, because only then does stopping the clock cost nobody else anything.

### 1.1 What freezes

A pause and explain is the host pause of core rules section 2.1 started by the game instead of the player, so everything freezes exactly as it does there:

| Freezes | Keeps running |
|---|---|
| The simulation tick, the Bell timer and dial | The explain card's own animation |
| Every cooldown: hand slots, dice groups, the Move | The highlight's pulse |
| Every telegraph ring, Snap and Slow countdown | Ambient fog and canal shimmer (cosmetic only) |
| Every Tray face's lifetime | Music (ducked 6 dB) and ambience |
| Status durations, revive and bleed-out timers | Camera zoom and pan, so the player can look around |
| Hit-stop, pops and damage numbers mid-flight (they resume where they were) | |

- Paused time does not count towards fight length, medals or any measured rate (as core rules 2.1).
- On Continue, the 1.0 s resume countdown ring plays (core rules 2.1), then every clock restarts together.
- A Proving scenario (section 3.3) never pauses to explain. The player can still pause it themselves.

### 1.2 The highlight

- The world and HUD dim to 40% brightness, except a **cut-out** around the highlighted thing: a card in hand, a die or face in the Tray, a dice group, the Move button, a gauge, a unit, an intent or a hex.
- The cut-out has Bone corner brackets (the focus brackets of art guide section 13.3) that close in from 1.2× to 1× over 200 ms and then pulse gently.
- At most **two** things are highlighted at once (for example a card and the monster it should hit), joined by a thin Bone arrow.
- Telegraphs inside or outside the cut-out keep their colours, patterns and badges; dimming never hides one.

### 1.3 The hint card

A small brass plaque placed beside the highlight, never over it, and never over a telegraph.

| Part | Look | Limit |
|---|---|---|
| Frame | `tooltip.svg` 9-slice with a brass rivet at each corner; 520 × 140 to 200 px at 1080p | one card on screen |
| Icon | The highlighted thing's own icon (element, face, drawback, guard, card category) at 48 px | 1 |
| Title | Cinzel 26, Bone: the thing's name ("Ladle Lob", "Larder", "Butter Glide") | 3 words |
| Rule | Atkinson Hyperlegible 22, Bone: one sentence that says what it does and when to use it | 20 words |
| Prompt | Atkinson 18, dim Bone: "Continue [Space / A]" on the right, "Skip explanations [hold Esc / B]" on the left | always shown |
| Optional "Try it" line | Atkinson 18, Lamp glow: what to do next ("Lob it at the Spawnling.") | 8 words |

- The card enters with a 150 ms slide and a soft wax-stamp sound; Continue plays a page-turn and the card folds away.
- **Try it:** when the card has a Try it line, Continue resumes the fight and a small Lamp glow marker stays on the highlighted thing until the player does it or 8 s pass. Nothing waits on the player while the clock runs: monsters in that scenario are scripted so the next threat comes after the step, not during it.
- Text is subtitled and read by the screen reader where one is on; text size follows the accessibility setting.

### 1.4 Limits

| Limit | Value |
|---|---|
| Explain pauses per scenario | at most 6 |
| Gap between explain pauses | at least 6 s of running play, except the scenario's first two cards |
| Words per rule sentence | at most 20 |
| Cards per pause | 1 (a second card means a second pause) |
| Explain during a Proving | never |

### 1.5 Skipping

- **Continue** dismisses one card.
- **Hold Esc (or B) for 1 s** on any card: skip every explanation for the rest of this scenario. The scenario plays on at full speed with the edge hints of [the First Night](first-night.md#23-hints) only.
- **Settings, Gameplay, Explanations: On (default) or Off.** Off plays every Drill and Trial with no pauses; medals still count.
- A pause card already seen on this profile is shown again only when the scenario is replayed with **Show all explanations** ticked on the scenario's start panel.
- Every hint card has its Codex entry one key away (F1 or Select), which opens the Codex with the game still paused.

## 2. Layer A: Drills

Three shared tutorial fights at the Lamp-house drill yard, a walled practice quay where the Lamplighters' Guild trains new night-watch. Any class, solo or in a party up to 6. Each drill is 60 to 90 s of play, Fathom 0, and teaches the ideas Night 1 practises.

| Drill | Teaches | Enemies at 1 player | Arena | Ends when |
|---|---|---|---|---|
| 1. **The Bell** | Telegraphs (shape, anchor, order, countdown, the Bell), then acting now against keeping one card for the Bell | 2 Spawnlings, then 2 Drowned Citizens | small, no canal | all monsters down |
| 2. **The Answer** | Answers (kill, move, delay or step out; the slot comes back at half time), then costed Moves | 3 Drowned Citizens arriving one per Bell, then a Lamprey and a Choir Singer by a canal edge | small, one canal edge | 3 Answers made and all monsters down |
| 3. **Everything hits everything** | Friendly fire (the red outline, hold to confirm), enemy-on-enemy hits and Turnabouts | 3 Toll-Takers and 4 Spawnlings | small, a long street with crates | 1 Turnabout and all monsters down |

Drills in a party scale like any encounter (core rules section 11) and use no pauses: each player sees the edge hints they still need. Drills played solo pause to explain:

| Drill | Pause | Highlight | Title | Rule sentence | Try it |
|---|---|---|---|---|---|
| 1 | first intent declared | the intent and its badge | Telegraph | Orange hexes are hit when the Bell rings; the ring shows how long you have. | Hit the Spawnling first. |
| 1 | first Bell | the Bell dial | The Bell | Monsters act only on the Bell, every 4 seconds; you act whenever you like. | none |
| 1 | first card play | the locked slot | Cooldown | A played card locks its slot; a new card draws when the ring fills. | none |
| 1 | Citizens declare while every slot is locked (or Bell 6) | the hand and the Citizen's line | Keep one ready | Firing everything leaves nothing for the next Bell; keep one card for it. | Wait, then answer it. |
| 2 | first card that would be an Answer is aimed | the ½ mark on the aim preview | Answer | Stopping an attack aimed at you brings this slot back in half the time. | Play it now. |
| 2 | first Answer resolves | the slot's ring with the wax stamp | Half time | Answers are why a held card is worth more than a card fired at nothing. | none |
| 2 | Choir Singer declares on the hero | the Move button and its cost | Move | Your Move costs something real; it is worth it to leave a telegraph. | Move out. |
| 3 | first aim with an ally or self in the area | the red outline | Friendly fire | Your attacks hit everything in their area, friends and yourself included. | none |
| 3 | a Toll-Taker's line crosses a Spawnling | the curling arrow | Turnabout | Monsters' attacks hit monsters too, and every Turnabout gives each hero a Star. | Leave the Spawnling in the line. |

When the last drill ends, the game offers the class's Trials (if the class has none done) or Night 1.

## 3. Layer B: Class Trials

### 3.1 Template

Every class has one **Trial set**: 4 or 5 teaching scenarios and a final **Proving**. Scenarios are solo, short (45 to 90 s of play), at Fathom 0, and each reveals one card, die or rule of the class at a time, in this order:

| Step | Scenario reveals | Typical length |
|---|---|---|
| 1 | The class dice group and the first card: what the dice make and how the card spends it | 45 to 60 s |
| 2 | The trait: the one rule no other class has | 45 to 75 s |
| 3 | The Move and its cost | 45 to 75 s |
| 4 | The keepsake or the class's key Rite | 60 to 90 s |
| 5 | The signature combo, built from everything before | 60 to 90 s |
| 6 | **Proving**: a full short fight at real speed, no pauses | 70 to 100 s |

A class may merge two steps (a class with no keepsake teaches its key Rite at step 4; a class whose trait is its dice merges steps 1 and 2), but every set ends with its signature combo and the Proving.

**Scripted hands.** In a teaching scenario the deck is not shuffled: it is a fixed list, so the card being taught is in hand when the scenario wants it and later cards arrive in a known order. Dice may be **loaded** for one roll per scenario (a guaranteed face shown as a gold-rimmed die), so the lesson never waits on luck; a loaded roll is marked so the player knows real rolls are random. The Proving uses the class's real starter deck and fair dice.

**Medals.** Each scenario awards Bronze (clear), Silver (clear with the scenario's skill goal) and Gold (Silver plus the scenario's mastery condition). Medals never change stats or rewards outside the Trials; they feed the mastery badge.

**Data.** One `TrialSetData` per class and one `TrialScenarioData` per scenario:

| Field | Meaning |
|---|---|
| `class_id` | the class |
| `index`, `title`, `teaches` | order in the set, display name, and the `lessons_done` id it writes |
| `arena` | an `ArenaData` |
| `deck_order` | fixed list of card ids, top first; empty for the Proving (real starter deck) |
| `start` | starting HP, Tray faces, gauge values, summons and objects already placed |
| `loaded_rolls` | Bell or trigger, dice group, the faces it shows |
| `waves` | monsters by Bell: enemy id, hex, and an optional `scripted_intent` (the intent it declares first) |
| `explains` | `ExplainData` rows: trigger, condition, highlight targets (1 or 2), title, rule sentence, Try it line |
| `win` | the clear condition |
| `silver`, `gold` | goal conditions as telemetry counters (Answers, Volleys, combos, skid collisions, faces expired, HP lost, Jam paid) |
| `real_speed` | true for the Proving: no explains, no loaded rolls, no scripted intents |

### 3.2 Suggesting Trials

- **First pick of a class:** when a profile selects a class it has never played and has no Trial medal for, class select shows a banner under the class panel: "New to this class? Its Trials take about 8 minutes." with **Play Trials** and **Not now**. Not now confirms the pick and the banner never shows again for that class on that profile.
- In a lobby, picking an unplayed class shows the same banner to that player only, with **Not now** as the default focus so nobody is held up. A player who chooses Play Trials leaves the lobby with a "Back soon" note on their row; the host is never blocked.
- Play, **Trials** lists every class with its Trial medals, including locked classes' Trials once the class is unlocked.

### 3.3 The Proving

The last scenario of every set is a real fight: the class's real starter deck and dice, no pauses, no loaded rolls, a small mixed encounter (about 60% of the standard threat budget) that needs every piece the set taught. Its Silver goal asks for the signature combo at least once; Gold asks for it plus the class's skill measure (for example no Jam paid, or 3 Answers).

### 3.4 Mastery badges

| Badge | Earned by | Shown as |
|---|---|---|
| none | nothing yet | the class tile's plain frame |
| **Apprentice** | Bronze on every teaching scenario | a brass ring around the class icon |
| **Journeyman** | Bronze on the Proving | the ring with a single rivet star |
| **Master** | Gold on the Proving | a full brass wreath with the class element's icon |

The badge shows on class select, on the player's lobby row beside the class name, and in the night summary. It is never required for anything.

### 3.5 Kitchen Witch Trials

*"Cooking for the end of the world is still cooking. Mind the butter."*

The Kitchen Witch's set (kit in the [class overview](../classes/overview.md#1-kitchen-witch)): the Pantry and Ladle Lob, the Larder, Butter Glide, Simmer, the two-ingredient Lob, Three-Course Supper, and the Proving. Six scenarios, about 8 minutes in all.

| # | Title | Teaches | Arena | Deck order (top first) | Win | Silver | Gold |
|---|---|---|---|---|---|---|---|
| 1 | **Mise en Place** | Pantry, the Tray and Ladle Lob | `trial_kitchen_yard` (small, no canal) | Ladle Lob ×4, then Jab ×6 | 4 Spawnlings down | no face expires unused | clear in under 45 s |
| 2 | **A Spoonful of Milk** | Milk Lulls (an Answer), Milk on allies heals | `trial_kitchen_yard` | Ladle Lob ×6, Jab ×4 | 3 Drowned Citizens down | 2 Answers | 3 Answers and no damage taken from a Citizen |
| 3 | **Butter Glide** | the Move, its cost, gliding and skids | `trial_scullery_lane` (a 1-hex lane by a canal) | Ladle Lob ×6, Jab ×4 | Lamprey and 2 Toll-Takers down | 1 skid collision | 2 skid collisions and no Jam paid |
| 4 | **On the Hob** | Simmer (keepsake), Larder (8 faces) and Spoil | `trial_kitchen_yard` | keepsake Simmer; Ladle Lob ×6, Jab ×4 | survive 8 Bells, then all monsters down | stand by the cauldron for 3 Bell heals | Spoil costs nothing (every spoiled face had under 2 s left) |
| 5 | **Two Ingredients, One Ladle** | the in-card combo: Cheese then Milk is Slumber; Ferment then Milk is Souring; wrong order fizzles | `trial_scullery_lane` | Ladle Lob ×8, Jab ×2 | 2 Toll-Takers, 2 Brinebloats down | 1 Slumber | 2 Slumbers and no fizzle |
| 6 | **Three-Course Supper** (Proving) | everything at real speed | `tallow_quay` | real starter deck | the encounter cleared | Three-Course Supper hits 3+ monsters once | Silver, plus 1 Slumber, no Jam paid, and 50%+ HP left |

**Scenario 1, Mise en Place.** Start: full HP, empty Tray, Pantry ready, Simmer not in hand (its slot shows locked with a "later" seal). Bell 0: 1 Spawnling at range 3; Bells 2, 3, 5: one more each.

| Trigger | Highlight | Title | Rule | Try it |
|---|---|---|---|---|
| start | the Pantry group | Pantry | Your Pantry rolls three Moon dice: Milk, Cheese and Ferment ingredients. | Roll the Pantry. |
| first roll lands (loaded: Milk, Cheese, Pips 4) | the Tray | Tray | Rolled faces wait here for 8 seconds, then spoil; use them before they go. | none |
| Spawnling declares on the hero | Ladle Lob and the Spawnling | Ladle Lob | Throws stew 3 hexes for 2 damage, plus whatever ingredients you add. | Lob it at the Spawnling. |
| first Lob with an Essence lands | the Spawnling's status pip | Seasoning | Each ingredient adds its element: Cheese roots a monster, Milk soothes it. | none |

**Scenario 2, A Spoonful of Milk.** Start: a training dummy ally (a Lamplighters' Guild cadet, 20 HP, does not act) stands 2 hexes away, at 12 HP. Bells 0, 2 and 4: a Drowned Citizen walks in and its scripted first intent is a line of 2 covering the hero.

| Trigger | Highlight | Title | Rule | Try it |
|---|---|---|---|---|
| first Citizen declares | its line and Ladle Lob | Lulled | Milk delays a monster's attack one Bell; delaying an attack aimed at you is an Answer. | Lob with Milk on it. |
| first Answer | the slot's ring and its wax stamp | Answer | An Answer brings the slot back in half the time. | none |
| cadet in Lob range, Milk face in Tray | the cadet | Milk heals | Milk on a friend heals 2 instead; Cheese on a friend gives Rind. | Feed the cadet. |

**Scenario 3, Butter Glide.** Start: two Milk faces in the Tray. Bell 0: a Lamprey in the canal facing the lane. Bell 3: two Toll-Takers at the far end of the lane, which is the only way to the hero.

| Trigger | Highlight | Title | Rule | Try it |
|---|---|---|---|---|
| Lamprey declares a line over the hero | the Move button and its cost icon | Butter Glide | Lay 3 hexes of butter and glide along it; it costs a Milk or Cheese face. | Glide out of the line. |
| first glide ends | the butter trail | Butter | Friends glide on butter; monsters skid until they hit something, for 2 each. | none |
| Toll-Takers enter the lane | the lane hex and the Toll-Taker's line | Skid | A skidding monster's attack turns with it, onto whatever it faces. | Butter the lane. |
| no Milk or Cheese face, Move ready | the Jam icon on the Move cost | Jam | Without a face the Move costs Jam 2: your next slot locks for 2 s. | none |

**Scenario 4, On the Hob.** Start: Simmer in its keepsake slot, ready. A Cheese face and a Ferment face in the Tray. Spawnlings surface two at a time on Bells 1, 3, 5 and 7; one Brinebloat surfaces on Bell 4.

| Trigger | Highlight | Title | Rule | Try it |
|---|---|---|---|---|
| start | the Simmer card and its wax seal | Keepsake | Simmer is always yours: it returns to this slot after its cooldown. | Set the cauldron. |
| cauldron placed | the cauldron and the hexes around it | Simmer | Each Bell, friends beside the cauldron heal 2 and gain a face of its ingredient. | Stand beside it. |
| first Simmer play | the Spoil icon and the oldest Tray face | Spoil | Simmer spoils your oldest face; play it when that face was going stale anyway. | none |
| Tray reaches 7 faces | the Tray's 8 slots | Larder | Your Tray holds 8 faces, not 6, so you can save ingredients for a meal. | none |

**Scenario 5, Two Ingredients, One Ladle.** Start: Tray loaded with Cheese, Milk, Ferment, Milk. Bell 0: a Toll-Taker declares a line over the hero. Bells 2 and 4: a Brinebloat surfaces beside the remaining monsters. Bell 5: a second Toll-Taker.

| Trigger | Highlight | Title | Rule | Try it |
|---|---|---|---|---|
| start | Ladle Lob's two sockets and the Toll-Taker | Two ingredients | Cheese first, then Milk, in one Lob: Slumber, and its next attack is cancelled. | Lob Cheese, then Milk. |
| first Slumber | the cancelled intent fading | Slumber | A combo cancelling an attack on you is an Answer, and a big one. | none |
| a Brinebloat has Proving | the Bloat's Proving pip and its detonator hint icons | Souring | Ferment, then Milk, sours the milk: Curdled for 2 Bells and more Proving. | none |
| first fizzle (if any) | the grey puff | Order | Primer first, detonator second; the other way round, nothing fires. | none |

**Scenario 6, Three-Course Supper (Proving).** The Kitchen Witch's real starter deck (Simmer keepsake, Ladle Lob, Three-Course Supper and the starter fillers), fair dice, no pauses, the `tallow_quay` arena. Encounter, 13 threat: 4 Spawnlings, 2 Brinebloats, 2 Toll-Takers and 1 Lamprey, a third at Bell 0 and the rest surfacing over Bells 1 to 8. Before it starts, one plain panel (not a pause) shows the Three-Course Supper card with the line "Needs all three ingredients. Hold them in your Larder across two rolls." This is the only place the set introduces a card without a pause; the panel waits for Continue.

### 3.6 The other nine classes

One line per class: its scenarios in order, the last always the Proving.

| Class | Trial outline |
|---|---|
| Lamplighter | Light a Lamp (the keepsake, 1 damage to each adjacent monster when it is placed, and Exposed at each Bell); Arc the Wick (damage only on lines between lamps, friends included); Wick Jump (the Move, paid in lamp HP); Pilot Flame (wider lamps, Pressure, Recoil timed under Ward); Limelight (Pressure then Gaslight along a lamp line); Proving. |
| Lockkeeper | Sluice dice (Brine and Rust faces, Salted); Waterborn (standing in the canal); Lock Swim (the Move, its Jam, free with Brine, and 1 HP on every second swim that ends in the canal); Open the Sluice (pushes, knockdowns and drowning small monsters); High Water and Pitting (flood, then Salted into Rust); Proving. |
| Notary of the Deep | Fine Print (seeing next Bell's intents); Amend the Clause (the keepsake: rotate an intent onto a monster); Substitution (the Move: swap into or out of a telegraph); Binding Contract (two monsters share damage; Jam 3 timed); Countersigned (swap order numbers so the first attack clears the second); Proving. |
| Bellringer | Carillon dice and Resonance (Satchel cooldown shrinks at each Bell); Carry on the Peal (the Move, cheap on the beat); Toll (Lull everything near you as an Answer); Change-Ringing (faster cooldowns for friends, Exhaust); Early Bell (ring the Bell early to land intents on monsters' terms); Proving. |
| Stoker | Firebox dice and the Boiler (hurt fills it; Cracks feed it); Shovel (keepsake: hit, push 1 and Enrage timed on a kill); Steam Dash (the Move, paid in Boiler or HP); Banked Coals (take the hit on purpose); Blow the Valve (vent a full Boiler into a crowd, then Overheat avoided); Proving. |
| Affineur | Roll Out a Wheel (the keepsake: wheels as cover); Heavy (cannot be pushed, stand in a Lamprey's line); Bowl (push a wheel for 4 + hexes); Ride the Wheel (the Move, paid in wheel HP); Aged Rind and Fondue (Rind on a friend, then Curdled into Steam); Proving. |
| Scrap Shepherd | Flock (lambs, and Motion faces when one falls); Whistle (keepsake: herd every lamb at once into Bumps); Shepherd's Crook (the Move: swap with a lamb in a telegraph); Flocking (packed lambs nibble; Jam 3 timed); Blue Vein with Rust nibbles on a Curdled monster; Proving. |
| Underwriter | Ledger dice and Bad Debt (Cracks stay in the Tray, +1 s cooldown, 1 HP each per Bell); Adjust the Odds (Flip a Crack into a Star and collect 3 damage); Hedged Leap (the Move and its coin toss, or a Star to skip it); Policy (insure a friend for Stars, Exhaust); Double or Nothing (the signature gamble, read before you toss); Proving. |
| The Half-Drowned | Undertow dice and Corruption (Cracks feed it, +1 damage per 2; at 4 or more, 1 HP per Bell); Grasp of the Deep (pull and hit, Corruption +1); Drag Under (the Move: surface by the canal or a Proving monster); Let It In (hits apply Proving; take hold avoided at 10); Spore Bloom (burst every Proving monster at once); Proving. |

## 4. How the layers fit

```mermaid
flowchart LR
  F[First run] -->|offered| D[Drills 1 to 3]
  F -->|Not now| N1[Night 1]
  D --> N1
  CS[First pick of a class] -->|suggested| TR[Class Trials]
  CS -->|Not now| L[Lobby or campaign]
  TR --> L
  N1 --> N2[Night 2 and on]
```

- Night 1's tides practise the Drills' ideas in a real campaign fight, with edge hints only for ideas the profile has not done ([the First Night, section 2](first-night.md#2-onboarding)).
- Dread is taught as something to read and answer (brace with Ward, an Answer, or leaving its 2-hex area), never as a trap: its first appearance is the Night 1 boss's phase break, with a Slow 8 s warning.

## 5. Pillar check

| Pillar | How the layers serve it | Risk | Guard |
|---|---|---|---|
| High dopamine | Every scenario ends on its class's loudest moment (Slumber, a full Valve, a Countersigned redirect); medals and badges to chase | Pauses kill momentum | At most 6 per scenario, 6 s apart, one sentence each; skip all with one hold; the Proving has none |
| Skill over spamming | Trials teach timing as a class skill (Spoil timed, Jam timed, combos in order) and grade it with Silver and Gold | Players learn a script, not a skill | Fixed decks only in teaching scenarios; the Proving uses the real deck and fair dice |
| Readable telegraphs | Pauses freeze every telegraph exactly as it was, so the player can read it at leisure; dimming never hides one | none | Section 1.2 |
| Co-op 1 to 6 | Drills run in parties; Trials are solo by design and never block a lobby; badges show who knows what | A new player holding up a party | Never gated; Not now is the default in a lobby |
