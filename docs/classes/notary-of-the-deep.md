# Notary of the Deep

*"Sign here, here, and here. No, the tentacle is fine."*

The Notary witnessed contracts at the Chancery Cut until the deep started sending its own paperwork. They fight the way a clerk fights: they read the small print of every monster's plan a Bell early, then amend it, countersign it, bind it to someone else's or serve it back on the monster that wrote it. They barely damage anything themselves; their monsters hit each other. Their trait, Move, dice and HP are in the [class overview](overview.md#4-notary-of-the-deep); this page is their whole deck.

## Kit at a glance

| | |
|---|---|
| Role | Intent control |
| Elements | **Ink** (Blotted: its aimed intent turns 60° per stack) and **Brine** (Salted: its attacks deal 1 less per stack) |
| HP | 22 |
| Dice | Seal, Moon × 2 + Brass, 4 s: Motion and Ward on most rolls, a Blank on one in six |
| Trait | **Fine Print:** for monsters within 3, they see faintly the intent each will declare at the next Bell |
| Move | **Substitution** (4 s; a Motion face, else Recoil 2): swap places with an ally, summon or object within 8, or a monster within 6; the other unit takes their place in every telegraph |
| Hand | 4 slots, one of them Amend the Clause's |
| Keepsake | Amend the Clause |
| Deck | 9 drawn cards, two copies each: 18 cards ([core rules 16.3](../rules/core-rules.md#163-cards-hand-and-deck)) |

## How to read a card

- **Cost** is what the card needs before it can fire: a **needs** socket must be filled. Every other socket is optional and only adds.
- **Cooldown** is how long the card's hand slot locks after it is played (half that when it is an Answer, [core rules 5.3](../rules/core-rules.md#53-answers)). Most Notary cards are Answers when played on an intent that covers a hero, so their real cooldown is often half.
- [F] Force, [M] Motion, [W] Ward, [S] Spring; "[F] 2+" needs one face with 2 or more Force ([dice 1.2](../rules/dice.md#12-adding-faces-to-a-card)). **Fuse N**, **Clung** and **open** sockets are in [core rules 5.9](../rules/core-rules.md#59-fuse-delayed-effects); drawbacks are in [core rules 5.8](../rules/core-rules.md#58-drawbacks).
- A **bold element** is the status the card puts on every monster it hits. Statuses never land on heroes, summons or objects, and never interact with each other ([elements](../rules/elements.md)).
- **Intents.** "Live intent" is a monster's declared telegraph that has not resolved yet; "marked" intents are those with an order number ([core rules 6.1](../rules/core-rules.md#61-intents)). A turned intent that now covers another monster is a Turnabout ([core rules 6.3](../rules/core-rules.md#63-turnabout)).
- **Free Substitution.** An [M] socket that says "a Step" gives their next Substitution before the next Bell free of cooldown and Recoil, with that face in its [M] socket (so it can reach an ally).
- **Rare slot.** Every Notary card has one. A rare face there gives the card its rider ([dice 1.1](../rules/dice.md#11-symbols)) **and** does its basic use (Haul, Spark, Stand-in or Pick) as the card resolves.
- Three cards carry a drawback: Amend the Clause's **Enrage** on the monster it amends, and the **Recoil 2** on Binding Contract and Countersigned, which a face in any socket of Binding Contract pays instead.

## The deck

| Card | Category | Cooldown | Cost | Element | In data | In one line |
|---|---|---|---|---|---|---|
| Amend the Clause (keepsake) | Arts | 3.5 s | none | Ink | yes | Turns a monster's aimed intent and sharpens it against monsters |
| Quill Flick | Arts | 2 s | none | Ink | yes | A flick of ink at range: 1 damage and Blotted |
| Binding Contract | Rites | 10 s | none | Brine | yes | Two monsters share every hit for 2 Bells |
| Countersigned | Calls | 3.5 s | needs [F] and [M] | none | yes | Swaps two intents' order or two marked intents' hexes |
| Subpoena | Arts | 3.5 s | none | none | yes | Summons a monster 2 hexes towards them |
| Witness | Calls | 5 s | none | none | yes | An ally's next roll takes the better of two on its first die |
| Postdated Clause | Arts | 4 s | none | Ink | yes | An amendment that takes effect 4 s later |
| Power of Attorney | Calls | 9 s | none | none | yes | They and an ally swap places 3 s later |
| Paper Cut | Arts | 3.5 s | none | none | yes (`notary_jab`) | A thrown sheet: nothing until a Force signs it |
| Serve Papers | Arts | 5 s | none | none | yes (`notary_lunge`) | Steps up and hands a monster its papers |

### Amend the Clause (keepsake)

- **Arts, 3.5 s.** Cost: none. Target: a monster within 5.
- **Ink.** Blot it and choose the rotation of its aimed intent: 60° either way. The amended intent deals +2 damage to every monster it hits, and if it hits one the Notary gains a `force x2` face. When no other monster stands in that aim, the hit lands on the monster that made it, for 50% of its damage, rounded down. Redirecting an aimed intent gives the Notary Ward 3 until the next Bell, and heals them 4 when that intent resolves.
- [F] 2+: up to 120°, and the target is Exposed.
- **Enrage** (the Blotted monster).
- Friendly fire: the turned intent hits whatever is in its new hexes, allies included; the aiming preview shows the new hexes.
- *Art and sound:* a quill strikes through a glowing line of the monster's telegraph and writes a new one beside it; a scratch of nib and a dry stamp.
- *"Clause seven is amended to read: 'him, not me'."*

### Quill Flick

- **Arts, 2 s.** Cost: none. Target: one unit within 4.
- **Ink.** Flick ink at it: 1 damage, and a monster is Blotted.
- [F]: +2 damage per Force.
- Friendly fire: an ally targeted takes the damage; nobody else is touched.
- *Art and sound:* a spray of blue-black droplets in an arc; a quick flick and a splat.

### Binding Contract

- **Rites, 10 s, lasts 2 Bells.** Cost: none. Target: a monster within 5 and the monster nearest it (also within 5).
- **Brine.** Bind them: whenever one takes damage, the other takes the same (no chains). Both are Salted.
- Four sockets, [F], [M], [W] and [S]. Each face pays the Recoil, and gives: +1 to each shared hit per Force; +2 range and a Step per Motion; 3 Ward per Ward; +1 Bell per Spring.
- **Recoil 2**: without a face, the Notary signs in their own blood.
- Friendly fire: none. Only the two monsters are bound.
- *Art and sound:* a glowing contract hangs between the two monsters, ribboned to both; a wax seal pressed with a heavy thunk, and a paper rustle whenever the bond carries a hit.

### Countersigned

- **Calls, 3.5 s.** Cost: needs [F] and [M]. Target: two live intents.
- Swap the order numbers of two intents, or swap the hexes of two marked intents (each keeps its own damage). The [F] face Exposes the target; each Motion adds 2 range and a Step.
- **Recoil 2.**
- Friendly fire: the swapped hexes may now cover an ally; the preview shows both new telegraphs.
- *Art and sound:* two telegraphs flip over like turned pages and land in each other's place; a double stamp.

### Subpoena

- **Arts, 3.5 s.** Cost: none. Target: a monster within 5.
- Serve it: pull it up to 2 hexes towards the Notary (it stops against a unit in the way, or next to them), then 1 damage.
- [F]: +2 damage per Force.
- Friendly fire: monsters only.
- *Art and sound:* a scroll on a ribbon whips out, wraps the monster and reels it in; a whirr of ribbon and a slap of paper.

### Witness

- **Calls, 5 s.** Cost: none. Target: an ally within 4 (the Notary, when alone, so it never lacks a target).
- Witness their next roll: the first die of their class dice is rolled twice and keeps the better face.
- Friendly fire: none.
- *Art and sound:* a ghostly second die rolls beside the first and the worse one fades; a pen scratch and a soft "witnessed".

### Postdated Clause

- **Arts, 4 s. Fuse 4, Clung to a monster within 4.** Direction: chosen when it falls due, the 60° turn that sends the intent into the most monsters and fewest heroes.
- **Ink.** An amendment that takes effect on its due date. When it resolves, the monster's live intent is Blotted 60° the way chosen, and deals +1 damage to every monster it hits. If the monster has no live intent by then, the clause lapses.
- Open [F] 2+: up to 120°, and Exposed.
- Friendly fire: the turned intent hits whatever is in its new hexes, allies included.
- Pairs with Fine Print: date it for the intent they can see coming.
- *Art and sound:* a folded letter pinned to the monster, its wax seal ticking down; a slow tick and a sharp tearing open.

### Power of Attorney

- **Calls, 9 s. Fuse 3, Clung to an ally within 4, or to the Notary when alone (then the swap does nothing).**
- When the document comes into force, the Notary and the ally swap places, each taking the other's place in every telegraph.
- Open [W]: both gain 2 Ward per Ward: the Notary as it is filed, the ally when it comes into force.
- Friendly fire: the swap still happens if either has walked into danger; the hero telegraph shows both landing hexes.
- *Art and sound:* a deed with two signatures flutters between the two heroes; a rising chord and a page snap as they swap.

### Paper Cut

- **Arts, 3.5 s.** Cost: none. Target: one unit within 3.
- Throw a sheet edge-first. It deals 0 damage of its own: only weight behind it cuts.
- [F]: +2 damage per Force.
- Friendly fire: an ally targeted takes the damage; nobody else is touched.
- Their quick, cheap way to spend a big Force face at range.
- *Art and sound:* a single cream sheet spinning like a blade, ink still wet; a thin whistle and a fine slice.

### Serve Papers

- **Arts, 5 s.** Cost: none. Target: a unit within 3.
- Step up to 2 hexes towards it, then hand it its papers: 2 damage to an adjacent unit.
- [F]: +2 damage per Force.
- Friendly fire: an ally targeted takes the damage.
- *Art and sound:* the Notary strides in and slaps a bound bundle against the monster; quick footsteps and a hard paper smack.

## Rule G check

[Core rules 5.11](../rules/core-rules.md#511-a-die-on-a-card-beats-the-die-alone): a face spent on a card must beat its basic use. Charge is counted on the same card (+1 to its main number per Force); Step is a free Substitution at once (which can reach an ally); Cover is 2 Ward per Ward on them; Wind is 1 s off one locked clock.

| Card | Socket | With the die on the card | The die alone | Result |
|---|---|---|---|---|
| Amend the Clause | [F] 2+ | up to 120°, and the target is Exposed | Charge (no main number) | passes |
| Quill Flick | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Binding Contract | [F] | pays Recoil 2, and +1 to each shared hit per Force | Charge (no main number) | passes |
| Binding Contract | [M] | pays Recoil 2, +2 range and a Step | Step | passes |
| Binding Contract | [W] | pays Recoil 2, and 3 Ward per Ward | Cover: 2 Ward per Ward | passes |
| Binding Contract | [S] | pays Recoil 2, and +1 Bell per Spring | Wind: 1 s | passes |
| Countersigned | needs [F] | the card, and the target Exposed | Charge (no main number) | passes |
| Countersigned | needs [M] | the card, +2 range and a Step | Step | passes |
| Subpoena | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Postdated Clause | open [F] 2+ | 120° and Exposed | Charge (no main number) | passes |
| Power of Attorney | open [W] | 2 Ward on each of two heroes per card | Cover: 2 Ward on them | passes at `ward x1`: 4 Ward across two heroes against 2 |
| Paper Cut | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Serve Papers | [F] | +2 damage per Force | Charge: +1 per Force | passes |
| Every card | rare slot | the rider and the rare's basic use, both | the basic use alone | passes: the rider is always on top |

Witness has no common socket. Spring fits Binding Contract only, so a Spring face on the Notary is usually spent on Wind.

## Deck numbers

Expected damage per play counts an [F] socket at +2 per Force as +1.7. Turned intents count their extra damage only (Amend's +2, Postdated's +1), not the monster's own hit, which can be far more.

| Card | Expected damage per play | Per second of cooldown |
|---|---|---|
| Amend the Clause | 3.0 | 0.86 |
| Quill Flick | 2.7 | 1.35 |
| Binding Contract | 4.0 (shared hits) | 0.40 |
| Countersigned | 0 (intent swap) | 0 |
| Subpoena | 2.7 | 0.77 |
| Witness | 0 (dice) | 0 |
| Postdated Clause | 1.0 | 0.25 |
| Power of Attorney | 0 (swap) | 0 |
| Paper Cut | 1.7 | 0.49 |
| Serve Papers | 3.7 | 0.74 |

The deck averages 0.49 damage per second of cooldown, in the 0.45 to 0.65 range. Turnabouts, where a monster's own attack lands on its friends, are not counted and are most of their damage.

## Play pattern

- **Read a Bell ahead.** Fine Print shows what monsters within 3 will declare next. Postdated Clause is dated for that intent; Countersigned waits for two marked intents worth swapping.
- **Edit, don't hit.** Amend the Clause is always in hand and comes back fast as an Answer. Turned intents that land on monsters pay out +2 damage and a `force x2` face.
- **Bring them into the paperwork.** Subpoena and Serve Papers put a monster where the Notary wants it: inside another monster's telegraph, or beside the one it is bound to.
- **Mind the swap.** Substitution and Power of Attorney put the Notary where an ally was, telegraphs and all. A careless swap is the Notary taking the hit.

## In a party

- **With the Stoker.** Binding Contract on the monster beside him and one far away: his Blow the Valve hits both. Power of Attorney swaps him into a telegraph he wants to eat.
- **With the Kitchen Witch.** Lulled delays an intent; a Blot turns it. Layered, a monster's attack lands late and somewhere else.
- **With the Bellringer.** An Early Bell cashes a turned intent before the monster can re-aim.

## Against the pillars

| Pillar ([vision](../vision.md#pillars)) | Where the deck meets it |
|---|---|
| 1. Co-op dopamine | A monster's big swing turned into its friends, called out a Bell early |
| 3. Telegraphs you can exploit | Every card in the deck reads or rewrites a telegraph |
| 4. Dice and cards feed each other | Witness improves an ally's roll; Amend pays a `force x2` face for a Turnabout |
| 5. Strange, specific heroes | Clauses, subpoenas, contracts, power of attorney: a clerk, not a warrior |
| 8. Fuses | Postdated Clause and Power of Attorney: a dated edit and a dated swap |
