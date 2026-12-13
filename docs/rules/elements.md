# Elements

Lockhaven fights with what the city runs on. There are eight elements. Each has a colour, a shape icon (so it reads without colour), a signature status, and combos with other elements.

Elements live on **cards**, never on dice. A card that applies an element names it on its banner, and its status lands on every unit the card hits (some cards tie it to a socket, as in "Milk, [W]: Lulled"; see [core rules section 5.5](core-rules.md#55-sockets-dice-modify-cards)). Each class owns 1 or 2 elements:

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

| Element | Colour / icon | Identity | Signature status |
|---|---|---|---|
| **Brine** | sea-green / salt crystal | Salt, tide and preservation. The oldest ward against things from the water. | Salted |
| **Cheese** | butter-yellow / wedge | Ageing, weight, rind and comfort. Slow and immovable. | Curdled (on allies: Rind) |
| **Milk** | cream-white / droplet | Nourishment, lullabies, innocence. Soothes friend and foe. | Lulled (on allies: heal) |
| **Steam** | pale grey / piston | Pressure, pistons, scalding release. The city's engine. | Pressure |
| **Ink** | blue-black / quill | Squid ink, contracts, the written word, the script of the deep. | Blotted |
| **Rust** | orange-brown / flaking gear | Decay of iron and of promises. Everything ends. | Corroded |
| **Gaslight** | amber / flame in a mantle | The street lamps. Revelation, scrutiny, being seen. | Exposed |
| **Ferment** | olive / rising bubble | Yeast, rot, change. Things that grow while you aren't looking. | Proving |

## Statuses

| Status | Element | Effect | Duration and stacking |
|---|---|---|---|
| **Salted** | Brine | Canal-born units take +1 damage from every hit. Salted units cannot heal or regenerate. | 2 Bells. Reapplying refreshes. |
| **Curdled** | Cheese | Cannot move by its own action (pushes and pulls still move it). | 1 Bell. Reapplying refreshes. |
| **Rind** | Cheese on an ally | +2 Rind (absorbs damage after Ward, persists across Bells, max 8). | Until used. |
| **Lulled** | Milk | Each of the target's live intents resolves one Bell later. An intent can only be delayed by Lulled once. | Consumed when applied. |
| **Heal** | Milk on an ally | Heal 2. | Instant. |
| **Pressure** | Steam | Stacks. At 4 stacks the unit **Vents**: it takes 4 damage and every adjacent unit is pushed 1 away. Stacks reset after venting. | Loses 1 stack each Bell. |
| **Blotted** | Ink | The target's aimed intents rotate 60° (clockwise unless the card lets you choose). On a hero: their next card with a line or cone shape rotates 60° clockwise. | Consumed when applied. |
| **Corroded** | Rust | Stacks, max 3. Takes +1 damage per stack from every hit. | Loses 1 stack each Bell. |
| **Exposed** | Gaslight | The next hit against the target deals +3 damage, then Exposed ends. Hidden or submerged units become visible. | 2 Bells or until hit. |
| **Proving** | Ferment | Stacks, max 6. Grows by 1 each Bell. When the unit dies it **bursts**: every adjacent unit takes damage equal to its stacks. | Never decays. |

Milk and Cheese are the only elements that help allies they hit. Every other element hurts allies the same way it hurts monsters.

## Combos

Every combo has a **primer** and a **detonator**. The primer is a lasting status already on the target; the detonator is the element of the hit that lands on it. Only lasting statuses can prime: Salted, Curdled, Pressure, Corroded, Exposed and Proving. Lulled and Blotted are spent the moment they are applied, so Milk and Ink are always detonators.

There are **8 combos**. Six of them pair elements that no single class owns, so they happen between two heroes: one class primes, another detonates. Slumber and Limelight can also be fired by one hero (the Kitchen Witch, the Lamplighter), so every party, solo included, has something to aim for; a Brinebloat surfacing with Proving primes Pickling and Souring for anyone.

- **Right order:** a detonator hit on a primed unit fires the combo. Every combo deals **2 damage** to the target (the detonation), then its effect. Its name bursts on screen in large text.
- **Wrong order:** a detonator element that lands first just applies its own status; a primer that lands after it applies its status and nothing fires. A grey "fizzle" puff shows the wasted pair.
- A combo consumes the primer status unless it says otherwise. A single hit fires at most one combo (the one whose primer was applied most recently).
- **Every available combo is shown on screen.** A combo is available when a unit carries its primer and any hero in the party has a ready card of its detonator element. The primed unit then shows the combo's name and the detonator's element icon under its status icon, and each hero's ready card that would fire it glows with the combo name, on that hero's own hand. A combo whose detonator nobody holds shows the element icon greyed, so the party can see what it is missing.

### Combo grid

Rows are the primer status on the target, columns the element of the detonating hit. Each of the 8 combos appears once.

| Primer \ Detonator | Brine | Milk | Steam | Ink | Gaslight |
|---|---|---|---|---|---|
| **Salted** (Brine) | | | Salt Crust | | |
| **Curdled** (Cheese) | | Slumber | | | |
| **Pressure** (Steam) | | Froth | | | Limelight |
| **Corroded** (Rust) | | | | Iron Gall | |
| **Exposed** (Gaslight) | | | | Shadowplay | |
| **Proving** (Ferment) | Pickling | Souring | | | |

Cheese, Rust and Ferment only prime; Milk and Ink only detonate; Brine, Steam and Gaslight do both. Pairs with no combo simply apply both statuses.

### Combo effects

| Combo | Primer, then detonator | Primed by | Detonated by | Effect |
|---|---|---|---|---|
| **Salt Crust** | Salted, then Steam | Lockkeeper, Notary, Affineur | Lamplighter, Stoker, Scrap Shepherd | The brine boils off into a crust. The target is Curdled for 1 Bell and its hex becomes Salt Ground for 3 Bells: Canal-born units cannot enter it. |
| **Pickling** | Proving, then Brine | Half-Drowned, Brinebloats | Lockkeeper, Notary, Affineur | Target takes damage equal to its Proving stacks (minimum 2). Its Proving stops growing but still bursts on death. |
| **Slumber** | Curdled, then Milk | Kitchen Witch, Affineur | Kitchen Witch, Bellringer | The target's next intent is cancelled outright. |
| **Froth** | Pressure, then Milk | Lamplighter, Stoker, Scrap Shepherd | Kitchen Witch, Bellringer | The target Vents at once (4 damage), pushing adjacent units 2 hexes instead of 1. |
| **Souring** | Proving, then Milk | Half-Drowned, Brinebloats | Kitchen Witch, Bellringer | The milk turns. Target becomes Curdled for 2 Bells and gains 2 Proving (Proving is kept). |
| **Limelight** | Pressure, then Gaslight | Lamplighter, Stoker, Scrap Shepherd | Lamplighter | The target Vents at once, and every unit the vent pushes becomes Exposed. |
| **Iron Gall** | Corroded, then Ink | Lockkeeper, Stoker, Scrap Shepherd | Notary, Underwriter, Half-Drowned | The ink sets. Every aimed intent the target declares, until it dies, is rotated 60° clockwise. |
| **Shadowplay** | Exposed, then Ink | Lamplighter, Bellringer | Notary, Underwriter, Half-Drowned | The hitter chooses the rotation of the target's aimed intent: any of the six directions. |

## Element roles at a glance

| Element | Does best | Risk |
|---|---|---|
| Brine | Damage against Canal-born, denial | Little; weak against non-Canal-born |
| Cheese | Rooting, protecting allies | Slow setup |
| Milk | Delaying intents, healing | Lull only delays: the hit still comes |
| Steam | Burst damage, pushes | Vents push allies too |
| Ink | Redirecting attacks | Blotting an ally misaims their next card |
| Rust | Amplifying everyone's damage | Decays fast |
| Gaslight | Single big hits, revealing | One use per application |
| Ferment | Chain reactions on death | Bursts hurt allies standing nearby |
