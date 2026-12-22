# Codex

The Codex is the in-game wiki of **Bell & Brine**. It explains every class, card, die, element, status, enemy and telegraph, plus the city's lore, in the same words and icons the fight uses. Menus and controls are in [menus](menus.md).

## Where it opens

- Title screen, lobby, class select, deck view, bag pool and pause menu: **Codex** button, F1 or Select.
- Any card, die, face, status or enemy: hover or focus it and press F1 or Select (or right-click) to open its entry directly.
- Night summary: each new unlock links to its entry.
- In a fight the Codex opens only while the game is paused. It never pauses the game by itself.

## Generated from content data

The Codex has no hand-written list of entries. At start-up it reads the content Resources under `data/` (classes, cards, dice, dice groups, elements, statuses, enemies, encounters, district maps, arenas, nights) and builds one entry per id. Night 2–5 fight mechanics (Hold, Indemnity, the Mould, Detune, Leviathan Slumber, Tuning Weights, Leviathan Surge) are pages built from those same fields.

- **Rules text and numbers** come from the same fields the simulation uses (damage, cooldown, sockets, range, HP, intent shapes). When data changes, the Codex changes with it.
- **Flavour and lore** come from an optional `codex_text` field and from lore Resources in `data/lore/`.
- **Links** are built from references in the data: a card links to its class, its sockets' elements and statuses; a die links to its faces and the groups that use it.
- A content Resource with no display name is left out of the Codex and logged as a content warning, so gaps show up in development instead of in front of players. One with no icon shows a placeholder icon and is logged the same way.

## Unlocks

Entries are filtered by the player's **local** unlocks (each player's own sightings and opened entries) and by campaign progress, which lives in the campaign save: the campaign being played (a client reads the host's copy), or every saved slot when the Codex is opened from the title screen.

| State | Shown as | Unlocked by |
|---|---|---|
| **Known** | Full entry | Unlocked by campaign progress, or seen in play |
| **Seen** | Name, art and the fight text; lore stays hidden | An enemy met once, a status applied once by anyone in the party |
| **Locked** | A dark silhouette, "???" as the name and an **unlock hint**, such as "Clear Night 3" or "Trigger Salt Crust in a fight" | Nothing yet |

- The six classes open from the start, their decks and keepsakes, the 6 base dice and the 8 elements are always Known. A class that unlocks later is Known with its deck once the campaign wins its Night; until then its hint reads "Joins when Night 1, The Tallow Reach, is won".
- A Night's story can show a hero before they are playable: winning it makes their entry Seen, with name and rules but not playable (Night 1 makes the Half-Drowned Seen; Night 4 makes them Known).
- Bags are not Codex entries; dice types are.
- Enemies, telegraphs and statuses become Seen the first time they appear and Known after the player has fought or triggered them 3 times.
- Lore entries unlock from campaign nights, Long Night wave milestones and enemy kills.
- A district and its arenas are Known once that Night is open (Night 1 from the start; Night N when Night N-1 is cleared). Night 2–5 mechanics are Known once the Night that introduces them is open.
- New entries carry a small **New** badge until opened. A counter on each category shows Known out of total (for example 5 / 8 statuses).

## Layout

- **Left:** category tabs (LB/RB or Tab): Classes, Cards, Dice, Elements and statuses, Enemies, Omens and Easings, Lore.
- **Middle:** a list or grid of entries in the chosen category, with search and filters above it.
- **Right:** the open entry.
- Back returns along the trail of links followed, so a player can read card → element → status → back to card.

### Search and filters

- **Search** matches names, rules text and keywords (for example "push", "Lulled", "[F] 2+", "Hook"). Results come from every category and show their category icon.
- **Filters** depend on the category:
  - Cards: class, category (Arts, Rites, Calls), element, socket type, drawback, keepsake, Known only.
  - Dice: die type, face type, group.
  - Enemies: tier (minion, standard, elite, boss), Canal-born, intent speed (Standard, Slow, Snap), anchor (Aimed, Marked), heavy attack, guard, night, role (Boss, Corrupted citizen, Canal-born, Object, Off-board).
  - Lore: place, night.
- Sort by name, cooldown, class or newest unlock.

## Entries

### Classes

Portrait, role, elements, HP, hand size, keepsakes, dice groups with their face odds, trait, Move (with a short looping clip and its cost) and its class deck. A **How it plays** paragraph and the statuses the class layers best with.

### Cards

The card at full size, its category, cooldown, range and sockets, with each socket's effect spelled out. Below:

- **Statuses:** the status its element applies, with the stack limit, and what it adds to a monster that already carries others.
- **Answers:** whether it can kill, cancel, delay, rotate or move an intent (section 5.3 of the [core rules](../rules/core-rules.md#53-answers)), so the player can see which cards refund half a cooldown.
- **Drawback:** its keyword with the rule, and when it costs nothing (core rules section 5.8).
- The class it belongs to.

### Dice

The die as a 2 × 3 grid of its six face pictures, then average Force per face landed and the odds of Motion, Ward, Spring, its rare symbol and Blank. Each symbol links to its rule and basic use. Groups that use it with their cooldowns. Notes on weld (Doubles and Jackpot) chances for groups with two or more dice.

### Elements and statuses

- One page per element: icon, colour and pattern, its status and duration, and the classes that use it.
- A **statuses page**: the 8 monster statuses side by side, each with its icon, the one thing it does, its stack limit and decay, so a party can plan which to layer. Statuses never interact, so there is no grid of pairs.
- Night 2–5 mechanics sit in this tab: Hold, Indemnity, the Mould, Detune, Leviathan Slumber (including the Choir's song), Tuning Weights and Leviathan Surge. Each page reads its numbers from the same Resources the fight uses.

### Enemies and telegraphs

- Enemy entry: art, tier, HP, Canal-born or not, movement, and each intent it can declare.
- **Routines:** each routine the player has seen at least once, as a strip of small hex diagrams, one per step, with its tell pose, a button that plays its tell sound, and the payoff step marked. A routine not yet seen shows as a locked strip with its number of steps, so players know there is more to learn. The fight text names what the payoff punishes and how to beat it.
- Each intent is drawn on a small hex diagram exactly as the fight shows it: Aimed orange with a tether or Marked violet sigils, the hatch fill or rune sigils, speed (Standard, Slow, Snap), damage, push and order badge.
- **How to answer it:** which verbs work (push, rotate, Lull, kill, step out, Ward up) and how it can hit other monsters.
- **Guards:** Riposte and Barnacle, with their icons and how to break or avoid them.
- A **Telegraphs** page explains the colours, patterns, order numbers, the warning ring and the colour-blind presets, linking to Settings.
- A **Fight lessons** page explains the ideas behind the fight's edge hints (Answers, keeping a card ready, Moves, Turnabouts, friendly fire, guards, fading faces, Recoil); F1 or Select on an edge hint opens it, or the hint's closer entry when there is one ([the First Night, 2.3](../campaign/first-night.md#23-hints)).

### Omens and Easings

One entry per Omen, Easing, Burden and Boon: its kind, how it unlocks and every rule it changes, and for Fathom how much it raises bag rarity odds. Burdens and Boons are always Known; an Omen or Easing is Known once the campaign has unlocked it, and Locked with its unlock hint ("Clear Night 2", "Fail a Night") until then.

### Lore

Short entries, at most about 150 words each, about Lockhaven, its districts, guilds and the things in the water. Each class has three lore entries, unlocked by clearing Nights with that class in the party. Enemies have one each.

Each campaign district and each of its arenas is a Lore entry: the district note, the fixed route, and each arena's objective, building and ground. Night 2–5 districts are the Brewery Wharves, the Chancery Cut, the Foundry Locks and the Constant.

## Accessibility

- Text follows the game's text size and dyslexia-friendly font settings.
- Every element, telegraph and face uses its icon and pattern as well as its colour, and the telegraph diagrams use the player's colour-blind preset.
- Clips can be paused and are muted unless sound effects are on. Reduced motion shows a still frame.
- The Codex is fully usable with keyboard or controller: focus starts in the list, Right moves into the entry, links are focusable in reading order.
