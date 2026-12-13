# Balance (current state)

Measured with the Godot `sim_runner` (pinned Godot 4.8-stable) on this build, which still rings the Bell every **4 s**. Standard encounter, seed 42. Solo cells are 50 fights; 4-player cells are ten windows of four consecutive classes (alphabetical, wrapping) at 10 fights each. 50 fights is a smoke-level sample: about ±14 points on a win rate. `batch` is the paced bot (section 16.3 of the core rules), `asap` plays every card and die the moment it is ready.

## Targets

| Measure | Target |
|---|---|
| Solo win, Fathom 1 (batch) | 55-80% for every class |
| Pacing gap, Fathom 1 | batch wins 10-15 points more than asap |
| Solo clear, Fathom 0 | 60 s (55-65 s) |
| 4-player clear | 70-95 s |
| HP lost, solo | 15-25 |
| Cards per second | 0.7-0.9 |

## Solo, Fathom 1

| Class | batch win | asap win | Gap | batch clear (s, won) | batch HP lost | batch cards/s |
|---|---|---|---|---|---|---|
| affineur | 46% | 56% | -10 | 69 | 28.1 | 0.49 |
| bellringer | 98% | 96% | +2 | 70 | 6.7 | 0.55 |
| kitchen witch | 100% | 84% | +16 | 82 | 7.3 | 0.33 |
| lamplighter | 52% | 42% | +10 | 75 | 24.6 | 0.37 |
| lockkeeper | 88% | 70% | +18 | 99 | 14.5 | 0.27 |
| notary of the deep | 60% | 14% | +46 | 64 | 22.8 | 0.35 |
| scrap shepherd | 48% | 70% | -22 | 69 | 27.2 | 0.68 |
| stoker | 100% | 86% | +14 | 65 | 9.5 | 0.34 |
| the half drowned | 68% | 54% | +14 | 63 | 44.3 | 0.34 |
| underwriter | 94% | 58% | +36 | 87 | 18.6 | 0.45 |

The mean gap is 12 points. No batch fight times out (the asap Stoker times out 3 times in 50).

**At a 5 s Bell** (bell_seconds 5.0, half-Bell 2.5, everything else equal, measured before the bot's stall fixes; batch / asap): Bellringer 100/98 (83 s), Kitchen Witch 100/98, Lockkeeper 98/66 (116 s), Notary 64/24, Scrap Shepherd 42/72, Stoker 84/94, Half-Drowned 70/56, Underwriter 80/42. Slower Bells make clears 10-20 s longer and shrink the pacing gap for the Kitchen Witch and Stoker, because Dread comes round less often.

## 4 players

Party threat is the solo threat × N. Parties win 97% of fights at Fathom 0 and 94% at Fathom 1.

| Window (first class) | F0 clear (s, won) | F1 clear (s, won) |
|---|---|---|
| affineur | 80 | 86 |
| bellringer | 77 | 89 |
| kitchen witch | 95 | 98 |
| lamplighter | 108 (90% wins) | 147 |
| lockkeeper | 83 | 95 |
| notary of the deep | 83 | 91 |
| scrap shepherd | 86 (90%) | 98 (70%) |
| stoker | 85 (90%) | 99 (90%) |
| the half drowned | 83 | 102 (90%) |
| underwriter | 87 | 98 |

Mean clear: 87 s at Fathom 0, 100 s at Fathom 1.

Old Gloam and 6-player cells have not been measured on this build. The charts in `docs/balance/` come from `tools/balance/sr_report.py` and have not been regenerated for it.

## Reading it

- **Dread now bites spam.** Grip (core rules 6.4) means a hero who strikes from inside a Dread telegraph cannot Move out of it before it lands; the paced bot hushes instead, and the asap bot eats more Staggers in 9 of 10 classes. The gap is widest for heroes whose damage is all strikes (Notary, Underwriter, Lockkeeper) and negative for the two summoners (Affineur, Scrap Shepherd), whose wheels and lambs keep hitting while the hero spams harmless calls.
- **Bellringer** finishes solo fights through Knell: Toll softens the crowd and every Bell makes it softer. It no longer times out.
- **Lockkeeper** is safe solo (88%) but slow (99 s): it still kills mostly through pushes.
- **Scrap Shepherd** wins half its fights; its lambs carry the damage (Whistle Bumps and nibbles), and Flocking is still rarely played by the bot.
- **Strongest:** Bellringer, Kitchen Witch, Stoker, Underwriter (94-100%). **Weakest:** Affineur 46%, Scrap Shepherd 48%, Lamplighter 52%.
- **Utility cards (card credit, 50 fights):** Spore Bloom about 2.1 damage per play, Let It In about 2.6 HP healed per play, Early Bell always pulls the Bell forward. Banked Coals and Keen Eye are unchanged.

## Open issues

1. **Above the 80% ceiling:** Bellringer, Kitchen Witch, Lockkeeper, Stoker, Underwriter.
2. **Below 55%:** Affineur, Scrap Shepherd and Lamplighter; the two summoners also play better under the asap bot.
3. **Lockkeeper clear time** (99 s solo) is outside the 55-65 s goal.
4. **4-player Fathom 1** averages 100 s, 5 s over the 95 s ceiling; the Lamplighter-Lockkeeper-Notary-Shepherd party is the slowest (147 s).
