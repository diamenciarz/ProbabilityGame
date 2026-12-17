# Table HUD

The bottom of the fight screen is a flat table, seen from above. The card hand sits on it, and each dice group is a bag beside the cards that holds its own dice and rolled faces. The hero panel and the Bell bar stay at the top. The camera is in [Camera](#camera) and does not move this HUD.

`FightHud` (`ui/fight/fight_hud.gd`) builds the whole HUD as one column of containers ([hud](../ui/hud.md#layout)). The table is the band along the bottom of that column. A row on it holds, from left to right, the dice bags, the hand, and the Move button over the Tray, deck and discard counts. Piece sizes scale with the window, from 1280×720 up, so the bags and the cards do not overlap and the board keeps its band. The hint line sits just above the table and the drawback lines along the bottom of the board band.

The table surface is `res://assets/ui/hud/table_surface.svg`, loaded by `AssetLookup.table_surface()`. A missing file is a drawn plank.

## Dice trays

Bag order is the class dice group, then each Satchel bag in belt order (`ClassData.dice_group_ids`, then the hero's bags). Every class has the class group and at least one bag. Groups roll themselves when their cooldown ends ([dice](../rules/dice.md#41-rolling-blanks-and-reloading)); a bag's tag shows whether it is waiting on faces to be spent and its cooldown left, with a reload bar under it.

- **The class group tray** shows its name and its dice, each a `DieView` (`ui/fight/die_view.gd`) drawn flat: a d6 body in the group's colour and pattern with the landed face in a plain window. A die whose Blank is waiting shows the dashed ring and a small fill ring that completes as the rest of the roll is spent.
- **A bag tray** shows the bag's **name only**, on its tag in the bag's colour and pattern ([dice](../rules/dice.md#44-names-wear-and-hud)), with its key letter small on the tag. It does not draw its dice. A waiting Blank shows as a dashed ring beside the name. **Hovering** over the bag opens a tooltip with each of its dice as a 2 × 3 grid of face pictures, in face order, the faces landed this roll outlined.

Every die is a d6, so every body uses the one category `d6`. The body is tinted to its group's colour with the group's pattern over it (`BagData.colour` and `pattern`, or the class group's), so all dice of a bag match their bag ([art guide 24.3](../art-audio-guide.md#243-dice-of-a-bag)); `DiceData.material` only picks the dice sounds. Face art is `res://assets/ui/hud/dice/d6/<face>.svg`. `<face>` is the face's symbols joined by `+`, each as `<id>_<count>` (`force_2`, `motion_1`, `force_1+hook_1`; art guide section 21); a Blank is `blank`. Faces carry no element. `AssetLookup.dice_face` loads it. A missing file is a drawn hexagon with the face's symbols written on it once the die has landed.

## Rolling

Rolling is a presentation of a result the simulation already has. The fight screen reads the `DICE_ROLLED` event. Its detail is the comma-separated face labels, in roll order. The tray tumbles for `tumble_seconds` from `data/ui/table_hud.tres` (`TableUiConfig`, 0.5 s) and then shows those labels. The tumble does not call the sim RNG and does not change battle state.

On the frame the tumble ends, each die is upright: rotation 0, scale 1, and the face text is drawn. There is no settle wobble after that.

`dice_tumble` plays when the tumble starts (`res://assets/sfx/dice_tumble.wav`). `dice_land` plays when it ends (`res://assets/sfx/dice_land.wav`). A missing file plays nothing. Another hero's roll is not on this table: it plays `dice_tumble` at once, and `dice_land` as each of their faces is added.

Clients show the host's values because they only step the commands the host broadcast. The labels on `DICE_ROLLED` are that roll. The dice view displays those labels and does not roll for itself.

## Keys

Groups roll themselves, so the dice keys pick faces instead: while a card is selected, Space adds the best-fitting face from the class group (`dice_class`) and Q, W, E and R from bags 1 to 4 in belt order (`dice_bag_1` to `dice_bag_4`); the bag tags show their letters ([card input flow](../rules/core-rules.md#55-sockets-dice-modify-cards)). Pressing a hand slot's key selects an aimed card, which is fired by picking its target on the board (a card that needs no aim plays at once); pressing the selected slot's key again, Esc or right-click cancels and sends the socketed faces back to the Tray. The selected card's sockets are drawn on a rail above it (empty, valid, invalid or filled, read from the host's socketed faces; [hud](../ui/hud.md)). A dice key with no card selected does nothing but show the hint that dice roll themselves. A key whose group has no face in the Tray, a card with every socket full and a face no socket reads each show a hint and change nothing. Hand slots use the number keys 1 to 9 (`hand_slot_1` onwards), left to right. The Move stays on Shift. Settings > Controls rebinds every one of these actions. The key drawn on a bag tag or a card is the key currently bound to that action.

## Camera

The fight camera is local to each player. `BoardView` keeps a `Camera2D` in the board's `SubViewport`, so zoom and pan never move the table HUD (`FightHud`, [the fight HUD](../ui/hud.md)). `BoardCamera` (`ui/fight/board_camera.gd`) owns the numbers below. The fight screen copies them onto the camera. Camera state is not sent over the network and does not change the simulation. Old Gloam's clapper icon treats the boss as on screen when its sprite lies inside this view.

The old default is the zoom that fits the whole arena in the free band between the HUD margins (top 120 px, bottom 260 px, 40 px on each side). That zoom is `fit_zoom`. Limits are scales of it, because a radius-7 arena at 1920×1080 fits near 0.4× and an absolute floor of 0.6× would crop it.

- **Start.** The camera opens at `fit_zoom × 0.85`, so the arena sits a little smaller than the old framing and still centred in the free band. A window resize refits and returns to this start zoom.
- **Wheel.** The wheel zooms toward the cursor. One notch multiplies the zoom by 1.12. A precision wheel uses its own factor in place of one notch. Zoom is clamped to `fit_zoom × 0.70` through `fit_zoom × 2.50`. While the free band is larger than the arena, the clamp holds the framed centre, so the cursor anchor is visible once the view fits inside the arena.
- **Edge pan.** The camera pans when the pointer is within 16 px of a screen edge, inclusive. Speed is 720 screen pixels per second, and a corner pans at that same speed rather than faster. Pan runs only while all of these are true: the fight is the active screen, the window has focus, edge pan is on, the pointer has moved inside the window at least once, and the pointer is not over a table-HUD control that receives the mouse (a control set to ignore the mouse does not count; its children can). Autoplay does not pan.
- **Setting.** `controls/edge_pan` in `user://settings.cfg`, default on. Settings, Controls, shows "Pan at the screen edge". Turning it off stops the pan on the next frame. The fight reads the saved value every frame.
- **Clamp.** The free band stays inside the arena. When the band is larger than the arena, the camera stays on the framed centre and pan does not move it. Shake and the short zoom punch use `Camera2D.offset` and a multiple of the player's zoom, and the clamp does not include them. When the punch ends, the zoom returns to the player's zoom.

| Name | Value |
|---|---|
| Start zoom | 0.85 × fit zoom |
| Minimum zoom | 0.70 × fit zoom |
| Maximum zoom | 2.50 × fit zoom |
| Wheel step | ×1.12 per notch |
| Edge band | 16 px |
| Edge pan speed | 720 screen px/s |
| Edge pan setting | on, `controls/edge_pan` in `user://settings.cfg` |
