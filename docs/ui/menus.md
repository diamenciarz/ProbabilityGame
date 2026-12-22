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
  C --> BP[Bag pool]
  BP --> D[Deck view]
  D --> F[Fight]
  C -->|Standard fight| F
  F --> FR[Fight result]
  FR -->|won, more fights| D
  FR -->|lost: Retry| D
  FR -->|Night cleared, or lost and Continue| N[Night summary]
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
- Button prompts follow the last device used. They sit on one line along the bottom edge of every menu; the fight and the pause menu hide them, because the fight's table sits there.

## Page layout

Every menu screen except the title screen shares one layout, built by containers so it fits any window from 1280×720 up with nothing clipped or overlapping:

- **Header:** a **Back** button on the left (screens that cannot go back, such as the night summary and the fight result, have none), then the breadcrumbs over the screen title. The breadcrumbs are the titles of the screens that led here, from Title, joined by "›" (for example "Title › Play" above Roads). A long title or trail is cut with an ellipsis rather than pushing the page wider.
- A rule under the header, then the **content**, which fills the rest of the page. Long lists scroll inside the content.
- **Footer:** the screen's own actions (Start, Confirm, Codex, Continue), right-aligned, clear of the prompts line.
- Wide screens split into columns that share the width: Codex (categories, list, entry), Class select (class tiles that wrap, then the class panel), Lobby (players and chat, then difficulty).
- Focus never starts on Back, so Enter on a fresh screen does what the screen is for. Esc, B or the Back button all go back.
- The pause menu is a panel over the fight with the same header (Back resumes, for the host), breadcrumbs ending at Fight.

## Title screen

- Game title **Bell & Brine**, a slow canal scene behind it. No Bell tolls here; the Bell is heard only in fights.
- The menu music (`menu.ogg`) loops on every menu screen and crossfades into the combat music when a fight starts ([art guide section 37](../art-audio-guide.md#37-menu-and-combat-music-recorded-bell-and-dice)).
- **Play**, **Codex**, **Settings**, **Credits**, **Quit**.
- Corner: build version, a quiet "Update … available" line when a newer Windows release is waiting, and a note if a newer save format needs converting. The update check never blocks the title screen.

## Play

The modes are in four panels, two by two:

| Group | Option | What it does |
|---|---|---|
| Campaign | **Campaign** | Pick a save slot (3, one campaign each), then any unlocked night on the city map, to play it for the first time or replay it; a replay never loses progress. Night 1 (the Tallow Reach) goes to the lobby and class select, then the story intro ([story pages](#story-pages)), with the Road at Dusk walked in parallel before its last panel by anyone who has not walked their hero's road, then the Night's chart. The Night's fights come in their story order, each one fight of its tides. The deck view names the fight and its objective and lists every tide's lesson unless hints are Off or the party chose Skip lessons. There is no pick between fights. The outro follows the boss, then the night summary awards the Night's bags. A lost fight opens the retry screen, where Retry starts the Night again from its first fight and Continue ends it at the night summary. Nights without a night resource still open a short story intro and then the lobby. Night 1 is described in [the First Night](../campaign/first-night.md). |
| Campaign | **Standard fight** | One solo fight against the standard encounter: class select, then the fight, then the result screen and back to the title. |
| Endless | **Endless** | The Long Night: generated waves until the party falls. Shows best wave reached. The party plays from one campaign's bag pool: pick the save slot (a slot opens the mode once it has cleared Night 1), choose Fathom 0 to 8 in the lobby, take bags on the bag pool screen, then fight wave by wave. After each wave a preview shows the next district and threat; after each Bell wave a Rest heals the party and opens the bag pool. Host and Join by IP start the same run for 1 to 6 players. |
| Roads | **Roads** | The Road at Dusk for every unlocked hero, Out the Door included, with a lamp for each Gold; any beat can be replayed ([onboarding](../campaign/onboarding.md#2-who-walks-what)). |
| Multiplayer | **Host** | Opens a lobby on this machine and shows its IP and port. The lobby lists players, class and ready on plaques with the lobby art. Start sends the setup to every player. |
| Multiplayer | **Join by IP** | Field for IP and port, a Join button and the last 5 addresses used. A bad address stays on this screen. A refused connection, a full lobby or a host that never answers explains why and returns to Play. |

Standard fight, Campaign and Endless stay offline. Campaign still opens the local lobby.

## Lobby

- **Player list** (1 to 6): name, chosen class, ping, ready state. The host can kick.
- **Ready up:** each player toggles Ready. The host's Start unlocks when everyone is ready.
- **Difficulty (host sets, all see):**
  - **Fathom** 0 to 8, with what each level adds. The game does not suggest a level: difficulty is the party's choice.
  - **Omens** (harder, campaign only) and **Easings** (gentler) as toggles, each showing the rules it changes. Only those the campaign has unlocked are listed: Omens unlock as campaign nights are cleared, Easings after a failed Night ([core rules 12](../rules/core-rules.md#12-player-chosen-difficulty)). The only reward a setting touches is bag rarity: each Fathom level raises the odds of the bags this Night awards, and the lobby shows by how much ([dice 8.1](../rules/dice.md#81-score-and-drift)).
- **Scaling preview:** player count, threat multiplier, elite count and Wellsprings for this party size (core rules section 11).
- **Game speed (each player votes):** a step picker from 100% down to 20%, defaulting to the player's last vote; every vote is shown, and the fight starts at the median vote rounded towards slower. Parties of 5 or 6 see a hint suggesting 85% ([game speed](../design/game-speed.md)).
- **Personal (each player sets their own):** one Burden or Boon, shown to everyone, so players of different skill can play together.
- **Drop-in** (Campaign): a player can join the lobby of any unlocked Night, or join between two fights of a Night in progress; they pick any open class, take bags from the pool and arrive at full HP. Nobody has progress to catch up on.
- **Chat** and a "Pause request" toggle (lets clients ask the host to pause).
- **Status line:** under the player list, the lobby says when a player joins or leaves, and shows the held-join notice when someone connects during a fight.
- **Road line** (Campaign): once every hero is confirmed, a line under the player list reads "Everyone walks their own road at dusk. You'll meet at the bridge." (or that night's meeting spot). Each row shows **Road, about 9 min**, **Across town, about 5 min** or **Known road**. On Start, players with a road to walk walk it in parallel ([onboarding](../campaign/onboarding.md#3-together-on-the-road)).
- **Skip lessons** (Campaign, Night 1 only): shown to everyone when every player's profile has cleared Night 1 (each profile keeps its own record of the Nights it has won); only the host can set it. It plays the night with each tide's standard mix and no lesson hints ([the First Night 3.3](../campaign/first-night.md#33-fights-and-tides)), retries included. A player who has not cleared Night 1 joining the lobby hides it and turns it off.

## Class select

- Ten class tiles. Six are open from the start; each other class shows a silhouette and the night that unlocks it ([campaign roster](../classes/overview.md#campaign-roster)). A class the story has shown (Codex: Seen) keeps its name but cannot be confirmed.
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
- **Timed pages.** A page with its own time (the First Night intro, [first-night.md](../campaign/first-night.md#31-story-intro) 3.1) also turns by itself when its time ends, with a slow pan or zoom while it shows; votes still turn it early.
- Back does nothing on the first page. Captions are always subtitled.

## Deck view

Opened before each fight and from the pause menu (read only during a fight). The deck itself is the class's fixed deck and cannot be changed.

- Hand size and keepsakes at the top.
- Deck list grouped by category (Arts, Rites, Calls) with count, cooldown and a damage-per-second-of-cooldown figure.
- Satchel: each bag under its name, with its rarity class in small caps beneath it, its tag (the class's metal and rivets), its cooldown in seconds, and its dice as 2 × 3 face grids in its colour and pattern; the card cooldown slowdown from extra bags and the bag count out of 4 show at the top ([dice](../rules/dice.md#42-how-many-bags)). **Rename** and **Restyle** on each bag open the naming prompt again. **Give** (co-op, between fights) offers the bag to another player, who accepts or declines on their screen; the bag keeps its name, look, class and wear.
- Each card links to its Codex entry and to the entries of the statuses it applies.

## Bag pool (before each Night)

- The campaign's shared pool of bags, in tabs by rarity class (Hedge to Eldritch), plus the starter bag, which never runs out ([dice 8.7](../rules/dice.md#87-the-bag-pool)).
- Each hero takes up to 4 bags. A bag one hero has taken is greyed for the others, with that player's name. The card cooldown slowdown from extra bags shows as bags are added ([dice 4.2](../rules/dice.md#42-how-many-bags)).
- Each bag shows its name, rarity class, cooldown and its dice as 2 × 3 face grids.
- **Bag reveal.** A newly awarded bag arrives closed, tag face down, in the night summary. The tag flips over (about 0.6 s) and a rivet stamps in with a rising chime for each rivet, so a six-rivet tag takes a beat longer than a one-rivet one; Gilded adds a short brass flourish, Aetherbound a soft bell toll and the tag's glow, and Eldritch dims the screen edges for a moment under a deep underwater bell. Then the drawstring loosens and the dice grids slide out. Any key or click skips to the end. With reduced motion the tag shows face up and only the chimes play.
- Between fights of a Night, Give in the Satchel moves bags between heroes; the pool itself opens again only before the next Night (and at Long Night Rests).

## Naming a bag

Opened when a Night's new bags arrive in the pool (the host, or each player for the bag awarded to their hero, names them), and whenever a hero takes an unnamed bag. It can be reopened from the Satchel.

- **Name field** at the top, with the cursor in it, filled with a generated name (two words from the bag's look and its best symbol, such as "Mustard Springs"). Enter keeps it. Names are up to 24 characters. The bag's tag, in its class's metal with its rivets and class name, hangs beside the field; the class is not part of the name and cannot be changed.
- **Look**, under the name: a row of the 8 colours and a row of the 8 patterns, with the bag drawn in the chosen pair. It starts on the first look whose colour and pattern both differ from every other dice group the hero carries ([art guide 24.1](../art-audio-guide.md#241-colours-and-patterns)); a pair the hero already uses is marked.
- **Dice**, below: every die in the bag as a 2 × 3 grid of its face pictures, in face order, drawn in the bag's look, so the player sees what they are naming. Hovering a face shows its symbols and their rules.
- **Done** (or Enter) saves; Esc keeps the generated name and look.
- The name is then shown wherever the bag appears: the Satchel, the bag pool, the lobby loadout, the Codex and, in a fight, on the bag's tag ([HUD](hud.md#dice-bags-and-playing-a-card)).

## Night summary

- Fights won, objectives met (buildings saved, citizens brought home), the best moment of each won fight ([the First Night, 1.9](../campaign/first-night.md#19-kills-and-the-room-clear-payoff)), and on a cleared Night the bags awarded into the pool, each shown with the bag reveal (see Bag pool), then the next Night and the unlocks gained: a class the Night opens ("Scrap Shepherd joins the defence") and a Codex entry it makes Seen.
- **Retry screen.** A lost campaign fight fails the Night. The result screen shows how many of the Night's fights the party won and offers **Retry**, which starts the Night again from its first fight at full HP, and Continue, which ends it at the night summary. The first failure unlocks the Easings, and from then on the screen offers Steady Clock and Gentle Fire as toggles for the retry (host only); the lobby lists every Easing from then on.
- Party stats: damage, Answers, Turnabouts, Jackpots.

## Pause menu

Only the host can pause; everyone sees the menu banner "Paused by <host name>" (core rules 2.1).

- **Host:** Resume (with a 1 s countdown), Game speed, Deck view, Codex, Settings, Leave to lobby, Quit to title.
- **Clients:** Game speed, Deck view, Codex, Settings, Leave game. Clients can read telegraphs, cards and Trays behind the menu.
- **On the road:** the walker can always pause their own road, even in a party. The banner reads "Paused", with the beat's Codex note and the keys, Resume and Quit to title ("Beats you finished stay done.").
- **Game speed:** solo, picking a step changes the speed at once. In multiplayer it calls a vote for that step instead (one call per player per 60 s; passes on more than half of all players; applies at the next Bell).

## Settings

| Tab | Contents |
|---|---|
| **Audio** | Master, music, effects, voice, UI; Bell volume on its own slider; tick-tock warning on or off. |
| **Video** | Window mode, resolution, frame cap, V-sync, UI scale (75 to 150%), screen shake (0 to 100%), flash reduction. |
| **Controls** | Rebind every action for keyboard and controller. Dice groups roll themselves; while a card is selected, Space adds a face from the class group (`dice_class`) and Q, W, E and R from bags 1 to 4 in belt order (`dice_bag_1` to `dice_bag_4`): the group's best-fitting face goes into the card's first open socket that reads it. With no card selected those keys do nothing but say the dice roll themselves. Hand slots use the number keys 1 to 9: a card that needs aiming is selected by its key and fired by picking its target on the board, a card that needs no aim plays at once (and takes no hand-socketed faces), and pressing the selected card's key again cancels. Esc or right-click cancels the current aim and sends every socketed face back to the Tray. A key for a card or group that cannot take a face (the group has none in the Tray, every socket is full, no socket reads the face) shows a hint and changes nothing. Binding a key another action already uses (in menus, or at the fight table) shows a warning; WASD move focus in menus only. Aim assist for hex targeting; hold-to-confirm for friendly-fire plays. Pan at the screen edge is on by default (`controls/edge_pan` in `user://settings.cfg`). The fight table is in [the table HUD](../design/ui-table.md). |
| **Accessibility** | **Telegraph colours:** presets for deuteranopia, protanopia and tritanopia plus a custom picker for aimed and marked intents; telegraph patterns (hatch fill and tether for aimed, rune sigils for marked, as in the [art and audio guide](../art-audio-guide.md#42-telegraph-and-danger-colours)) are always on; element icons on every status; text size; dyslexia-friendly font; high-contrast HUD; a link to **Steady Clock** (80% speed), which is an Easing the host sets in the lobby once Easings are unlocked; subtitles for story intros; reduced motion. |
| **Gameplay** | Show Answer, drawback and skid-path previews, damage numbers, ally-hit warnings; Hints: All, New only or Off. Skid-path previews (on by default) draw each live monster telegraph's push or skid, and the card under the pointer: the hexes, the landing, a bump, or a canal landing. |
| **Network** | Default port, player name. |
| **Updates** | This build's version, check for updates on start on or off, a **Check for updates** button and its result, release notes when a newer build exists, and **Install update and restart** on Windows. Offline, timeout and GitHub errors show a short status and never lock the menu. See [versioning](../versioning.md). |

## Credits

Scrolling list by role, with a skip prompt. Same font and frame as the title screen. It lists the music, Bell and dice credits from the [art and audio guide's credits table](../art-audio-guide.md#37-menu-and-combat-music-recorded-bell-and-dice) with their licences, and the fonts; `tests/unit/test_credits.gd` fails when a row of that table is missing from the screen.
