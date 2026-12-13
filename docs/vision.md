# Vision

**Bell & Brine**

## One line

A co-op, top-down hex dungeon crawler where 1 to 6 witch-engineers defend a steampunk canal city from horrors rising out of the water, by rolling dice and playing cards on their own cooldown clocks while the monsters announce exactly what they are about to do.

## Setting

**Lockhaven** is a canal city of brass locks, gas lamps, cheese cellars, breweries and bell towers. Every night something climbs out of the canals: drowned things, singing things, things with too many joints. They attack buildings and whisper to citizens until the citizens join them. The heroes are the city's working witches and engineers: a lamplighter, a lock-keeper, a kitchen witch, a notary who drafts contracts with the deep. They fight with what the city runs on: salt, steam, milk, ink, rust, cheese, gaslight and yeast.

Tone: Magicka's joyful chaos, Slay the Spire's legible card synergies, Blades in the Dark's grimy city of desperate professionals. Funny on the surface, sincere underneath: the horrors are taking real people, and some heroes are already half taken.

## Pillars

1. **Co-op dopamine.** 1 to 6 players over host-IP multiplayer, and solo works as a full game. Every few seconds something satisfying happens: a jackpot roll, a monster buckling under three statuses at once, a monster killed by another monster's attack.
2. **Turns on a clock.** Monsters act on a shared Bell every 5 seconds. Heroes act whenever they like, on their own timers: every dice group has a cooldown, and every card locks its hand slot for its own cooldown. Acting early leaves you with locked slots when the next threat lands; waiting wastes reload time. This trade-off is the heart of the game.
3. **Telegraphs you can exploit.** Monsters show their next attack a full Bell before it lands. Push, rotate, delay or kill them and their attacks hit each other. Each monster fights in a few short routines that players learn, so knowing what comes after the telegraph on screen is an edge. Misjudge it and your own spells hit your friends.
4. **Dice and cards feed each other.** Dice produce faces made only of symbols: Force, Motion, Ward and Spring, Blanks that wait and reroll by themselves, and a few rare symbols that each add one effect to a card. No face ever hurts its owner, and every symbol has a use on its own, so a die is never dead. Cards scale in whole symbol steps, never in sums of numbers. Cards spend faces to grow stronger, and cards bend dice: flip, set, add, hasten. Every link is visible and easy to draw as a graph, yet the combinations stay deep.
5. **Strange, specific heroes.** Ten classes at launch, each with a mechanic no other class has. No generic mage, warrior or rogue. Elements come from the city: Brine, Cheese, Milk, Steam, Ink, Rust, Gaslight, Ferment.
6. **Scale to the table.** Difficulty grows with player count automatically, and the group (or a single player) can also choose a harder or gentler night, in the spirit of Gloomhaven's scenario levels.
7. **Two ways to play.** A campaign of nights with short story intros, and an endless mode, the Long Night, built from dynamically generated waves. Both are fighting only.
8. **Fuses: delayed time combos.** A signature mechanic: cards can set any effect to go off seconds later, whether the player still wants it or not, so the same clock gives rewards (a rescue timed for the next hit, a blast landing on a primed monster, a delayed Fall Back out of danger) and risks (your own blast, a Backfire, an ally who moved).

## Progression

- **Every run starts at the same level.** Heroes grow stronger only within a run: dice bags, card picks and Workshop upgrades. A new night or Long Night starts every hero from their class's starter deck and starter bag, whatever they have unlocked.
- **Permanent unlocks are sidegrades.** Heroes earn Renown across all nights. Renown unlocks only new cards into each class's pool and Codex lore, permanently. An unlocked card brings a new mechanic or move, never more power than the starter card it competes with (core rules section 5.10). Renown never unlocks dice or bags.
- **Bags are won, never kept.** Bags come only from rewards during a run, rolled on the rarity curves ([dice section 8](rules/dice.md#8-bag-generation-and-rarity)), and they are the main way heroes grow stronger. No bag carries over between runs or campaigns.
- **Difficulty is the players' choice.** The party picks its Fathom and may switch on Omens (optional challenges for replaying the campaign, unlocked by clearing its nights) or Easings (unlocked when the party loses a fight). Each player may take a Burden or Boon so that players of different skill can play together. No setting is suggested or forced, none changes rewards, and starting power never depends on progression.
- **A draft each night.** Each night starts from the class's starter deck. After every fight, each hero adds 1 of 3 new cards to their deck, takes a new dice bag (at most 4 per hero, traded freely between fights), or takes Patch Up to heal, and Workshops let them remove or upgrade a card (numbers in core rules section 16). Endless mode drafts the same way after every wave.

## Player fantasy

"I am one of the few people in this city who knows how to fight the things in the water, and I do it with my trade." The lamplighter wins by lighting lamps. The kitchen witch wins by cooking. The notary wins by paperwork. Players should leave a fight telling stories like "I flipped your crack into a star, you bowled the cheese wheel into the brute, and the brute's swipe killed the singer behind it."

## Target feel

- **Rhythm:** a steady tick-tock towards each Bell. Planning happens in the first second after a Bell; execution in the next three.
- **Pressure without panic:** 5 seconds is enough to read two or three telegraphs and act, not enough to read ten. Encounter design keeps the number of live threats near each hero readable.
- **Bursts of joy:** rolls, welds, Answers, Turnabouts and Jackpots each have a loud, distinct sound and on-screen word.
- **Fights last 60 to 120 seconds** (15 to 30 Bells). A night is 4 to 6 fights.

## What the game is NOT

- Not an action game. There is no aiming skill, no dodge-roll, no twitch reflex test beyond acting within a 5-second window.
- Not a puzzle game. No lever puzzles, keys or riddles. Every map is a fight.
- Not a hand-management game. Draws are automatic; in a fight the only card choice is which card in hand to play and when. Deck choices happen between fights.
- Not built on fire, water, earth and air, and not built on fireballs and sword slashes.
- Not a pause-and-plan tactics game. The host can pause at any time, but every number is balanced for play in real time.
- Not grimdark misery. The city is worth saving and the heroes are funny people doing a terrible job.

## Design principles

### For everyone

- **The telegraph is sacred.** Anything that will hurt a hero is shown before it happens, with its hexes, its order and its time left. No hidden damage, ever.
- **Show the graph.** Every rule that links a die face to a card or a card to a die must be drawable as an arrow. If a link needs a paragraph to explain, simplify it.
- **Numbers live in one place.** The rule documents in `docs/rules/` are the source of truth for every number. Code and data files reference them; they do not invent their own.
- **docs/ describes the game as it is now.** No change logs in docs.

### For engineering (Godot 4)

- The host is authoritative. The host rolls all dice from a seeded RNG and runs the simulation at 30 ticks per second; clients send inputs and render.
- Every duration is stored in ticks. Design values are multiples of 0.5 s (15 ticks).
- Cards, dice, statuses and monsters are data resources, not code branches. A new card should need no new script unless it introduces a new verb.
- The simulation must be deterministic and runnable headless, so balance can be tested by bots.
- Hex grid is pointy-top, axial coordinates (q, r), tiles 128 px wide.

### For art

- Pointy-top hexes, 128 px wide. Units read at that size from silhouette alone.
- Each element has a colour **and** a shape icon, so it reads for colour-blind players.
- Telegraphs draw above everything except the UI. Art must leave room for them: no busy textures on floor hexes.
- Monsters look like they came from the canal: wet, barnacled, too many joints. Heroes look like working people with tools.

### For balance

- Use expected values. Every die and dice group has a published expected Force per roll and face chances (see `docs/rules/dice.md` and `docs/balance.md`). Card numbers are set against those.
- A full fight should leave a skilled hero's hand slots locked 85 to 93% of the time. Near 100% means spamming pays too well; under 80% means hoarding pays too well. Hand sizes follow card speed so every class lands near 0.8 to 0.9 plays per second.
- Rare events stay rare: a Jackpot (triple) lands on under 1% of rolls and Doubles on under 20%.
- Friendly fire must be possible on most area cards, and always previewed.
