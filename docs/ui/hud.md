# Fight HUD

The fight HUD is the layer over the board: the hero panel, the Bell bar, a flat table along the bottom, and the hint line. The card hand sits on the table. Each dice group has its own tray beside the cards, and the Tray of rolled faces sits between them. Dice groups roll themselves; with a card selected, Q adds a face from the class group and keys 1 to 6 from bags 1 to 6. Cards use Z X C V B N. The table is described in [the table HUD](../design/ui-table.md). The HUD shows the fight and reports clicks. It does not decide rules. Card frames and the art files are in the [art and audio guide](../art-audio-guide.md). Menus outside a fight are in [menus](menus.md).

## Dice, bags and playing a card

- **Class dice group:** its dice are drawn on their tray, each a d6 body in the group's colour and pattern showing the landed face. A die with a waiting Blank shows the dashed ring.
- **Bags:** in combat each bag is shown **by its name only**, on its tag, in its colour and pattern (the same look as its dice), with its key number small on the tag. Hovering over a bag shows its dice as 2 × 3 grids of face pictures, the faces it landed this roll outlined. A waiting Blank shows as a dashed ring beside the name.
- **Tray:** the rolled faces, each with its draining ring and its group's edge colour.
- **Playing a card** ([core rules 5.5](../rules/core-rules.md#55-sockets-dice-modify-cards)): click a card or press its key to select it. Its sockets open above it and the faces that fit light up. Click faces (or press a dice group's key) to add them; click a filled socket to take a face back. The card's numbers, drawback preview and Answer mark update as faces go in. Fire with the card's Fire button, its key again, or Space. Right-click or Esc cancels and returns the faces.
- **Basic uses:** with no card selected, clicking a face uses its symbol's basic use ([dice section 1.1](../rules/dice.md#11-symbols)). Hovering shows the basic-use icon and what it would do, greyed when it would do nothing.
- **Bag names** appear in tooltips and hint lines wherever a face or a reload is mentioned ("Nan's Lucky Socks is reloading").

## Combos

Element combos ([elements](../rules/elements.md#combos)) are shown whenever they are available:

- A monster's primer status pip shows the detonator element's icon beside it.
- A card in any hero's hand that would detonate a primed monster in its reach shows the combo's name on a ribbon.
- The aiming preview names the combo over the target with its effect and numbers now ("Froth: 8 damage").
- When a combo fires, its name flashes over the monster.

## Bell bar

The Bell bar is the ring at the top centre. It is full the moment the Bell rings and drains to empty as the next Bell approaches, then fills again on the ring. The fill is the time remaining divided by the Bell's period. That period is the fight's Bell length: `RulesData.bell_seconds`, turned into ticks by the simulation clock. A modifier that replaces the Bell length replaces the period the bar uses. The bar shows no Bell count and no time.

## Gloam clapper

Old Gloam's bell carries a clapper as its own layer. The pivot is the top of the clapper. At 0° it hangs straight down. The rims are −35° and +35°. It swings from one rim to the other once per Gloam period, then the next swing goes the other way.

The swing is a pendulum. The rim speed ratio `r` is 0.75 unless clapper data sets another value (`ui/fight/gloam_clapper_config.tres`, or `rim_speed_ratio` on the boss when that field exists). The amplitude is `max_angle / sqrt(1 - r²)` and the angle is `dir × A × sin(phi)`, with `phi` running from `-asin(max_angle / A)` to that angle across the swing. Speed is highest at the bottom and `r` times that speed at each rim. An `r` of 1 is a straight swing from rim to rim at constant speed. At the ring the clapper is on a rim. Halfway through the swing it hangs straight down.

On the boss the pivot is that phase's `clapper_hinge` from the art table, in sprite pixels (`hinge - (256, 380)`). With no hinge it stays at the hard-coded mouth, texture (256, 292). Hitting a rim plays `clapper_strike_l` or `clapper_strike_r` for about 120 ms. The side is whichever side of the pivot the ball is on at that tick: a negative angle sits on the right and plays the right flash, a positive angle the left. The strike sound plays on the same tick.

A 48 px clapper icon sits beside the Bell bar and uses the same angle. It is shown only while Old Gloam is alive and off the screen. It shows no numbers.

The clapper and the icon follow a Gloam phase from the fight. With no phase, both stay hidden. When `clapper.png`, `gloam_clapper_icon.svg` or `gloam_clapper_icon_clapper.svg` is missing, the fight draws a bell and a rod instead.
