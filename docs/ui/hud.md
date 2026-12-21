# Fight HUD

The fight HUD is the layer over the board. Cards along the bottom are in [the table HUD](../design/ui-table.md); card frames and the art files are in the [art and audio guide](../art-audio-guide.md). Menus outside a fight are in [menus](menus.md). The HUD shows the fight and reports clicks. It does not decide rules.

## Layout

One column of containers fills the screen with a 12 px margin, so no two regions overlap at any size from 1280×720 up:

1. **Top bar.** The hero panel (class name, HP bar and number, Ward, gauge, Downed) on the left, the Bell bar in the centre with the Gloam clapper icon beside it, and the keys help on the right. The two sides are the same width, so the Bell bar stays centred. A road beat's street line sits under the Bell bar.
2. **Board area.** Everything between the top bar and the hint line is the board's. The camera frames the arena inside this band, and edge hints stay inside it. Only two things are drawn on it: the drawback lines of the card being aimed, along its bottom edge, and the resume countdown, in its centre.
3. **Hint line.** One line of text just above the table. A message too long for the width ends in an ellipsis.
4. **Table.** A flat tabletop along the bottom: the dice bags on the left, the hand of cards in the middle, and on the right the Move button over the Tray, deck and discard counts.

The table scales its cards, dice and faces together so that the row fits the window width and the board band keeps at least 220 px of height; at 1920×1080 it stops growing at 1.2× so the board keeps the room. The key prompts line of the menus is hidden during a fight.

## Dice bags

Each dice group, the class dice and every bag, is drawn as a bag on the table, in belt order. The class dice come first. A bag shows:

- its **colour and pattern**: the body in the bag's colour, with the bag icon of its style on the tag;
- its **name tag**: the name and its state ("READY", "HOLD", the seconds left, or "rolls in N s" when dice roll themselves), with its key (Space for the class dice, Q to R for bags 1 to 4) when dice are rolled by hand. Clicking the tag rolls the group when it is ready;
- its **reload bar** under the tag, filling as the cooldown runs;
- its **pocket**, which holds the group's dice and faces. While the dice tumble they are drawn in the pocket. Once they land, the faces they rolled sit in the pocket in their place, each a die face picture in a lamp-coloured ring, bright faces lettered in lamp colour. Faces never expire: a bag holds its roll until every die is used or shows a Blank, then starts its cooldown. A face leaves the bag as soon as it is used, and a die that shows a Blank adds no face, so a bag shows only the faces it still holds. Once every die is used the pocket stays empty until the bag rolls again and all its dice come back. A bag that holds more faces than it has dice draws them smaller so they stay inside it.

A face from no bag (a Gift from an ally, a Turnabout face) sits in the class dice bag. There is no separate Tray strip: the Tray is the faces in all the bags together, and its count ("Tray 4 / 6") is under the Move button.

## Playing a card

- **Selecting** ([core rules 5.5](../rules/core-rules.md#55-sockets-dice-modify-cards)): click a card or press its key (1 to 9). Its sockets open above it on a brass rail, one drawn socket per card socket by type (needs sockets first, each with a needs badge until filled), centred on the card ([art guide section 31](../art-audio-guide.md#31-card-sockets)).
- **Adding faces:** click a face in a bag, or press a group's key (Space or Q to R) to add that group's best-fitting face. A socket is empty, valid, invalid or filled: hovering a face lights the sockets that read it (valid) and marks the rest invalid, and a filled socket shows its face. The fill plays an effect and a click, and a key that adds nothing plays a knock and flashes the open sockets invalid for 0.3 s. The sockets show the host's socketed faces, so every player sees the same. If a socket's art is missing the rail is not drawn and the hint line says where the face went instead. The card's numbers, drawback preview and Answer mark update as faces go in.
- **Firing:** the card's Fire button or its key again. Right-click or Esc cancels and returns the faces.
- **Loaded dice:** a card that loads a die (Witness) shows its effect at once: "Loaded" floats over the hero whose die it loads. On that player's HUD the loaded group's tag pops, the first die in its bag flashes gold and a small ring (the status pip flare, `vfx/layered/pip_flare.svg`) grows and fades on it, a short pocket-watch tick plays (`sfx/die_loaded_tick.wav`), and the hint line says the next roll keeps the better of two.
- **Basic uses:** with no card selected, clicking a face uses its symbol's basic use ([dice section 1.1](../rules/dice.md#11-symbols)). Its tooltip names the basic use.
- **Bag names** appear in tooltips and hint lines wherever a face or a reload is mentioned ("Nan's Lucky Socks is reloading").

## Layout test

`tests/unit/test_hud_layout.gd` builds the fight (Stoker and Kitchen Witch, after their dice have rolled) and the menu screens at 1280×720, 1600×900 and 1920×1080 pixels, without the window's stretch, and checks that the HUD regions and the children of every box do not overlap, that nothing outside a scroll area leaves the screen, that the cards and bags sit on the table, and that every face sits in a bag.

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

On Night 5 the Bell bar becomes a stave of the next 4 Bells: a note on its bar line is in tune, an early note sits left with its stem up, a late note sits right with its stem down. The finale adds the Slumber eye above the stave. A Destroy fight shows the Bells left.

The Bell bar is the ring at the top centre. It is full the moment the Bell rings and drains to empty as the next Bell approaches, then fills again on the ring. The fill is the time remaining divided by the Bell's period. That period is the fight's Bell length: `RulesData.bell_seconds`, turned into ticks by the simulation clock. A modifier that replaces the Bell length replaces the period the bar uses. The bar shows no Bell count and no time.

## Gloam clapper

Old Gloam's bell carries a clapper as its own layer. The pivot is the top of the clapper. At 0° it hangs straight down. The rims are −35° and +35°. It swings from one rim to the other once per Gloam period, then the next swing goes the other way.

The swing is a pendulum. The rim speed ratio `r` is 0.75 unless clapper data sets another value (`ui/fight/gloam_clapper_config.tres`, or `rim_speed_ratio` on the boss when that field exists). The amplitude is `max_angle / sqrt(1 - r²)` and the angle is `dir × A × sin(phi)`, with `phi` running from `-asin(max_angle / A)` to that angle across the swing. Speed is highest at the bottom and `r` times that speed at each rim. An `r` of 1 is a straight swing from rim to rim at constant speed. At the ring the clapper is on a rim. Halfway through the swing it hangs straight down.

On the boss the pivot is that phase's `clapper_hinge` from the art table, in sprite pixels (`hinge - (256, 380)`). With no hinge it stays at the hard-coded mouth, texture (256, 292). Hitting a rim plays `clapper_strike_l` or `clapper_strike_r` for about 120 ms. The side is whichever side of the pivot the ball is on at that tick: a negative angle sits on the right and plays the right flash, a positive angle the left. The strike sound plays on the same tick.

A 48 px clapper icon sits beside the Bell bar and uses the same angle. It is shown only while Old Gloam is alive and off the screen. It shows no numbers.

The clapper and the icon follow a Gloam phase from the fight. With no phase, both stay hidden. When `clapper.png`, `gloam_clapper_icon.svg` or `gloam_clapper_icon_clapper.svg` is missing, the fight draws a bell and a rod instead.
