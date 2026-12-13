# Onboarding

Fights run in real time, so a player has no time to read card text mid-fight. Bell & Brine therefore teaches each player their class in a short solo **Class Trial** before the campaign asks anything of them, and keeps in-fight help down to edge hints of a few words.

| Layer | What | Players | Can pause to explain | When |
|---|---|---|---|---|
| **Class Trial** | One solo trial per class: a **Basics** scenario on the core rules, three scenarios on the class's own cards, dice and Move, then a **Proving** at real speed. About 7 minutes for a first-time player | 1, on the player's own machine, even inside a party | yes, except in the Proving | before a campaign night for every player who has not finished their class's trial (section 1); always in Play, Trials |
| Night 1 | The campaign's first night, one idea per tide, with edge hints for anything the player has not yet shown they know | 1 to 6 | no (host pause only) | the campaign itself ([the First Night](first-night.md)) |

- **One parallel block.** In a party, every player who needs a trial plays it at the same time, each alone, and the party meets on the first map when everyone is done. The game says plainly that this is intended (section 1.2).
- **Only once per class.** A player who has finished their class's trial skips it. Solo players never wait for anyone.
- **One learning record.** Each profile stores which ideas it has shown it knows (`lessons_done`). A trial scenario and a Night 1 tide both write to it, so Night 1 shows no edge hint for an idea the trial already taught.
- **Mastery badges.** Each class shows a badge on class select and on the player's row in the lobby, so a party can see at a glance who knows their class (section 6.3).
- **Current rules.** Trials use the live rules: the Bell rings every 5 s, dice groups roll themselves whenever their cooldown ends, and every die is a d6 with its real faces, Blanks included (a Blank waits and rerolls by itself). Scripted rolls are loaded only where a beat says so.

## 1. The parallel trial block

### 1.1 Flow

```mermaid
flowchart TD
  L[Lobby: classes confirmed, host presses Start] --> Q{Any player without a finished trial for their class?}
  Q -->|no| M[First campaign map]
  Q -->|yes| C[Full-screen card: everyone trains alone]
  C --> T[Players who need it: their own Class Trial]
  C --> W[Players who have finished it: watch, heckle or replay]
  T -->|Proving cleared| W
  W --> R{Whole party done?}
  R -->|yes| G[10 s 'Party ready' countdown]
  R -->|host starts without a stalled or missing player| G
  G --> M
```

- The block runs after the host presses **Start** in the lobby of a campaign night, once every class is confirmed. It is skipped entirely when every player has already finished the trial for the class they picked.
- "Finished" means the trial's Proving has been cleared on this profile at least once (the Journeyman badge, section 6.3). Medals below that do not count.
- A player who has finished their trial goes straight to waiting (section 2). A player who has not starts their trial at once; there is no per-player Not now inside a campaign, because the rest of the party is training anyway.
- **Solo:** a solo player who needs the trial plays it and goes straight to the first map when the Proving is cleared, with no waiting screen. A solo player who has finished it goes straight to the map.
- Outside a campaign (Standard fight, Endless, Play, Trials), a trial is an offer: the first time a profile picks a class it has never played, class select shows "New to this class? Its trial takes about 7 minutes." with **Play Trial** and **Not now**.

### 1.2 Telling the party it is intended

Players should never think the game has split the party by mistake.

- **Lobby line.** Once every class is confirmed in a campaign lobby, a line under the player list reads: "Everyone trains alone at the same time. You'll meet on the first map when the whole party is ready." Each player row shows **Trial, about 7 min** or **Trial done** beside the class name.
- **Full-screen card.** When the block starts, every player sees a full-screen brass card for 6 s (any key continues early): the title **Class Trials**, the same sentence as the lobby line, and one row per player with their name, ring colour, class icon and either **Training** or **Done: you can watch**. A player who skips their trial sees **You've done this trial. Watch your friends or replay yours.**
- The card plays the Lamp-house drill yard's bell once, so the start is heard as well as seen.

### 1.3 Party progress strip

A thin strip along the top edge of every screen in the block, for trainees and watchers alike, one chip per player:

| Part | Shows |
|---|---|
| Ring colour and name | who it is (art guide section 4.5 colours and shape marks) |
| Class icon | their class |
| Step pips | One pip per beat of that class's Trial script (6 for every current script): filled for cleared beats, pulsing for the current one |
| State | Training, Explaining (a pause card is up), Paused, Done, Watching *name*, Replaying, Disconnected |

- The strip never shows timers, so nobody is rushed by a countdown on their friends.
- It sits above the HUD and never covers a telegraph; in the trainee's own view it collapses to the chips' icons while an intent is live within 2 hexes of their hero.
- Clicking or selecting a chip (watchers only) switches to watching that player.

### 1.4 Starting the first map

- When the last player clears their Proving, every screen shows **The party is ready** with a 10 s countdown, then the party loads into the first map together (Night 1: the story intro, then the district map, as in [the First Night](first-night.md)).
- Replays and watching end when the countdown ends; a replay's unfinished scenario awards nothing.
- **Disconnects and stalls.** The host sees **Start without *name*** on a player's chip when that player has disconnected for 60 s, or has made no input for 90 s, or has been in the block for 12 minutes. Pressing it asks once to confirm, then starts the countdown. A player left behind keeps their trial progress on their profile and rejoins between fights like any late joiner. The button never appears for anyone else's client.

## 2. Waiting, watching and heckling

Finished players are never idle. Voice chat is assumed, so most advice and roasting happens there; the game adds a view, emotes and enemy heckles.

### 2.1 Watching

- **Watch** shows any unfinished player's trial, live, exactly as the trainee sees it: the arena, telegraphs, hand, Tray, cooldowns and any hint card. It is read-only: a watcher cannot pause, aim, play or skip anything.
- Switch players with the strip chips, Q and E, or the shoulder buttons. The camera follows the trainee's camera; **Free look** (hold right mouse or the right stick) pans away and snaps back on release.
- Several watchers can watch the same trainee. The trainee's chip shows an eye and a count, and nothing else changes for the trainee.

### 2.2 Emotes

- A wheel of 8 emotes, 4 cheers and 4 heckles: Bravo, Lovely Answer, Bell's on your side, Clap; and Butterfingers, Yawn, Rotten Tomato, Wrong Way.
- One emote per watcher every 3 s. Each shows for 3 s as a small icon with the watcher's ring colour, stacked at the edge of the trainee's screen beside the strip, never over the play area.
- Emotes cost nothing and change nothing.

### 2.3 Enemy heckles

- A watcher can click or select any enemy in the trial they are watching to **voice** it, then type chat lines. Each line shows as that enemy's speech bubble for about 4 s, with a small tag in the watcher's ring colour.
- Each watcher voices one enemy at a time (selecting another enemy switches) and can send at most one bubble every 2 s. When the voiced enemy dies, the watcher is offered its nearest neighbour.
- Heckles are purely cosmetic. They never change the enemy's AI, its intents or anything else in the fight.
- Bubbles never cover a telegraph or an intent icon: a bubble that would overlap one moves to the nearest clear side of its enemy, and shrinks to a small speech icon if no side is clear.
- There is no profanity filter: parties are private groups of friends.
- The trainee has one **Mute heckles** toggle (in the pause menu and on the strip), which hides enemy heckle bubbles and heckle emotes for the rest of the trial. Cheers still show.

### 2.4 Replaying

- A finished player can **Replay** any scenario of their own class's trial while they wait, with Explanations on or off. Medals earned in a replay count.
- While replaying, their chip reads Replaying and they can still be watched by other finished players, with the same emotes and heckles.

## 3. Pause and explain

Pause and explain is how Class Trials teach: the game stops, points at one thing, says one sentence, and carries on. Every trial is a solo fight that runs on the trainee's own machine, even when the party is training at the same time, so stopping its clock costs nobody else anything. Party fights (Night 1 and later) never pause to explain.

### 3.1 What freezes

A pause and explain is the pause of core rules section 2.1, started by the game instead of the player, and applied to the trainee's own trial only. Everything in that trial freezes exactly as it does there:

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
- A Proving (section 6.1) never pauses to explain. The trainee can still pause it themselves.
- Spectators (section 2) see the same freeze and the same hint card, so a friend on voice chat can read along.

### 3.2 The highlight

- The world and HUD dim to 40% brightness, except a **cut-out** around the highlighted thing: a card in hand, a die or face in the Tray, a dice group, the Move button, a gauge, a unit, an intent or a hex.
- The cut-out has Bone corner brackets (the focus brackets of art guide section 13.3) that close in from 1.2× to 1× over 200 ms and then pulse gently.
- At most **two** things are highlighted at once (for example a card and the monster it should hit), joined by a thin Bone arrow.
- Telegraphs inside or outside the cut-out keep their colours, patterns and badges; dimming never hides one.

### 3.3 The hint card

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

### 3.4 Limits

| Limit | Value |
|---|---|
| Explain pauses per scenario | at most 6 |
| Gap between explain pauses | at least 6 s of running play, except the scenario's first two cards |
| Words per rule sentence | at most 20 |
| Cards per pause | 1 (a second card means a second pause) |
| Explain during a Proving | never |

### 3.5 Skipping

- **Continue** dismisses one card.
- **Hold Esc (or B) for 1 s** on any card: skip every explanation for the rest of this scenario. The scenario plays on at full speed with the edge hints of [the First Night](first-night.md#23-hints) only.
- **Settings, Gameplay, Explanations: On (default) or Off.** Off plays every Class Trial with no pauses; medals still count.
- A pause card already seen on this profile is shown again only when the scenario is replayed with **Show all explanations** ticked on the scenario's start panel.
- Every hint card has its Codex entry one key away (F1 or Select), which opens the Codex with the game still paused.

## 4. Trial structure

### 4.1 Template

Every class has one **Trial**, solo, at Fathom 0: it follows the beats of that class's script in [Class Trials](trials/README.md) (six beats in every current script), played in order. The table below is the shared shape those beats build on.

| Step | Scenario | Teaches | Play time |
|---|---|---|---|
| **B** | **Basics** | The core rules, using Jab and one card of the class (section 4.2) | 50 s |
| 2 | Class scenario | The trait and the first signature card | 45 to 50 s |
| 3 | Class scenario | The Move and its cost | 45 to 50 s |
| 4 | Class scenario | The keepsake or key Rite, then the signature combo | 45 to 50 s |
| **P** | **Proving** | A full short fight at real speed, no pauses (section 6.1) | 75 to 80 s |

A class may swap steps 2 and 3 when its Move needs the trait first, but every trial starts with Basics and ends with its signature combo and the Proving.

**Scripted hands.** In every scenario but the Proving the deck is not shuffled: it is a fixed list, so the card being taught is in hand when the scenario wants it and later cards arrive in a known order. A dice group may be **loaded** for one roll per scenario (a guaranteed face shown as a gold-rimmed die), so the lesson never waits on luck; a loaded roll is marked so the player knows real rolls are random. Dice groups roll themselves as in any fight. The Proving uses the class's real starter deck and fair dice.

### 4.2 Basics

The Basics scenario is the same lesson for every class, in the Lamp-house drill yard, a walled practice quay where the Lamplighters' Guild trains new night-watch. Its deck is Jab plus the class's Basics card (section 4.4), and a Guild cadet (a training dummy ally, 20 HP, does not act) stands 2 hexes from the hero. Bell 0: 2 Spawnlings at range 3; Bells 3 and 5: a Drowned Citizen each, whose scripted first intent is a line of 2 over the hero. It ends when every monster is down.

| Pause | Highlight | Title | Rule sentence | Try it |
|---|---|---|---|---|
| first intent declared | the intent and its badge | Telegraph | Orange hexes are hit when the Bell rings; the ring shows how long you have. | Hit the Spawnling first. |
| first Bell | the Bell dial | The Bell | Monsters act only on the Bell, every 5 seconds; you act whenever you like. | none |
| first roll lands (loaded) | the dice group, the Tray and a face's basic-use icon | Dice | Your dice roll themselves; faces wait in the Tray, then spoil. Click one on its own for its basic use. | Click the Ward face. |
| first card selected | its lit sockets and the Fire button | Play a card | Click lit faces into the card, then fire with the button or its key again; its slot locks until the ring fills. | Add a Force face, then fire. |
| first card that would be an Answer is aimed | the ½ mark on the aim preview | Answer | Stopping an attack aimed at you brings this slot back in half the time. | Play it now. |
| first aim with the cadet in the area | the red outline | Friendly fire | Your attacks hit everything in their area, friends and yourself included. | none |

Keeping a card ready for the Bell, Volleys, Turnabouts and Dread are taught by Night 1's edge hints ([the First Night, section 2](first-night.md#2-onboarding)); a class whose kit is built on Turnabouts (Notary, Lockkeeper, Kitchen Witch) also teaches them in its own scenarios.

### 4.3 Length budget

Every trial targets **6 to 8 minutes for a first-time player**, and all ten classes land within about 1 minute of each other, so a party finishes close together. The estimate counts:

- play time with the clock running;
- **8 s per explain pause** (reading 20 words and pressing Continue);
- **6 s per scenario** for its start panel and medal card;
- **8 s** for the Proving's intro panel.

It assumes no retries. A retried scenario adds its own length; telemetry (section 6.4) checks the real median.

| Class | Play time B / 2 / 3 / 4 / P | Explain pauses | First-time length |
|---|---|---|---|
| Kitchen Witch | 50 / 45 / 50 / 45 / 80 s | 15 | 7 min 08 s |
| Lamplighter | 50 / 50 / 45 / 45 / 75 s | 15 | 7 min 03 s |
| Lockkeeper | 50 / 45 / 50 / 45 / 80 s | 15 | 7 min 08 s |
| Notary of the Deep | 50 / 45 / 45 / 50 / 75 s | 15 | 7 min 03 s |
| Bellringer | 50 / 45 / 45 / 50 / 80 s | 15 | 7 min 08 s |
| Stoker | 50 / 45 / 45 / 50 / 80 s | 14 | 7 min 00 s |
| Affineur | 50 / 45 / 50 / 50 / 80 s | 14 | 7 min 05 s |
| Scrap Shepherd | 50 / 50 / 45 / 45 / 80 s | 15 | 7 min 08 s |
| Underwriter | 50 / 45 / 45 / 50 / 75 s | 15 | 7 min 03 s |
| The Half-Drowned | 50 / 45 / 50 / 45 / 80 s | 15 | 7 min 08 s |

The spread is 8 s on paper. A class whose measured median drifts more than 30 s from the others is retuned by trimming or adding a wave in one class scenario, never by cutting a pause from Basics.

### 4.4 What each trial teaches

Kits are in the [class overview](../classes/overview.md). Six classes are open at the start and the other four join one per night ([campaign roster](../classes/overview.md#campaign-roster)); each class's trial appears in Play, Trials, and in the parallel block, once that class is unlocked.

| Class | Basics card | 2 | 3 | 4 | Proving Silver goal |
|---|---|---|---|---|---|
| Kitchen Witch | Ladle Lob (Milk Lulls as the Answer) | **Butter Glide**: the Move and its cost, allies glide, monsters skid, aimed attacks turn with the skid | **On the Hob**: Simmer (keepsake), Larder (8 faces), Spoil timed on a stale face | **Two Ingredients, One Ladle**: Cheese Curdles, Milk Lulls; layer both on one monster, Milk only once its attack is showing | Three-Course Supper hits 3+ monsters |
| Lamplighter | Arc the Wick (one lamp already lit) | **Light a Lamp**: the keepsake, the lamp network, 1 damage to each adjacent monster when placed, Exposed at each Bell | **Wick Jump**: the Move, paid in lamp HP; the flash line hits allies too | **Pilot Flame**: wider lamps, Pressure each Bell, Recoil timed under Ward | one Arc the Wick hits 3+ monsters |
| Lockkeeper | Open the Sluice | **Waterborn**: standing in the canal, and pushes that drown small monsters | **Lock Swim**: the Move, Jam 2, none with a Ward face, 1 HP on every second swim that ends in the canal | **High Water and the Lock Gate**: flood the street, Exhaust, gate Bumps and Corroded | 3 monsters drowned |
| Notary of the Deep | Quill Flick | **Fine Print and Amend the Clause**: see next Bell's intents; the keepsake rotates one onto a monster; Enrage | **Substitution**: the Move, swapping into or out of a telegraph | **Countersigned**: swap order numbers so the first attack clears the second; Binding Contract with Jam 3 timed | 2 Turnabouts |
| Bellringer | Toll (Knell 1, fades 1 Bell after the last Toll; Milk Lulls as an Answer) | **Resonance**: the Satchel's cooldown shrinks at each Bell | **Carry on the Peal**: the Move, cheap in the 1 s after a Bell | **Change-Ringing and Early Bell**: faster cooldowns for friends, Exhaust; Early Bell is a Loud Bell (growing statuses, Knell included, grow twice), Jam 2 | a Loud Bell doubles Knell |
| Stoker | Shovel (keepsake; Enrage on a kill) | **Boiler**: lost HP fills it, Ward does not; Banked Coals to take the hit on purpose | **Steam Dash**: the Move, paid in Boiler or HP, hits allies on its line | **Blow the Valve**: vent a full Boiler into a crowd before it Overheats | Blow the Valve hits 3+ monsters |
| Affineur | Bowl (one wheel already placed) | **Roll Out a Wheel and Heavy**: the keepsake as cover; stand unmoved in a Lamprey's line | **Ride the Wheel**: the Move, paid in wheel HP | **Aged Rind**: Rind on a friend with Exhaust; a long Bowl for Curdled | a Bowl of 5+ hexes |
| Scrap Shepherd | Whistle (keepsake; two lambs already wound) | **Flock**: Wind a Lamb (also a keepsake), lambs nibble, a fallen lamb drops a Motion face | **Shepherd's Crook**: the Move, swapping with a lamb inside a telegraph | **Flocking**: packed lambs nibble for 3 and take no Bumps; Jam 1 | one Whistle Bumps 3+ monsters |
| Underwriter | Jab (Adjust the Odds Gifts a face to the cadet) | **Interest**: Blanks wait, then reroll one symbol bigger, so spending fast brings bets back | **Hedged Leap**: the Move's coin toss, or a Motion face to skip it | **Adjust the Odds, Policy and Double or Nothing**: Flip, Set or Gift a face, then collect 2 and Blot; insure a friend for `force x2` faces, Exhaust; read the Tray before you toss | Double or Nothing wins with 2+ Force gained |
| The Half-Drowned | Grasp of the Deep | **Corruption**: your own cards and Drag Under feed it, +1 damage per 2; at 4 or more, 1 HP per Bell. **Let It In** applies Proving and does not heal | **Drag Under**: the Move, surfacing by the canal or a Proving monster | **Spore Bloom**: monsters gain Proving and Bloom, then burst at the next Bell; keep Corruption under 10 so the deep never takes hold | Spore Bloom bursts 3+ monsters |

Each class scenario has 3 explain pauses (2 for the Stoker's and the Affineur's Move scenarios, whose Moves need one sentence less), so every trial has 14 or 15.

## 5. Kitchen Witch trial

*"Cooking for the end of the world is still cooking. Mind the butter."*

| # | Title | Teaches | Arena | Deck order (top first) | Win | Silver | Gold |
|---|---|---|---|---|---|---|---|
| B | **Mise en Place** | Basics (section 4.2) with the Pantry, Ladle Lob and Milk's Lull | `trial_drill_yard` | Ladle Lob ×4, then Jab ×6 | all monsters down | 2 Answers | 3 Answers and the cadet untouched |
| 2 | **Butter Glide** | the Move, its cost, gliding and skids | `trial_scullery_lane` (a 1-hex lane by a canal) | Ladle Lob ×6, Jab ×4 | a Lamprey and 2 Toll-Takers down | 1 skid collision | 2 skid collisions and no Jam paid |
| 3 | **On the Hob** | Simmer (keepsake), Larder (8 faces) and Spoil | `trial_kitchen_yard` (small, no canal) | keepsake Simmer; Ladle Lob ×6, Jab ×4 | survive 6 Bells, then all monsters down | stand by the cauldron for 3 Bell heals | Spoil costs nothing (every spoiled face was about to spoil anyway) |
| 4 | **Two Ingredients, One Ladle** | layering: Cheese Curdles, Milk Lulls a live attack; both on one monster at once | `trial_scullery_lane` | Ladle Lob ×8, Jab ×2 | 2 Toll-Takers and 2 Brinebloats down | 1 monster Curdled and Lulled at once | 2 such monsters and no Milk Lob wasted before an attack shows |
| P | **Three-Course Supper** (Proving) | everything at real speed | `tallow_quay` | real starter deck | the encounter cleared | Three-Course Supper hits 3+ monsters | Silver, plus 1 monster Curdled and Lulled at once, no Jam paid, and 50%+ HP left |

**Mise en Place.** The Basics pauses of section 4.2, with the Kitchen Witch's words: the Dice pause highlights the Pantry ("Your Pantry rolls three Moon dice by itself: Force, Motion and Ward ingredients."), its loaded roll shows Motion, Ward and `force x2`, and the Answer pause asks for a Lob with Milk chosen, which Lulls the Citizen.

**Butter Glide.** Start: two Ward faces in the Tray. Bell 0: a Lamprey in the canal facing the lane. Bell 3: two Toll-Takers at the far end of the lane, which is the only way to the hero.

| Trigger | Highlight | Title | Rule | Try it |
|---|---|---|---|---|
| Lamprey declares a line over the hero | the Move button and its cost icon | Butter Glide | Lay 3 hexes of butter and glide along it; it costs a Ward face. | Glide out of the line. |
| first glide ends | the butter trail | Butter | Friends glide on butter; monsters skid until they hit something, for 2 each. | none |
| Toll-Takers enter the lane | the lane hex and the Toll-Taker's line | Skid | A skidding monster's attack turns with it, onto whatever it faces. | Butter the lane. |

**On the Hob.** Start: Simmer in its keepsake slot, ready; a Ward face and a `force x1` face in the Tray. Spawnlings surface two at a time on Bells 1, 3 and 5; one Brinebloat surfaces on Bell 4.

| Trigger | Highlight | Title | Rule | Try it |
|---|---|---|---|---|
| start | the Simmer card and its wax seal | Simmer | A keepsake: set the cauldron, and friends beside it heal 2 each Bell. | Set it and stand beside it. |
| first Simmer play | the Spoil icon and the oldest Tray face | Spoil | Simmer spoils your oldest face; play it when that face was going stale anyway. | none |
| Tray reaches 7 faces | the Tray's 8 slots | Larder | Your Tray holds 8 faces, not 6, so you can save ingredients for a meal. | none |

**Two Ingredients, One Ladle.** Start: Ladle Lob in two hand slots; Tray loaded with Motion, Motion, `force x2`, Ward. Bell 0: a Toll-Taker declares a line over the hero. Bells 2 and 4: a Brinebloat surfaces beside the remaining monsters. Bell 5: a second Toll-Taker.

| Trigger | Highlight | Title | Rule | Try it |
|---|---|---|---|---|
| start | Ladle Lob's element choice and the Toll-Taker | Two ingredients | Cheese Curdles: it cannot walk. Milk Lulls: its live attack lands a Bell later. | Lob Cheese at it. |
| the Toll-Taker's line is showing | the live intent and the Milk choice | Milk now | Lulled works on attacks already showing, so Milk goes in after the line appears. | Lob Milk. |
| first monster with both | its two status pips | Both at once | Statuses never cancel each other: stack them and it is slow and late at once. | none |

**Three-Course Supper (Proving).** The Kitchen Witch's real starter deck, fair dice, no pauses, the `tallow_quay` arena. Encounter, 13 threat: 4 Spawnlings, 2 Brinebloats, 2 Toll-Takers and 1 Lamprey, a third at Bell 0 and the rest surfacing over Bells 1 to 8. Before it starts, one plain panel (not a pause) shows the Three-Course Supper card with the line "Pays in full with all three ingredients. Hold them in your Larder across two rolls." This is the only card the trial introduces without a pause; the panel waits for Continue.

The other nine classes' scenarios are written to the same template from the outline in section 4.4, as data, when each class is finished.

## 6. Proving, medals and data

### 6.1 The Proving

The last scenario of every trial is a real fight: the class's real starter deck and dice, no pauses, no loaded rolls, a small mixed encounter (about 60% of the standard threat budget) that needs every piece the trial taught. It runs at the trainee's chosen game speed. Its Silver goal is the class's goal in section 4.4; Gold asks for Silver plus the class's skill measure (for example no Jam paid, or 3 Answers). Clearing it finishes the trial (section 1.1).

### 6.2 Medals

Each scenario awards Bronze (clear), Silver (clear with the scenario's skill goal) and Gold (Silver plus the scenario's mastery condition). Medals never change stats or rewards outside the trials; they feed the mastery badge.

### 6.3 Mastery badges

| Badge | Earned by | Shown as |
|---|---|---|
| none | nothing yet | the class tile's plain frame |
| **Apprentice** | Bronze on Basics and every class scenario | a brass ring around the class icon |
| **Journeyman** | Bronze on the Proving: the trial is finished | the ring with a single rivet star |
| **Master** | Gold on the Proving | a full brass wreath with the class element's icon |

The badge shows on class select, on the player's lobby row beside the class name, on the party progress strip, and in the night summary.

### 6.4 Data and telemetry

One `TrialSetData` per class and one `TrialScenarioData` per scenario:

| Field | Meaning |
|---|---|
| `class_id` | the class |
| `index`, `title`, `teaches` | order in the trial (0 is Basics), display name, and the `lessons_done` id it writes |
| `arena` | an `ArenaData` |
| `deck_order` | fixed list of card ids, top first; empty for the Proving (real starter deck) |
| `start` | starting HP, Tray faces, gauge values, summons, allies and objects already placed |
| `loaded_rolls` | Bell or trigger, dice group, the faces it shows |
| `waves` | monsters by Bell: enemy id, hex, and an optional `scripted_intent` (the intent it declares first) |
| `explains` | `ExplainData` rows: trigger, condition, highlight targets (1 or 2), title, rule sentence, Try it line |
| `win` | the clear condition |
| `silver`, `gold` | goal conditions as telemetry counters (Answers, Volleys, statuses layered, skid collisions, faces expired, HP lost, Jam paid) |
| `real_speed` | true for the Proving: no explains, no loaded rolls, no scripted intents |
| `target_seconds` | the first-time length budget of section 4.3 for this scenario |

Basics is one shared `TrialScenarioData` with a per-class `basics_card` and Dice-pause wording on each `TrialSetData`.

Telemetry records each first-time player's real length per scenario, retries, pauses skipped, and time spent waiting in the block. Targets: median trial 6 to 8 minutes, every class's median within 1 minute of every other, and median party wait under 90 s.

## 7. Technical note

For the Engineer, who owns the details:

- Each trial runs locally on its trainee's client as its own `Battle`, outside the host-authoritative fight. Nothing in it reaches the campaign except medals and `lessons_done` on that player's profile.
- The host relays **progress events** (scenario started or cleared, medal, paused, explaining, finished, replaying) to every client for the strip, and a **light spectate feed** from each trainee to whoever is watching them: enough to draw the view (units, HP, intents, hand, Tray, cooldowns, the hint card on screen), not the full simulation.
- Emotes and enemy heckle chat lines go back the other way through the same host spectate relay, tagged with the watcher and the enemy's unit id. They are drawn on the trainee's client only and never enter the trainee's `Battle`.
- The host tracks disconnects and input idle time for the Start without button (section 1.4).

## 8. How it fits

```mermaid
flowchart LR
  CS[Class picked] -->|trial not finished| TR[Class Trial: Basics, 3 class scenarios, Proving]
  CS -->|trial finished| W[Watch, heckle or replay]
  TR --> W
  W --> N1[Night 1, together]
  N1 --> N2[Night 2 and on]
```

- Night 1's tides practise the trial's ideas in a real campaign fight, with edge hints only for ideas the profile has not done ([the First Night, section 2](first-night.md#2-onboarding)).
- Dread is taught as something to read and answer (brace with Ward, an Answer, or leaving its 2-hex area), never as a trap: its first appearance is the Night 1 boss's phase break, with a Slow warning.

## 9. Pillar check

| Pillar | How the trials serve it | Risk | Guard |
|---|---|---|---|
| High dopamine | Every trial ends on its class's loudest moment (a Supper on four, a full Valve, a Countersigned redirect); medals and badges to chase; friends cheering or voicing the monsters | Pauses kill momentum | At most 6 per scenario, 6 s apart, one sentence each; skip all with one hold; the Proving has none |
| Skill over spamming | Trials teach timing as a class skill (Spoil timed, Jam timed, Milk after the line shows) and grade it with Silver and Gold | Players learn a script, not a skill | Fixed decks only before the Proving; the Proving uses the real deck and fair dice |
| Readable telegraphs | Pauses freeze every telegraph exactly as it was; dimming, emotes and heckle bubbles never hide one | Heckle bubbles clutter the arena | Bubbles move off telegraphs and intent icons, one per watcher every 2 s, one Mute heckles toggle |
| Co-op 1 to 6 | One parallel block: everyone trains at once and meets on the first map; finished players watch, heckle and replay | A slow or absent player holds up the party | Trials land within 1 minute of each other; the host can start without a disconnected or stalled player |
