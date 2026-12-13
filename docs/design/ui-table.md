# Table HUD

The bottom of the fight screen is a flat table, seen from above. The card hand sits on it. Each dice group has its own tray beside the cards, and the Tray of rolled faces sits between the trays and the hand. The hero panel and the Bell dial stay at the top. The camera is separate from this HUD.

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
