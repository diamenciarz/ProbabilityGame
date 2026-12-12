# Elements

Lockhaven fights with what the city runs on. There are eight elements. Each has a colour, a shape icon (so it reads without colour), a signature status, and combos with other elements.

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

A combo fires when a hit carrying one element lands on a unit that already has the other element's status. Combos are symmetric: either order works. A combo consumes both statuses unless it says otherwise. A single hit triggers at most one combo (the one with the most recently applied status). Each combo shows its name in large text.

### Combo grid

| | Brine | Cheese | Milk | Steam | Ink | Rust | Gaslight | Ferment |
|---|---|---|---|---|---|---|---|---|
| **Brine** | | | | Salt Crust | | Pitting | | Pickling |
| **Cheese** | | | Slumber | Fondue | | Blue Vein | | |
| **Milk** | | Slumber | | Froth | | | | Souring |
| **Steam** | Salt Crust | Fondue | Froth | | | | Limelight | |
| **Ink** | | | | | | Iron Gall | Shadowplay | Sepia Bloom |
| **Rust** | Pitting | Blue Vein | | | Iron Gall | | | |
| **Gaslight** | | | | Limelight | Shadowplay | | | Spirit Flare |
| **Ferment** | Pickling | | Souring | | Sepia Bloom | | Spirit Flare | |

Every element has 2 to 4 combos. 13 of the 28 possible pairs have combos; the empty pairs simply apply both statuses.

### Combo effects

| Combo | Elements | Effect |
|---|---|---|
| **Salt Crust** | Brine + Steam | The brine boils off into a crust. The target is Curdled for 1 Bell and its hex becomes Salt Ground for 3 Bells: Canal-born units cannot enter it. |
| **Pitting** | Brine + Rust | Target gains Corroded 3. Its Corroded does not decay while it stays Salted (Salted is kept). |
| **Pickling** | Brine + Ferment | Target takes damage equal to its Proving stacks (minimum 2). Its Proving stops growing but still bursts on death. |
| **Slumber** | Cheese + Milk | The target's next intent is cancelled outright. |
| **Fondue** | Cheese + Steam | Curdled melts. The target's hex and all adjacent hexes become Cheese Slick for 2 Bells: a unit that enters or starts a Bell there becomes Curdled. |
| **Blue Vein** | Cheese + Rust | Target gains Corroded 3 and its Curdled lasts 1 more Bell (Curdled is kept). |
| **Froth** | Milk + Steam | The target Vents at once (4 damage), pushing adjacent units 2 hexes instead of 1. |
| **Souring** | Milk + Ferment | The milk turns. Target becomes Curdled for 2 Bells and gains 2 Proving (Proving is kept). |
| **Limelight** | Steam + Gaslight | The target Vents at once, and every unit the vent pushes becomes Exposed. |
| **Iron Gall** | Ink + Rust | The ink sets. Every aimed intent the target declares, until it dies, is rotated 60° clockwise. |
| **Shadowplay** | Ink + Gaslight | The hitter chooses the rotation of the target's aimed intent: any of the six directions. |
| **Sepia Bloom** | Ink + Ferment | Ink spreads through the culture. Every monster adjacent to the target becomes Blotted. |
| **Spirit Flare** | Gaslight + Ferment | The fermented spirit ignites. The target bursts its Proving now as if it had died (it survives); Proving is removed. |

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
