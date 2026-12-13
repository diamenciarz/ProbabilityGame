# Menus and screen flow

Every screen outside a fight. The fight HUD is in [hud](hud.md). Card layout is in the [art and audio guide](../art-audio-guide.md). Rules referenced here are in [core rules](../rules/core-rules.md).

## Flow

```mermaid
flowchart LR
  T[Title] --> P[Play]
  T --> S[Settings]
  T --> CR[Credits]
  T --> CX[Codex]
  P --> L[Lobby]
  P -->|Standard fight| C
  L --> C[Class select]
  C --> D[Deck view]
  D --> F[Fight]
  C -->|Standard fight| F
  R[Reward pick] --> W{Workshop due?}
  W -->|after fights 2 and 4| WS[Workshop]
  W -->|no| D
  WS --> D
  F --> FR[Fight result]
  FR -->|won| R
  FR -->|lost| N[Night summary]
  FR -->|Standard fight| T
  N --> L
  F --> PM[Pause menu]
  PM --> S
  PM --> CX
```

## Navigation

- Every screen works with mouse, keyboard and controller. One element always has visible focus (brass frame plus a glow, never colour alone).
- **Keyboard:** arrows or WASD move focus, Enter or Space confirms, Esc goes back, Tab and Shift+Tab switch tabs, F1 opens the Codex.
- **Controller:** left stick or D-pad moves focus, A/Cross confirms, B/Circle goes back, LB/RB switch tabs, Start opens the pause menu, Select opens the Codex.
- Back always returns to the previous screen and never discards a choice without a confirm.
- Button prompts follow the last device used.

## Title screen

- Game title **Bell & Brine**, a slow canal scene behind it, the Bell tolling every 5 s.
- **Play**, **Codex**, **Settings**, **Credits**, **Quit**.
- Corner: build version, and a note if a newer save format needs converting.

## Play

| Option | What it does |
|---|---|
| **Standard fight** | One solo fight against the standard encounter: class select, then the fight, then the result screen and back to the title. |
| **Campaign** | Pick a save slot (3), then a night on the city map. Night 1 (the Tallow Reach) goes to the lobby and class select, then the story intro ([story pages](#story-pages)), with the Road at Dusk walked in parallel before its last panel by anyone who has not walked their hero's road, then the district map. Each map node is one fight of that node's tides. The deck view names the node and lists every tide's lesson unless hints are Off. A reward follows each cleared fight, and the Chandlery workshop is the stop after fight 2. The outro follows the boss. Nights without a night resource still open a short story intro and then the lobby. Night 1 is described in [the First Night](../campaign/first-night.md). |
| **Roads** | The Road at Dusk for every unlocked hero, Out the Door included, with a lamp for each Gold; any beat can be replayed ([onboarding](../campaign/onboarding.md#2-who-walks-what)). |
| **Endless** | The Long Night: generated waves until the party falls. Shows best wave reached. |
| **Host** | Opens a lobby on this machine and shows its IP and port. The lobby lists players, class and ready on plaques with the lobby art. Start sends the setup to every player. |
| **Join by IP** | Field for IP and port, a Join button and the last 5 addresses used. A refused connection or a timeout explains why and returns to Play. |

Standard fight, Campaign and Endless stay offline. Campaign still opens the local lobby.

## Lobby

- **Player list** (1 to 6): name, chosen class, ping, ready state. The host can kick.
- **Ready up:** each player toggles Ready. The host's Start unlocks when everyone is ready.
- **Difficulty (host sets, all see):**
  - **Fathom** 0 to 8, with what each level adds. The game does not suggest a level: difficulty is the party's choice.
  - **Omens** (harder, campaign only) and **Easings** (gentler) as toggles, each showing the rules it changes. Only those the profile has unlocked are listed: Omens unlock as campaign nights are cleared, Easings after a lost fight ([core rules 12](../rules/core-rules.md#12-player-chosen-difficulty)). No setting changes rewards.
- **Scaling preview:** player count, threat multiplier, elite count and Wellsprings for this party size (core rules section 11).
- **Personal (each player sets their own):** one Burden or Boon, shown to everyone, so players of different skill can play together.
- **Chat** and a "Pause request" toggle (lets clients ask the host to pause).
- **Road line** (Campaign): once every hero is confirmed, a line under the player list reads "Everyone walks their own road at dusk. You'll meet at the bridge." (or that night's meeting spot). Each row shows **Road, about 9 min**, **Across town, about 5 min** or **Known road**. On Start, players with a road to walk walk it in parallel ([onboarding](../campaign/onboarding.md#3-together-on-the-road)).
- **Skip lessons** (Campaign, Night 1 only): shown when every player's profile has cleared Night 1; plays the night with standard tide mixes and no lesson hints.

## Class select

- Ten class tiles. Locked classes show a silhouette and the night that unlocks them ([campaign roster](../classes/overview.md#campaign-roster)).
- Selected class panel: name, one-line fantasy, role, elements, HP, hand size, keepsakes, dice groups with their faces, trait, signature cards.
- Each class can be picked by one player only, in every mode (Campaign, Standard fight and the Long Night): a taken tile is greyed and shows that player's name.
- Each tile shows a lit lamp when this profile has walked that hero's road.
- Outside a campaign, the first time a profile picks a hero whose road it has not walked, a banner offers it with **Walk** and **Not now**. In a campaign the road is walked before the night instead.
- **Confirm** locks the class for this night.

## Story pages

A night's story intro and outro are painted pages with captions, one page at a time. The party turns them together by vote.

- **Votes.** Each player votes **Next**, **Back** or **Skip** with the three buttons under the page (or their keys). The party list beside the page shows each player's current vote next to their name. A player can change their vote at any time; a vote clears when the page turns.
- **An action happens as soon as every player has voted for it.** Next turns to the next page, Back to the previous one, and Skip ends the story and goes to the map or the night summary.
- **Next countdown.** When every player but one has voted Next, a 5 s countdown ring appears on the Next button, and the page turns when it ends, so the last player keeps those seconds to finish reading. If anyone changes their vote away from Next, the countdown cancels. Back and Skip have no countdown: they need every player.
- **Solo**, Next, Back and Skip act at once.
- Back does nothing on the first page. Captions are always subtitled.

## Deck view

Opened before each fight, after rewards, and from the pause menu (read only during a fight).

- Hand size and keepsakes at the top.
- Deck list grouped by category (Arts, Rites, Calls) with count, cooldown and a damage-per-second-of-cooldown figure.
- Deck size against the limits (8 to 20).
- Satchel: each bag under its name, with its rarity class in small caps beneath it, its tag (the class's metal and rivets), its cooldown in seconds, and its dice as 2 × 3 face grids in its colour and pattern; the card cooldown slowdown from extra bags and the bag count out of 4 show at the top ([dice](../rules/dice.md#42-how-many-bags)). **Rename** and **Restyle** on each bag open the naming prompt again. **Give** (co-op, between fights) offers the bag to another player, who accepts or declines on their screen; the bag keeps its name, look, class and wear.
- Each card links to its Codex entry and to the entries of the statuses it applies.

## Reward pick (after each fight)

- Three card offers, each showing category, cooldown and the change it makes to the deck's average cooldown. A card that applies a status no one in the party applies yet gets a **New status** tag naming it, since layering different statuses on one monster is the payoff ([core rules 13](../rules/core-rules.md#13-co-op-bonuses)).
- **Or** one of two bags: a new bag of 1 to 3 dice generated from a hidden score ([dice section 8](../rules/dice.md#8-bag-generation-and-rarity)). Each shows its class, its cooldown and its dice as 2 × 3 face grids. Taking a new bag opens the naming prompt. A hero who already holds 4 bags must then drop one or Give one to another player before Continue ([dice 4.2](../rules/dice.md#42-how-many-bags)).
- **Bag reveal.** A bag offer arrives closed, tag face down. The tag flips over (about 0.6 s) and a rivet stamps in with a rising chime for each rivet, so a six-rivet tag takes a beat longer than a one-rivet one; Gilded adds a short brass flourish, Aetherbound a soft bell toll and the tag's glow, and Eldritch dims the screen edges for a moment under a deep underwater bell. Then the drawstring loosens and the dice grids slide out. Any key or click skips to the end. With reduced motion the tag shows face up and only the chimes play.
- **Patch Up** takes no card: every hero heals 40% of max HP, rounded up and capped. HP carries between fights, so this is the way to trade a reward for health.
- **Skip** is always available.
- In Night 1 the kinds open one fight at a time: cards after fight 1, bags from fight 2 ([the First Night](../campaign/first-night.md#36-rewards-between-fights)).
- In co-op, each player picks on their own screen; a strip shows who has finished.

## Naming a bag

Opened whenever a bag joins a hero's loadout: a new bag from a reward, the starter bag on a new profile, or a bag received from another player. It can be reopened from the Satchel.

- **Name field** at the top, with the cursor in it, filled with a generated name (two words from the bag's look and its best symbol, such as "Mustard Springs"). Enter keeps it. Names are up to 24 characters. The bag's tag, in its class's metal with its rivets and class name, hangs beside the field; the class is not part of the name and cannot be changed.
- **Look**, under the name: a row of the 8 colours and a row of the 8 patterns, with the bag drawn in the chosen pair. It starts on the first look whose colour and pattern both differ from every other dice group the hero carries ([art guide 24.1](../art-audio-guide.md#241-colours-and-patterns)); a pair the hero already uses is marked.
- **Dice**, below: every die in the bag as a 2 × 3 grid of its face pictures, in face order, drawn in the bag's look, so the player sees what they are naming. Hovering a face shows its symbols and their rules.
- **Done** (or Enter) saves; Esc keeps the generated name and look.
- The name is then shown wherever the bag appears: the Satchel, rewards, the lobby loadout, the Codex's run log and, in a fight, on the bag's tag ([HUD](hud.md#dice-bags-and-playing-a-card)).

## Workshop (after fights 2 and 4)

- Choose **Remove** one card or **Upgrade** one card.
- Upgrade shows before and after side by side.
- Remove is blocked at the minimum deck size, with the reason shown.

## Night summary

- Fights won, objectives met (buildings saved, citizens brought home), Renown earned, unlocks gained (sidegrade cards and lore, with Codex links).
- Party stats: damage, Answers, Turnabouts, Jackpots.

## Pause menu

Only the host can pause; everyone sees the menu banner "Paused by <host name>" (core rules 2.1).

- **Host:** Resume (with a 1 s countdown), Deck view, Codex, Settings, Leave to lobby, Quit to title.
- **Clients:** Deck view, Codex, Settings, Leave game. Clients can read telegraphs, cards and Trays behind the menu.

## Settings

| Tab | Contents |
|---|---|
| **Audio** | Master, music, effects, voice, UI; Bell volume on its own slider; tick-tock warning on or off. |
| **Video** | Window mode, resolution, frame cap, V-sync, UI scale (75 to 150%), screen shake (0 to 100%), flash reduction. |
| **Controls** | Rebind every action for keyboard and controller. Dice groups roll themselves; while a card is selected, Space adds a face from the class group (`dice_class`) and Q, W, E and R from bags 1 to 4 in belt order (`dice_bag_1` to `dice_bag_4`). Hand slots use the number keys 1 to 9: press once to select, again to fire; Esc cancels. Aim assist for hex targeting; hold-to-confirm for friendly-fire plays. Pan at the screen edge is on by default (`controls/edge_pan` in `user://settings.cfg`). The fight table is in [the table HUD](../design/ui-table.md). |
| **Accessibility** | **Telegraph colours:** presets for deuteranopia, protanopia and tritanopia plus a custom picker for aimed and marked intents; telegraph patterns (hatch fill and tether for aimed, rune sigils for marked, as in the [art and audio guide](../art-audio-guide.md#42-telegraph-and-danger-colours)) are always on; element icons on every status; text size; dyslexia-friendly font; high-contrast HUD; a link to **Steady Clock** (80% speed), which is an Easing the host sets in the lobby once Easings are unlocked; subtitles for story intros; reduced motion. |
| **Gameplay** | Show Answer, drawback and skid-path previews, damage numbers, ally-hit warnings; Hints: All, New only or Off. Skid-path previews (on by default) draw each live monster telegraph's push or skid, and the card under the pointer: the hexes, the landing, a bump, or a canal landing. |
| **Network** | Default port, player name. |
| **Updates** | This build's version, check for updates on start on or off, a **Check for updates** button and its result. See [versioning](../versioning.md). |

## Credits

Scrolling list by role, with a skip prompt. Same font and frame as the title screen.
