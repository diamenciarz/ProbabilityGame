# Table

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
