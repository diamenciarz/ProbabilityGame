# Vision

**Bell & Brine**

## One line

A co-op, top-down hex story campaign where 1 to 6 witch-engineers defend a steampunk canal city from horrors rising out of the water, by rolling dice and playing cards on their own cooldown clocks while the monsters announce exactly what they are about to do.

## Setting

**Lockhaven** is a canal city of brass locks, gas lamps, cheese cellars, breweries and bell towers. Every night something climbs out of the canals: drowned things, singing things, things with too many joints. They attack buildings and whisper to citizens until the citizens join them. The heroes are the city's working witches and engineers: a lamplighter, a lock-keeper, a kitchen witch, a notary who drafts contracts with the deep. They fight with what the city runs on: salt, steam, milk, ink, rust, cheese, gaslight and yeast.

Tone: Magicka's joyful chaos, Slay the Spire's legible card synergies, Blades in the Dark's grimy city of desperate professionals. Funny on the surface, sincere underneath: the horrors are taking real people, and some heroes are already half taken.

## Pillars

1. **Co-op dopamine.** 1 to 6 players over host-IP multiplayer, and solo works as a full game. Every few seconds something satisfying happens: a jackpot roll, a monster buckling under three statuses at once, a monster killed by another monster's attack.
2. **Turns on a clock.** Monsters act on a shared Bell every 5 seconds. Heroes act whenever they like, on their own timers: every dice group has a cooldown, and every card locks its hand slot for its own cooldown. Acting early leaves you with locked slots when the next threat lands; waiting wastes reload time. This trade-off is the heart of the game.
3. **Telegraphs you can exploit.** Monsters show their next attack a full Bell before it lands. Push, rotate, delay or kill them and their attacks hit each other. Each monster fights in a few short routines that players learn, so knowing what comes after the telegraph on screen is an edge. Misjudge it and your own spells hit your friends.
4. **Dice and cards feed each other.** Dice produce faces made only of symbols: Force, Motion, Ward and Spring, Blanks that count as used until the next roll, and a few rare symbols that each add one effect to a card. No face ever hurts its owner, and every symbol has a use on its own, so a die is never dead. Cards scale in whole symbol steps, never in sums of numbers. Cards spend faces to grow stronger, and cards bend dice: flip, set, add, hasten. Every link is visible and easy to draw as a graph, yet the combinations stay deep.
5. **Strange, specific heroes.** Ten classes at launch, each with a mechanic no other class has. No generic mage, warrior or rogue. Elements come from the city: Brine, Cheese, Milk, Steam, Ink, Rust, Gaslight, Ferment.
6. **Scale to the table.** Difficulty grows with player count automatically, and the group (or a single player) can also choose a harder or gentler night, in the spirit of Gloomhaven's scenario levels.
7. **Two ways to play.** A replayable story campaign of nights, and an endless mode, the Long Night, built from dynamically generated waves. Both are fighting only.
8. **Fuses: delayed time combos.** A signature mechanic: cards can set any effect to go off seconds later, whether the player still wants it or not, so the same clock gives rewards (a rescue timed for the next hit, a blast landing on a Winded monster, a delayed Fall Back out of danger) and risks (your own blast, a Backfire, an ally who moved).

## Progression

The game is a **replayable story campaign**, not a roguelike.

- **A saved campaign.** Each save holds one campaign: which Nights are cleared and the team's shared **bag pool**. Clearing a Night unlocks the next. Any unlocked Night can be replayed at any time, at any difficulty, without losing progress. Failing a Night only restarts that Night.
- **Nights are fixed stories.** Each Night is a set sequence of fights, each with its own objective (core rules 10.1), and brings new mechanics. There are no map branches or route choices. HP carries between a Night's fights, with 30% healed after each win.
- **Decks never change.** Each class has its own dedicated deck; there is no card drafting, upgrading or removal, and no card is shared between classes. New cards will be unlocked per class later (core rules 5.10).
- **Dice bags are the only progression.** Clearing a Night, first time or replay, awards bags into the team's pool, saved with the campaign and split by rarity. Higher difficulty gives better rarity odds, so a party stuck on a Night can replay an earlier one harder to get stronger. Before a Night each hero takes up to 4 bags from the pool; each bag beyond the first slows that hero's card cooldowns by 10% ([dice](rules/dice.md#87-the-bag-pool)).
- **Drop in at any Night.** Players can join a campaign at any Night, at any point, with any squad: there is no per-run hero progress to lose or catch up on.
- **Enemies change only with difficulty.** Enemy stats depend on the difficulty settings, never on how far the campaign has got. The default difficulty is meant to feel right; players tune the rest.
- **Difficulty is the players' choice.** The party picks its Fathom and may switch on Omens (optional challenges for replaying the campaign, unlocked by clearing its nights) or Easings (unlocked when the party fails a Night). Each player may take a Burden or Boon so that players of different skill can play together. No setting is suggested or forced.
- **Endless mode** (the Long Night) draws bags from the same pool, with a boss and a Rest every 5 waves.

## Player fantasy

"I am one of the few people in this city who knows how to fight the things in the water, and I do it with my trade." The lamplighter wins by lighting lamps. The kitchen witch wins by cooking. The notary wins by paperwork. Players should leave a fight telling stories like "I gifted you my big Force face, you bowled the cheese wheel into the brute, and the brute's swipe killed the singer behind it."

## Target feel

- **Rhythm:** a steady tick-tock towards each Bell. Planning happens in the first second after a Bell; execution in the next four.
- **Pressure without panic:** every duration is set from how fast people read and decide ([timing model](design/timing.md)), so a practised player is busy but never behind. No hero faces more than 2 new telegraphs per Bell or 3 live at once, and game speed (down to 20%) gives anyone more time without changing a single decision ([game speed](design/game-speed.md)).
- **Bursts of joy:** rolls, welds, Answers, Turnabouts and Jackpots each have a loud, distinct sound and on-screen word.
- **Fights last 60 to 120 seconds** (15 to 30 Bells). A night is 4 to 6 fights.

## What the game is NOT

- Not an action game. There is no aiming skill, no dodge-roll, no twitch reflex test beyond acting within a 5-second window.
- Not a puzzle game. No lever puzzles, keys or riddles. Every map is a fight.
- Not a hand-management game. Draws are automatic; in a fight the only card choice is which card in hand to play and when. Decks are fixed; between Nights the choice is which bags to take.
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
- A full fight should leave a skilled hero's hand slots locked 85 to 93% of the time. Near 100% means spamming pays too well; under 80% means hoarding pays too well. Hand sizes follow card speed so that firing on ready gives 1.2 to 1.5 times what a practised person can play (about 0.35 cards per second): waiting is a choice, not forced (timing model section 4.4).
- Rare events stay rare: a Jackpot (triple) lands on under 1% of rolls and Doubles on under 20%.
- Friendly fire must be possible on most area cards, and always previewed.
