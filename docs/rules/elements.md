# Elements

Lockhaven fights with what the city runs on. There are eight elements. Each has a colour, a shape icon (so it reads without colour) and one **status**: a plain effect that does one thing to a monster. Some statuses are **primers**: another element landing on them fires a **combo**.

## Rules

- **Elements live on cards.** A card that applies an element names it in bold on its banner. Dice carry no elements ([dice](dice.md)). Each class owns 1 or 2 elements (below and in the [class overview](../classes/overview.md)).
- **Statuses land only on monsters.** A card's status lands on every monster it hits, unless the card ties it to a socket, as in "**Milk**, [W]: Lulled". It never lands on a hero, a summon or an object, even when the card's damage hits them (friendly fire, [core rules section 7](core-rules.md#7-friendly-fire)). No element does anything to allies.
- **Statuses interact only through combos.** Outside the 8 combos below, no status changes, triggers, removes or consumes another.
- **The payoff is stacking, layering and combos.** Applying more of one status makes it stronger (its stacks). Applying several different statuses to one monster covers several of its strengths at once: a monster that is Salted, Curdled and Blotted hits softer, cannot walk to you and swings at the wrong hex. A combo cashes a primer in for a bigger effect. Most combos need elements from two different classes, so they are mostly made by two heroes working on one monster.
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

## Combos

A **combo** fires when a card applies its **detonator** element to a monster that carries the **primer** status.

- The combo **consumes every stack** of the primer status (n below), then does its effect. The detonator's own status then lands as usual.
- Who applied the primer does not matter: it can be the same hero or another. Primer and detonator from two different heroes within 1.0 s is also a Duet ([core rules section 13](core-rules.md#13-co-op-bonuses)).
- One combo per monster per hit. If the detonator fits two primers on the monster, the one with more stacks fires (a tie goes to the first row below).
- Combo damage counts as the card's damage and is credited half to the detonating card and half to the cards that added the primer's stacks, so a primer from another hero is their support damage.
- Lulled and Blotted are spent when they act, so they are never primers; Milk and Ink only detonate. Brine and Rust only prime.

| Combo | Primer (status, element) | Detonator | Effect | Classes that can make it |
|---|---|---|---|---|
| **Froth** | Pressure (Steam) | Milk | The Pressure vents at once: 2 damage per stack. | Lamplighter, Stoker or Scrap Shepherd, then Kitchen Witch or Bellringer |
| **Shatter** | Corroded (Rust) | Gaslight | It and every adjacent monster take 2 damage per stack. | Lockkeeper, Stoker or Scrap Shepherd, then Lamplighter or Bellringer |
| **Seize** | Corroded (Rust) | Cheese | It is Curdled for 1 Bell per stack (max 3), and any live intent of its that would move it (a charge, a dive, a leap) is cancelled. | Lockkeeper, Stoker or Scrap Shepherd, then Kitchen Witch or Affineur |
| **Blowout** | Curdled (Cheese) | Steam | The set rind bursts: it is pushed 1 hex per Bell of Curdled left, away from the detonating hero, and Bumps as usual. | Kitchen Witch or Affineur, then Lamplighter, Stoker or Scrap Shepherd |
| **Mould** | Curdled (Cheese) | Ferment | It gains 2 Proving per Bell of Curdled left, and every adjacent monster gains 1 Proving. | Kitchen Witch or Affineur, then the Half-Drowned |
| **Seal** | Salted (Brine) | Ink | With 2 or more stacks, its next live intent is cancelled; with 1, it resolves 1 Bell later. Either counts as an Answer for the detonating hero. | Lockkeeper, Notary of the Deep or Affineur, then Notary of the Deep, Underwriter or the Half-Drowned |
| **Writ** | Exposed (Gaslight) | Ink | The detonating hit deals double damage (before the Volley and Duet bonuses). | Lamplighter or Bellringer, then Notary of the Deep, Underwriter or the Half-Drowned |
| **Flashover** | Proving (Ferment) | Gaslight | It bursts now as if it had died (every adjacent unit, allies included, takes damage equal to the stacks) and lives on. | The Half-Drowned (or a Brinebloat), then Lamplighter or Bellringer |

Seven of the eight pairs are never owned by one class; only the Notary of the Deep owns both halves of Seal. So nearly every combo is one hero priming and another detonating.

### Combos on screen

Combos are always shown when they are available, so nobody has to remember the table:

- **On the monster:** a primer status pip shows the detonator's icon in a small socket beside it (for Corroded, both Gaslight and Cheese).
- **In the hand:** while a monster in a card's reach carries a primer the card would detonate, the card shows the combo's name on a brass ribbon. Allies' hands show it too, so a primer one hero lays tells the others what to throw.
- **While aiming:** the aiming preview names the combo over the target and states its effect with the numbers it would have now ("Froth: 8 damage").
- **When it fires:** the combo's name flashes over the monster with a short sting, then the effect plays.
- The Codex statuses page shows the 8 combos as a table under the statuses ([Codex](../ui/codex.md)).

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
- Knell (the Bellringer's Toll) is a class status, not an element: it follows the same rules, is never a primer and never detonates.

## Element roles at a glance

| Element | Does best | Weak against | In combos |
|---|---|---|---|
| Brine | Softening a big hitter before its swing | Monsters that rely on statuses or pushes, not damage | Primes Seal |
| Cheese | Holding a walker out of reach | Ranged and canal monsters that do not need to walk | Primes Blowout and Mould; detonates Seize |
| Milk | Buying a Bell against a telegraph that is about to land | Nothing aimed: Lulled is spent at once | Detonates Froth |
| Steam | Steady damage that needs no follow-up | Short fights: it pays out over Bells | Primes Froth; detonates Blowout |
| Ink | Turning an aimed attack off a hero, or into another monster | Area attacks that do not aim | Detonates Seal and Writ |
| Rust | Making the whole party's hits count | Decays fast | Primes Shatter and Seize |
| Gaslight | Opening guarded or submerged monsters | Unguarded monsters on the street | Primes Writ; detonates Shatter and Flashover |
| Ferment | Clearing a packed group as it dies | Spread-out monsters; bursts hurt allies standing near | Primes Flashover; detonates Mould |
