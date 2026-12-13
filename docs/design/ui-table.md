# Table HUD

The bottom of the fight screen is a flat table, seen from above. The card hand sits on it. Each dice group has its own tray beside the cards, and the Tray of rolled faces sits between the trays and the hand. The hero panel and the Bell bar stay at the top. The camera is in [Camera](#camera) and does not move this HUD.

`FightHud` (`ui/fight/fight_hud.gd`) builds the table with containers and anchors. The table is a band along the bottom of the screen. A row on that band holds, from left to right, the dice trays and the Move button, the face Tray, and the hand with the deck count. The row is centred. Piece sizes scale with the window, from 1280×720 through 1920×1080 up to 4K, so the trays, the Tray and the cards do not overlap. The hint line and drawback lines sit just above the table.

The table surface is `res://assets/ui/hud/table_surface.svg`, loaded by `AssetLookup.table_surface()`. A missing file is a drawn plank.

## Dice trays

Tray order is the class dice group, then the Satchel (`ClassData.dice_group_ids`). Every class has those two. Each tray shows the group's name, whether it is ready or how much cooldown is left, the dice, and a timer bar. Clicking the tray's button rolls that group.

Each die is a `DieView` (`ui/fight/die_view.gd`), drawn flat. Its category comes from how many faces the die has:

| Faces | Category |
|---|---|
| 2 | `d2` |
| 4 | `d4` |
| 6 | `d6` |
| 8 | `d8` |
| 10 | `d10` |
| 12 | `d12` |

Face art is `res://assets/ui/hud/dice/<category>/<face>.svg`. `<face>` is the sim label: `1` through `6`, `essence`, `motion`, `ward`, `star`, `blank` or `crack`. An Essence label `essence:<element>` uses the file `essence.svg` and the element's colour. `AssetLookup.dice_face` loads it. A missing file is a drawn shape (circle, triangle, square, diamond, kite or pentagon) with the value written on it once the die has landed.

## Rolling

Rolling is a presentation of a result the simulation already has. The fight screen reads the `DICE_ROLLED` event. Its detail is the comma-separated face labels, in roll order. The tray tumbles for `tumble_seconds` from `data/ui/table_hud.tres` (`TableUiConfig`, 0.5 s) and then shows those labels. The tumble does not call the sim RNG and does not change battle state.

On the frame the tumble ends, each die is upright: rotation 0, scale 1, and the face text is drawn. There is no settle wobble after that.

`dice_tumble` plays when the tumble starts (`res://assets/sfx/dice_tumble.wav`). `dice_land` plays when it ends (`res://assets/sfx/dice_land.wav`). A missing file plays nothing. Another hero's roll is not on this table: it plays `dice_tumble` at once, and `dice_land` as each of their faces is added.

Clients show the host's values because they only step the commands the host broadcast. The labels on `DICE_ROLLED` are that roll. The dice view displays those labels and does not roll for itself.

## Keys

Keys 1 and 2 roll the trays in order: 1 is the class dice, 2 is the Satchel. The actions are `roll_dice_1` and `roll_dice_2`. Hand slots use Z X C V B N (`hand_slot_1` through `hand_slot_6`), left to right. The Move stays on Shift. Settings > Controls rebinds every one of these actions. The key drawn on a tray or a card is the key currently bound to that action.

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
