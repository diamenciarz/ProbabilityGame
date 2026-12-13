# Elements

Lockhaven fights with what the city runs on. There are eight elements. Each has a colour, a shape icon (so it reads without colour) and one **status**: a plain effect that does one thing to a monster.

## Rules

- **Elements live on cards.** A card that applies an element names it in bold on its banner. Dice carry no elements ([dice](dice.md)). Each class owns 1 or 2 elements (below and in the [class overview](../classes/overview.md)).
- **Statuses land only on monsters.** A card's status lands on every monster it hits, unless the card ties it to a socket, as in "**Milk**, [W]: Lulled". It never lands on a hero, a summon or an object, even when the card's damage hits them (friendly fire, [core rules section 7](core-rules.md#7-friendly-fire)). No element does anything to allies.
- **Statuses never interact.** No status changes, triggers, removes or consumes another. There are no combos.
- **The payoff is stacking and layering.** Applying more of one status makes it stronger (its stacks). Applying several different statuses to one monster covers several of its strengths at once: a monster that is Salted, Curdled and Blotted hits softer, cannot walk to you and swings at the wrong hex. Each status covers a different weakness, so a party with several elements gets more from them together.
- A monster shows each status as an icon with its stack count under its health bar, in the element's colour and shape.

| Element | Classes |
|---|---|
| Brine | Lockkeeper, Notary of the Deep, Affineur |
| Cheese | Kitchen Witch, Affineur |
| Milk | Kitchen Witch, Bellringer |
| Steam | Lamplighter, Stoker, Scrap Shepherd |
| Ink | Notary of the Deep, Underwriter, The Half-Drowned |
| Rust | Lockkeeper, Stoker, Scrap Shepherd |
| Gaslight | Lamplighter, Bellringer |
| Ferment | The Half-Drowned (and the Brinebloat, which surfaces with Proving) |

## Element list

| Element | Colour / icon | Identity | Status |
|---|---|---|---|
| **Brine** | sea-green / salt crystal | Salt, tide and preservation. The oldest ward against things from the water. | Salted |
| **Cheese** | butter-yellow / wedge | Ageing, weight and rind. Slow and immovable. | Curdled |
| **Milk** | cream-white / droplet | Lullabies and innocence. Soothes the restless. | Lulled |
| **Steam** | pale grey / piston | Pressure, pistons, scalding release. The city's engine. | Pressure |
| **Ink** | blue-black / quill | Squid ink, contracts, the written word, the script of the deep. | Blotted |
| **Rust** | orange-brown / flaking gear | Decay of iron and of promises. Everything ends. | Corroded |
| **Gaslight** | amber / flame in a mantle | The street lamps. Revelation, scrutiny, being seen. | Exposed |
| **Ferment** | olive / rising bubble | Yeast, rot, change. Things that grow while you aren't looking. | Proving |

## Statuses

Each status answers one thing a monster does.

| Status | Element | Covers | Effect per stack | Stacks and duration |
|---|---|---|---|---|
| **Corroded** | Rust | its armour | Takes +1 damage from every hit. | Max 3. Loses 1 stack each Bell. |
| **Salted** | Brine | its attack | Its attacks deal 1 less damage to each hero they hit (never below 0). | Max 3. Loses 1 stack each Bell. |
| **Pressure** | Steam | its health over time | At each Bell, after intents resolve, it takes 1 damage. | Max 4. Loses 1 stack each Bell, after the damage. |
| **Curdled** | Cheese | its walking | It cannot move by its own action; pushes and pulls still move it. | Lasts 1 Bell per stack, max 3. |
| **Lulled** | Milk | its timing | When applied, each of its live intents resolves 1 Bell later. | Spent at once. An intent is delayed at most 2 Bells in total. |
| **Blotted** | Ink | its aim | When applied, each of its live aimed intents turns 60° clockwise (or the way the card lets you choose). With no live aimed intent, the stacks wait and turn the next one it declares. | Max 3 (180°). Spent when they turn an intent. |
| **Exposed** | Gaslight | its guards and cover | Its Riposte and Barnacle are off, and it cannot submerge or hide. | Lasts 1 Bell per stack, max 3. |
| **Proving** | Ferment | its death | When it dies it bursts: every adjacent unit, allies included, takes damage equal to its stacks. | Max 6. Grows by 1 each Bell. Never decays. |

- A card applies 1 stack of its status unless it says otherwise ("Corroded 2"). Some cards add stacks per symbol, as in "[F]: +1 Pressure per Force".
- Proving's burst is damage from the monster, not a status, so it hurts whoever stands beside it.
- Knell (the Bellringer's Toll) is a class status, not an element: it follows the same rules and never interacts with these.

## Element roles at a glance

| Element | Does best | Weak against |
|---|---|---|
| Brine | Softening a big hitter before its swing | Monsters that rely on statuses or pushes, not damage |
| Cheese | Holding a walker out of reach | Ranged and canal monsters that do not need to walk |
| Milk | Buying a Bell against a telegraph that is about to land | Nothing aimed: Lulled is spent at once |
| Steam | Steady damage that needs no follow-up | Short fights: it pays out over Bells |
| Ink | Turning an aimed attack off a hero, or into another monster | Area attacks that do not aim |
| Rust | Making the whole party's hits count | Decays fast |
| Gaslight | Opening guarded or submerged monsters | Unguarded monsters on the street |
| Ferment | Clearing a packed group as it dies | Spread-out monsters; bursts hurt allies standing near |
