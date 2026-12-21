# Onboarding

Fights run in real time, so a player has no time to read card text mid-fight. Bell & Brine teaches each player their hero on **the Road at Dusk**: the hero's own evening walk from work to the meeting spot, through streets where the canal's monsters are already out. Nothing in the world names it as teaching. There is no instructor, no practice yard and no pause to explain; the street teaches, with one short line at the edge of the screen. The scripts are in [the Road at Dusk](road-at-dusk/README.md).

| Layer | What | Players | When |
|---|---|---|---|
| **Out the Door** | The first stretch of the road: the hero's last job at work, then their own street. Teaches what every hero shares with that hero's own simple cards. About 4 min 30 s | 1, on the player's own machine, even inside a party | the first road a profile walks |
| **Across Town** | The rest of the road, to the meeting spot. Teaches only that hero's own dice, Move trick, signature card, trait and one layering play. About 5 minutes | 1, as above | the first time a profile picks that hero |
| The nights | The campaign itself, with edge hints for anything the player has not yet shown they know | 1 to 6 | [the First Night](first-night.md) and on |

- **Every road is in the story.** It is the evening of the night that follows, seen by that hero. The party meets at the end of it.
- **Solo players never wait.** A solo player walks their road and the night starts when they arrive.
- **One learning record.** Each profile stores which ideas it has shown it knows (`lessons_done`, in the local player's unlocks file). A road beat and a night's tide both write to it, so a night shows no edge hint for an idea the road already taught.
- **Current rules.** Roads use the live rules: dice groups roll themselves whenever their cooldown ends, and every die is a d6 with its real faces, Blanks included. Scripted rolls are loaded only where a beat says so.

## 1. Fiction

- **At dusk, at work.** Each hero is finishing the last urgent job of their trade: the Kitchen Witch's night-shift stew, the Lamplighter's evening round, the Lockkeeper's gates against the night tide. Where each hero works and lives is in [the Road at Dusk, section 1](road-at-dusk/README.md#1-heroes-homes-and-streets).
- **Out the door.** The job done, the hero locks up and steps into their own street just as the first things climb out of the gutters.
- **Across town.** The hero walks on through squares, quays and canal lanes towards the meeting spot, fighting what is in the way.
- **The meeting spot.** For the First Night it is the bridge above Lamp Quay, where the party stands together in the last panel of the story intro ([the First Night, 3.1](first-night.md#31-story-intro)). A hero unlocked later walks to the meeting spot of the night the player first brings them.

## 2. Who walks what

The profile (`UnlockState`, in the local unlocks file) stores `out_the_door_done` and the hero who walked it, the roads walked (`roads_done`), every beat done (`road_beats_done`), the Gold lamps lit and the Codex notes seen.

| The profile has | Picking a hero plays |
|---|---|
| walked no road | that hero's whole road: Out the Door, then Across Town |
| walked Out the Door with another hero | Across Town for this hero |
| walked this hero's road | nothing: the player starts at the meeting spot |

- "Walked" means the road's last beat is done on this profile. A road left part-way starts again at the first beat not yet done.
- Six heroes are open when a campaign starts; the Scrap Shepherd, the Underwriter, the Notary of the Deep and the Half-Drowned unlock after Nights 1 to 4 in turn ([campaign roster](../classes/overview.md#campaign-roster)). A hero's road plays the first time a player picks that hero in a campaign, so a later hero's road plays before the night the player first brings them.
- No mode ever has two of the same hero, so each road is walked by one player.
- **Replay.** Play, Roads lists every unlocked hero's road, Out the Door included, with its lamps for Gold. Out the Door is replayed with the hero who walked it. Any beat can be replayed on its own. A replay changes no done flag, but meeting the Gold goal lights that beat's lamp.
- A hero with no Across Town script yet plays no road and starts at the meeting spot.
- Outside a campaign (Standard fight, Endless), picking a hero whose road is not walked offers it once on class select: "Walk the [hero]'s road first? About 5 minutes." (about 9 when Out the Door comes first) with **Walk** and **Not now**.

## 3. Together on the road

### 3.1 Flow

```mermaid
flowchart TD
  L[Lobby: heroes confirmed, host presses Start] --> Q{Anyone with a road to walk?}
  Q -->|no| M[The night begins at the meeting spot]
  Q -->|yes| R[Each player who needs it walks their own road]
  Q -->|yes| W[Everyone else waits at the meeting spot: watch, heckle or replay]
  R -->|arrives| W
  W --> D{Whole party arrived?}
  D -->|yes| G[The party together at the meeting spot]
  D -->|host starts without a stalled or missing player| G
  G --> M
```

- Roads run after the host presses **Start** in a campaign lobby, once every hero is confirmed, before the night's first fight. For the First Night, the story intro plays up to its last panel, the party on the bridge; each walker's road starts there (Skip on the intro still walks the road), and the bridge panel plays when they arrive. A Night whose story intro has no road break plays no road.
- Every player who needs a road walks it at the same time, each alone, on their own machine. A player who has already walked Out the Door starts at Across Town at once, so every player starts their part straight away.
- A player with nothing to walk goes straight to the meeting spot and waits there (section 4).

### 3.2 Telling the party

- **Lobby line.** Once every hero is confirmed, a line under the player list reads: "Everyone walks their own road at dusk. You'll meet at the bridge." (or that night's meeting spot). Each player row shows **Road, about 9 min**, **Across town, about 5 min** or **Known road**.
- **Party strip.** A thin strip along the top edge of every screen during the roads, one chip per player: ring colour and name, hero icon, one pip per beat of the road they are walking (filled when done, pulsing for the current beat), and a state: Walking, Paused, Arrived, Watching *name*, Replaying or Disconnected. It never shows timers, never covers a telegraph, and in the walker's own view collapses to icons while an intent is live within 2 hexes of their hero. Watchers click a chip to watch that player.

### 3.3 Arriving

- A hero who finishes their road walks into the meeting spot. Their chip reads **Arrived**.
- When the last player arrives, every screen shows the party together at the meeting spot for 10 s, then the night begins. The host's story intro holds on the bridge panel with "Waiting for *names* on the road" until every walker has arrived; a walker who leaves the game stops counting.
- **Disconnects and stalls.** The host sees **Start without *name*** on a player's chip when that player has disconnected for 60 s, made no input for 90 s, or been on their road for 14 minutes. Pressing it asks once to confirm, then the night begins. A player left behind keeps their road progress on their profile and joins between fights like any late joiner.
- **Readings.** Input is any card, die, Move, face or pause press on the road. The 14 minutes count from the moment that player's road started. A disconnected player keeps their chip, reading Disconnected; if they join again with the same seat key before the night begins, the chip moves to the new connection and picks up where it was. The 10 s party-together shot plays only when at least one player walked a road. Watchers and walkers sync only progress, chips, emotes, heckles and a twice-a-second picture of the walker's street; each road fight runs only on its walker's machine. A walker who is still on their road is not moved when another player arrives.

## 4. Waiting at the meeting spot

Arrived players are never idle. Voice chat is assumed; the game adds a view, emotes and enemy heckles.

### 4.1 Watching

- **Watch** shows any walking player's road live, exactly as they see it: the street, telegraphs, hand, Tray, cooldowns and the edge lines. It is read-only.
- Switch players with the strip chips or the shoulder buttons. The camera follows the walker's camera; **Free look** (hold right mouse or the right stick) pans away and snaps back on release.
- Several players can watch the same walker. The walker's chip shows an eye and a count, and nothing else changes for them.

### 4.2 Emotes

- A wheel of 8 emotes, 4 cheers and 4 heckles: Bravo, Lovely Answer, Bell's on your side, Clap; and Butterfingers, Yawn, Rotten Tomato, Wrong Way.
- One emote per watcher every 3 s, shown for 3 s as a small icon in the watcher's ring colour at the edge of the walker's screen, never over the play area. Emotes change nothing.

### 4.3 Enemy heckles

- A watcher can select any enemy on the road they are watching to **voice** it, then type chat lines or pick a preset line. Each line shows as that enemy's speech bubble for about 4 s, with a small tag in the watcher's ring colour. Each road script lists preset lines in the canal's voice.
- Each watcher voices one enemy at a time and can send at most one bubble every 2 s. When the voiced enemy dies, the watcher is offered its nearest neighbour.
- Heckles are purely cosmetic. They never change the enemy's behaviour.
- Bubbles never cover a telegraph or an intent icon: a bubble that would overlap one moves to the nearest clear side of its enemy, and shrinks to a small speech icon if no side is clear.
- There is no profanity filter: parties are private groups of friends.
- The walker has one **Mute heckles** toggle (in the pause menu and on the strip), which hides heckle bubbles and heckle emotes for the rest of the road. Cheers still show.

### 4.4 Replaying

An arrived player can replay any beat of their own hero's road while they wait. Their chip reads Replaying, and other arrived players can watch it with the same emotes and heckles.

## 5. Every night opens at dusk

Every later night opens the same way in the fiction: the heroes finish their work and meet at dusk. Before that night's story intro ([Nights 2 to 5](nights-2-5.md)) comes a short dusk vignette, about 20 s, not played: one painted shot per hero in the party, at work or on their way, then the party together at that night's meeting spot. Each shot turns by itself; each player can turn it early with Continue or leave it with Skip. A player whose hero has a road to walk (a newly unlocked hero) walks it instead of their shot, and the vignette waits at the meeting spot as in section 3. Each night's vignette is a data file ([data formats](../data-formats.md#road-at-dusk)): a hero with no painting yet shows a plain card with their name and a default line.

## 6. Pausing

A road is a solo fight on the walker's own machine, so the walker can pause it at any time from the pause menu, even inside a party; pausing stops only their own road. The game never pauses a road by itself. The pause menu shows the current beat's Codex note and the keys.

## 7. Data and telemetry

Each road is a `RoadData` resource in `data/roads/`: one shared Out the Door (`out_the_door.tres`) and one Across Town per hero (`<class_id>.tres`), each a list of `RoadBeatData` beats. Adding a hero's road is a data job: a new file, plus a `RoadKitData` for that hero in Out the Door. Field by field, see [data formats](../data-formats.md#road-at-dusk).

| Field | Meaning |
|---|---|
| `class_id` | the hero, or none for the shared Out the Door, which reads the walker's `RoadKitData` (workplace, street, starter cards, socket faces, per-hero lines) |
| `index`, `title`, `teaches` | order on the road, display name, and the `lessons_done` ids it writes |
| `arena` | an `ArenaData`: the yard, quay, lane or workplace |
| `deck_order`, `keepsakes`, `shuffle` | fixed card order, top first, and the keepsakes in hand; the final fight shuffles |
| `start_hp`, `start_gauge`, `tray`, `ally` | the start state: HP, gauge, Tray faces, and an ally such as the neighbour |
| `rolls` | loaded rolls: dice group, the second it rolls, the faces it shows |
| `waves`, `spots` | monsters by Bell (enemy id and hexes) and the work spots to visit |
| `street_line`, `edge_hint`, `codex_title`, `codex_note` | the beat's edge lines and its Codex sentence ([the Road at Dusk, section 3](road-at-dusk/README.md#3-beat-rules)) |
| `win`, `fail_bell`, `gold` | success goals, Bell limit and Gold goals, each a counter from `RoadRunner.COUNTERS` |
| `bells`, `target_seconds` | the beat's length estimate |

Monsters on a road use their usual intents; no beat scripts an intent.

Telemetry records each first-time player's real length per beat, retries, and time spent waiting at the meeting spot. Targets: Out the Door median about 4 min 30 s, every Across Town median about 5 minutes and within 1 minute of every other, and median party wait under 90 s.

## 8. Technical note

- Each road runs locally on its walker's client as its own `Battle`, outside the host-authoritative fight. Nothing in it reaches the campaign except the profile flags, Gold lamps and `lessons_done`.
- The host relays **progress events** (beat started or done, paused, arrived, replaying) to every client for the strip, and a **light spectate feed** from each walker to whoever is watching them: enough to draw the view (units, HP, intents, hand, Tray, cooldowns, edge lines).
- Emotes and heckle lines go back the other way through the same relay, tagged with the watcher and the enemy's unit id. They are drawn on the walker's client only and never enter the walker's `Battle`.
- The host tracks disconnects and input idle time for the Start without button (section 3.3).

## 9. How it fits

```mermaid
flowchart LR
  CS[Hero picked] -->|no road walked| OD[Out the Door]
  OD --> AT[Across Town]
  CS -->|Out the Door walked| AT
  CS -->|road walked| MS[Meeting spot]
  AT --> MS
  MS --> N[The night, together]
```

- The nights practise the road's ideas in real campaign fights, with edge hints only for ideas the profile has not done ([the First Night, section 2](first-night.md#2-onboarding)).
- Heavy attacks are taught as something to read and answer however the player chooses (an Answer, stepping out, or Ward), never as a trap: the first one is the Night 1 boss's phase break, with a Slow warning.

## 10. Pillar check

| Pillar | How the roads serve it | Risk | Guard |
|---|---|---|---|
| Character-led story | Each road is that hero's evening: their trade, their street, their way to the others | Ten roads feel samey | Each Across Town is built on its own hero's verbs, and each workplace and street is that trade's |
| High dopamine | Every beat ends on a loud moment; friends cheer or voice the monsters | Teaching slows the start | No pause cards: one edge line per beat, rules go to the Codex; a returning player skips straight to their part |
| Skill over spamming | Every beat is built on one now-or-wait choice and Gold grades it | Players learn a script, not a skill | Fixed decks only before each final fight, which uses a shuffled deck and fair dice |
| Readable telegraphs | Edge lines, emotes and heckle bubbles never hide a telegraph | Heckle bubbles clutter the street | Bubbles move off telegraphs, one per watcher every 2 s, one Mute heckles toggle |
| Co-op 1 to 6 | Everyone walks at once and meets at the meeting spot; arrived players watch, heckle and replay | A slow or absent player holds up the party | Across Town parts land within 1 minute of each other; the host can start without a disconnected or stalled player |
