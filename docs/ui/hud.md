# Fight HUD

The fight HUD is the layer over the board: the hero panel, the Bell bar, a flat table along the bottom, and the hint line. The card hand sits on the table. Each dice group has its own tray beside the cards, and the Tray of rolled faces sits between them. Dice groups roll themselves; with a card selected, Space adds a face from the class group and Q to R from bags 1 to 4. Cards use the number keys 1 to 9. The table is described in [the table HUD](../design/ui-table.md). The HUD shows the fight and reports clicks. It does not decide rules. Card frames and the art files are in the [art and audio guide](../art-audio-guide.md). Menus outside a fight are in [menus](menus.md).

## Dice, bags and playing a card

- **Class dice group:** its dice are drawn on their tray, each a d6 body in the group's colour and pattern showing the landed face. A die with a waiting Blank shows the dashed ring.
- **Bags:** in combat each bag is shown **by its name only**, on its tag, in its colour and pattern (the same look as its dice), with its key letter (Q to R) small on the tag. Hovering over a bag shows its dice as 2 × 3 grids of face pictures, the faces it landed this roll outlined. A waiting Blank shows as a dashed ring beside the name.
- **Tray:** the rolled faces, each with its draining ring and its group's edge colour.
- **Playing a card** ([core rules 5.5](../rules/core-rules.md#55-sockets-dice-modify-cards)): click a card or press its key to select it. Its sockets open above it on a brass rail, one drawn socket per card socket by type (needs sockets first, each with a needs badge until filled), centred on the card ([art guide section 31](../art-audio-guide.md#31-card-sockets)). A socket is empty, valid, invalid or filled: hovering a Tray face lights the sockets that read it (valid) and marks the rest invalid, and a filled socket shows its face. Press a dice group's key to add that group's best-fitting face; the fill plays an effect and a click, and a key that adds nothing plays a knock and flashes the open sockets invalid for 0.3 s. The sockets show the host's socketed faces, so every player sees the same. If a socket's art is missing the rail is not drawn and a hint line says where the face went instead. The card's numbers, drawback preview and Answer mark update as faces go in. Fire with the card's Fire button or its key again. Right-click or Esc cancels and returns the faces.
- **Loaded dice:** a card that loads a die (Witness) shows its effect at once: "Loaded" floats over the hero whose die it loads. On that player's HUD the loaded group's button pops, the first die on its tray flashes gold and a small ring (the status pip flare, `vfx/layered/pip_flare.svg`) grows and fades on it, a short pocket-watch tick plays (`sfx/die_loaded_tick.wav`), and the hint line says the next roll keeps the better of two.
- **Basic uses:** with no card selected, clicking a face uses its symbol's basic use ([dice section 1.1](../rules/dice.md#11-symbols)). Hovering shows the basic-use icon and what it would do, greyed when it would do nothing.
- **Bag names** appear in tooltips and hint lines wherever a face or a reload is mentioned ("Nan's Lucky Socks is reloading").

## Projectiles

Projectiles ([projectiles](../rules/projectiles.md)) are drawn on the board, not in the HUD layer, but the HUD reads them the same way it reads intents. The art and sounds are in the [art and audio guide](../art-audio-guide.md#28-projectiles).

- **A declared Shoot** is an Aimed telegraph: the shooter's tether, the muzzle hex, and the path line of every shot it will fire to the end of its range, with the order badge, step pips and the damage number on the first unit each path would hit. A recoil shows as a short grey arrow behind the shooter.
- **A projectile in flight** shows its body facing along its line, its path line ahead of it (Aimed orange chevrons for a monster's shot, the player's colour with their shape mark for a hero's), its front hex filled with a ring that fills to the next step and pulses in the last 0.5 s, and an **impact marker** on the first unit on its path: a crosshair, the damage number and one pip per step left. A hero it would hit gets the Hostile red double outline. The marker moves at once when a unit steps in or out of the path.
- **Clash stars** mark the hex or hex edge where two paths meet on the same step if nothing changes. While a launching card is aimed, its own preview path, impact marker and clash stars update live, and an Answer mark shows when its shot would take a monster shot off a hero.
- **Move and push previews:** a Move whose landing hex is a front hex, or a push arrow (a monster's or a hero's) that ends in one, draws a red ring on that hex. A landing hex anywhere else on a path shows the pips of the shot that would reach it.
- **Holding:** a projectile on its grace step (a hero was pushed or pulled into its front hex by a monster, or pulled there by an ally) shows its ring paused and the front hex striped, for that step only.
- **Off screen:** if the view does not show a projectile whose path reaches a hero, a pointer in the shot's colour sits on the screen edge towards it, with the pips.
- **Callouts:** "Shot down!" when a hero's shot clashes with a monster's, and the usual Turnabout callout when a monster's shot hits a monster.
- **Counts:** the hint line names a hero's live shots when they try to play a third launching card ("Two shots already in the air").

## Bell bar

The Bell bar is the ring at the top centre. It is full the moment the Bell rings and drains to empty as the next Bell approaches, then fills again on the ring. The fill is the time remaining divided by the Bell's period. That period is the fight's Bell length: `RulesData.bell_seconds`, turned into ticks by the simulation clock. A modifier that replaces the Bell length replaces the period the bar uses. The bar shows no Bell count and no time.

## Gloam clapper

Old Gloam's bell carries a clapper as its own layer. The pivot is the top of the clapper. At 0° it hangs straight down. The rims are −35° and +35°. It swings from one rim to the other once per Gloam period, then the next swing goes the other way.

The swing is a pendulum. The rim speed ratio `r` is 0.75 unless clapper data sets another value (`ui/fight/gloam_clapper_config.tres`, or `rim_speed_ratio` on the boss when that field exists). The amplitude is `max_angle / sqrt(1 - r²)` and the angle is `dir × A × sin(phi)`, with `phi` running from `-asin(max_angle / A)` to that angle across the swing. Speed is highest at the bottom and `r` times that speed at each rim. An `r` of 1 is a straight swing from rim to rim at constant speed. At the ring the clapper is on a rim. Halfway through the swing it hangs straight down.

On the boss the pivot is that phase's `clapper_hinge` from the art table, in sprite pixels (`hinge - (256, 380)`). With no hinge it stays at the hard-coded mouth, texture (256, 292). Hitting a rim plays `clapper_strike_l` or `clapper_strike_r` for about 120 ms. The side is whichever side of the pivot the ball is on at that tick: a negative angle sits on the right and plays the right flash, a positive angle the left. The strike sound plays on the same tick.

A 48 px clapper icon sits beside the Bell bar and uses the same angle. It is shown only while Old Gloam is alive and off the screen. It shows no numbers.

The clapper and the icon follow a Gloam phase from the fight. With no phase, both stay hidden. When `clapper.png`, `gloam_clapper_icon.svg` or `gloam_clapper_icon_clapper.svg` is missing, the fight draws a bell and a rod instead.
